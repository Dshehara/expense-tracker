const express = require('express');
const session = require('express-session');
const bcrypt = require('bcryptjs');
const path = require('path');
require('dotenv').config();

const { getPool, sql } = require('./db');

const app = express();

// Middleware
app.set('view engine', 'ejs');
app.set('views', path.join(__dirname, 'views'));
app.use(express.static(path.join(__dirname, 'public')));
app.use(express.urlencoded({ extended: true }));
app.use(express.json());
app.use(session({
    secret: process.env.SESSION_SECRET,
    resave: false,
    saveUninitialized: false,
    cookie: { maxAge: 24 * 60 * 60 * 1000 }
}));

// Auth middleware
function requireLogin(req, res, next) {
    if (!req.session.user) return res.redirect('/login');
    next();
}

function currentMonthStr() {
    const d = new Date();
    return d.getFullYear() + '-' + String(d.getMonth() + 1).padStart(2, '0');
}
function monthLabel(m) {
    if (m === 'all') return 'All time';
    const [y, mo] = m.split('-').map(Number);
    return new Date(y, mo - 1, 1).toLocaleString('en-GB', { month: 'long', year: 'numeric' });
}


// ==================== ROUTES ====================

// Home
app.get('/', (req, res) => {
    if (req.session.user) return res.redirect('/dashboard');
    res.redirect('/login');
});

// Login GET
app.get('/login', (req, res) => {
    if (req.session.user) return res.redirect('/dashboard');
    res.render('login', { error: null });
});

// Login POST
app.post('/login', async (req, res) => {
    const { username, password } = req.body;
    try {
        const pool = await getPool();
        const result = await pool.request()
            .input('username', sql.VarChar, username)
            .query('SELECT * FROM Users WHERE Username = @username AND IsActive = 1');

        if (result.recordset.length === 0)
            return res.render('login', { error: 'Invalid username or password' });

        const user = result.recordset[0];
        const validPassword = await bcrypt.compare(password, user.PasswordHash);

        if (!validPassword)
            return res.render('login', { error: 'Invalid username or password' });

        req.session.user = {
            id: user.UserID,
            username: user.Username,
            fullname: user.FullName,
        };

  res.redirect('/dashboard');
    } catch (err) {
        console.error(err);
        res.render('login', { error: 'Something went wrong' });
    }
});

// Register GET
app.get('/register', (req, res) => {
    if (req.session.user) return res.redirect('/dashboard');
    res.render('register', { error: null });
});

// Register POST
app.post('/register', async (req, res) => {
    const { username, email, fullname, password } = req.body;
    try {
        const pool = await getPool();
        const check = await pool.request()
            .input('username', sql.VarChar, username)
            .input('email', sql.VarChar, email)
            .query('SELECT * FROM Users WHERE Username = @username OR Email = @email');

        if (check.recordset.length > 0)
            return res.render('register', { error: 'Username or email already exists' });

        const hash = await bcrypt.hash(password, 10);
        await pool.request()
            .input('username', sql.VarChar, username)
            .input('email', sql.VarChar, email)
            .input('fullname', sql.VarChar, fullname)
            .input('hash', sql.VarChar, hash)
            .query(`INSERT INTO Users (Username, Email, FullName, PasswordHash)
                    VALUES (@username, @email, @fullname, @hash)`);

        res.redirect('/login');
    } catch (err) {
        console.error(err);
        res.render('register', { error: 'Registration failed: ' + err.message });
    }
});

// Logout
app.get('/logout', (req, res) => {
    req.session.destroy();
    res.redirect('/login');
});

// ==================== DASHBOARD ====================
app.get('/dashboard', requireLogin, async (req, res) => {
    try {
        const pool = await getPool();
        const userID = req.session.user.id;
        const month = req.query.month || currentMonthStr();   // 'all' = every month
        const isAll = month === 'all';

        const monthE = isAll ? '' : " AND FORMAT(e.ExpenseDate,'yyyy-MM') = @month";
        const monthI = isAll ? '' : " AND FORMAT(i.IncomeDate,'yyyy-MM') = @month";
        const newRequest = () => {
            const r = pool.request().input('userID', sql.Int, userID);
            if (!isAll) r.input('month', sql.VarChar, month);
            return r;
        };

        const expenseTotal = await newRequest().query(
            `SELECT ISNULL(SUM(e.Amount),0) AS Total FROM Expenses e
             WHERE e.UserID = @userID${monthE}`);

        const recent = await newRequest().query(
            `SELECT TOP 5 e.ExpenseID, c.CategoryName, e.Amount,
                    e.ExpenseDate, e.Description, e.PaymentMethod
             FROM Expenses e
             INNER JOIN Categories c ON e.CategoryID = c.CategoryID
             WHERE e.UserID = @userID${monthE}
             ORDER BY e.ExpenseDate DESC, e.CreatedAt DESC`);

        const categories = await newRequest().query(
            `SELECT c.CategoryName, SUM(e.Amount) AS Total
             FROM Expenses e
             INNER JOIN Categories c ON e.CategoryID = c.CategoryID
             WHERE e.UserID = @userID${monthE}
             GROUP BY c.CategoryName ORDER BY Total DESC`);

        const income = await newRequest().query(
            `SELECT ISNULL(SUM(i.Amount),0) AS Total FROM Income i
             WHERE i.UserID = @userID${monthI}`);

        res.render('dashboard', {
            user: req.session.user,
            monthlyTotal: expenseTotal.recordset[0].Total,
            recentExpenses: recent.recordset,
            categoryData: categories.recordset,
            monthlyIncome: income.recordset[0].Total,
            month: month,
            isAll: isAll,
            periodLabel: monthLabel(month)
        });
    } catch (err) {
        console.error(err);
        res.send('Error loading dashboard: ' + err.message);
    }
});

// ==================== EXPENSES ====================
app.get('/add-expense', requireLogin, async (req, res) => {
    try {
        const pool = await getPool();
        const categories = await pool.request()
            .query('SELECT * FROM Categories ORDER BY CategoryName');
        res.render('add-expense', {
            user: req.session.user,
            categories: categories.recordset,
            success: null,
            error: null
        });
    } catch (err) {
        res.send('Error loading page: ' + err.message);
    }
});

app.post('/add-expense', requireLogin, async (req, res) => {
    const { categoryID, amount, expenseDate, description, paymentMethod } = req.body;
    try {
        const pool = await getPool();
        await pool.request()
            .input('userID', sql.Int, req.session.user.id)
            .input('categoryID', sql.Int, parseInt(categoryID))
            .input('amount', sql.Decimal(10, 2), parseFloat(amount))
            .input('date', sql.Date, expenseDate)
            .input('desc', sql.VarChar, description || '')
            .input('method', sql.VarChar, paymentMethod || 'Cash')
            .query(`INSERT INTO Expenses 
                    (UserID, CategoryID, Amount, ExpenseDate, Description, PaymentMethod)
                    VALUES (@userID, @categoryID, @amount, @date, @desc, @method)`);

        const categories = await pool.request()
            .query('SELECT * FROM Categories ORDER BY CategoryName');
        res.render('add-expense', {
            user: req.session.user,
            categories: categories.recordset,
            success: 'Expense added successfully!',
            error: null
        });
    } catch (err) {
        console.error('Add expense error:', err.message);
        const pool2 = await getPool();
        const categories = await pool2.request()
            .query('SELECT * FROM Categories ORDER BY CategoryName');
        res.render('add-expense', {
            user: req.session.user,
            categories: categories.recordset,
            success: null,
            error: 'Failed to add expense: ' + err.message
        });
    }
});

// View Expenses with month filter
app.get('/expenses', requireLogin, async (req, res) => {
    try {
        const pool = await getPool();
        const filterMonth = req.query.month || '';

        let query = `SELECT e.ExpenseID, c.CategoryName, e.Amount,
                    e.ExpenseDate, e.Description, e.PaymentMethod
                    FROM Expenses e
                    INNER JOIN Categories c ON e.CategoryID = c.CategoryID
                    WHERE e.UserID = @userID`;

        if (filterMonth) {
            query += ` AND FORMAT(e.ExpenseDate, 'yyyy-MM') = @month`;
        }
        query += ` ORDER BY e.ExpenseDate DESC`;

        const request = pool.request()
            .input('userID', sql.Int, req.session.user.id);

        if (filterMonth) {
            request.input('month', sql.VarChar, filterMonth);
        }

        const expenses = await request.query(query);

        res.render('expenses', {
            user: req.session.user,
            expenses: expenses.recordset,
            filterMonth: filterMonth
        });
    } catch (err) {
        res.send('Error loading expenses: ' + err.message);
    }
});

// Delete Expense
app.post('/delete-expense/:id', requireLogin, async (req, res) => {
    try {
        const pool = await getPool();
        await pool.request()
            .input('expenseID', sql.Int, parseInt(req.params.id))
            .input('userID', sql.Int, req.session.user.id)
            .query(`DELETE FROM Expenses 
                    WHERE ExpenseID = @expenseID AND UserID = @userID`);
        res.redirect('/expenses');
    } catch (err) {
        res.send('Error deleting: ' + err.message);
    }
});

// ==================== INCOME ====================
app.get('/add-income', requireLogin, async (req, res) => {
    res.render('add-income', {
        user: req.session.user,
        success: null,
        error: null
    });
});

app.post('/add-income', requireLogin, async (req, res) => {
    const { amount, source, incomeDate, notes } = req.body;
    try {
        const pool = await getPool();
        await pool.request()
            .input('userID', sql.Int, req.session.user.id)
            .input('amount', sql.Decimal(10, 2), parseFloat(amount))
            .input('source', sql.VarChar, source)
            .input('date', sql.Date, incomeDate)
            .input('notes', sql.VarChar, notes || '')
            .query(`INSERT INTO Income (UserID, Amount, Source, IncomeDate, Notes)
                    VALUES (@userID, @amount, @source, @date, @notes)`);
        res.render('add-income', {
            user: req.session.user,
            success: 'Income added successfully!',
            error: null
        });
    } catch (err) {
        console.error(err);
        res.render('add-income', {
            user: req.session.user,
            success: null,
            error: 'Error adding income: ' + err.message
        });
    }
});

// ==================== BUDGET ====================
app.get('/budget', requireLogin, async (req, res) => {
    try {
        const pool = await getPool();
        const month = req.query.month || currentMonthStr();
        const isAll = month === 'all';

        const request = pool.request().input('userID', sql.Int, req.session.user.id);
        let monthFilter = '';
        if (!isAll) {
            request.input('month', sql.Char(7), month);
            monthFilter = ' AND b.MonthYear = @month';
        }

        const budgets = await request.query(
            `SELECT b.BudgetID, c.CategoryName, b.LimitAmount,
                    b.MonthYear, ISNULL(SUM(e.Amount),0) AS Spent
             FROM Budgets b
             INNER JOIN Categories c ON b.CategoryID = c.CategoryID
             LEFT JOIN Expenses e ON e.UserID = b.UserID
                 AND e.CategoryID = b.CategoryID
                 AND FORMAT(e.ExpenseDate,'yyyy-MM') = b.MonthYear
             WHERE b.UserID = @userID${monthFilter}
             GROUP BY b.BudgetID, c.CategoryName, b.LimitAmount, b.MonthYear
             ORDER BY b.MonthYear DESC, c.CategoryName`);

        const categories = await pool.request()
            .query('SELECT * FROM Categories ORDER BY CategoryName');

        res.render('budget', {
            user: req.session.user,
            budgets: budgets.recordset,
            categories: categories.recordset,
            success: null,
            error: req.query.error === 'duplicate'
                ? 'A budget for that category and month already exists. Use Edit on that card instead.'
                : null,
            month: month,
            isAll: isAll,
            periodLabel: monthLabel(month)
        });
    } catch (err) {
        res.send('Error loading budget: ' + err.message);
    }
});

app.post('/budget', requireLogin, async (req, res) => {
    const { categoryID, limitAmount, monthYear } = req.body;
    try {
        const pool = await getPool();
        await pool.request()
            .input('userID', sql.Int, req.session.user.id)
            .input('categoryID', sql.Int, parseInt(categoryID))
            .input('limit', sql.Decimal(10, 2), parseFloat(limitAmount))
            .input('month', sql.Char(7), monthYear)
            .query(`INSERT INTO Budgets (UserID, CategoryID, LimitAmount, MonthYear)
                    VALUES (@userID, @categoryID, @limit, @month)`);
        res.redirect('/budget?month=' + encodeURIComponent(monthYear));
    } catch (err) {
        if (err.number === 2627 || err.number === 2601) {
            return res.redirect('/budget?month=' + encodeURIComponent(monthYear) + '&error=duplicate');
        }
        res.send('Error adding budget: ' + err.message);
    }
});

// Edit budget page
app.get('/budget/:id/edit', requireLogin, async (req, res) => {
    try {
        const pool = await getPool();
        const result = await pool.request()
            .input('id', sql.Int, parseInt(req.params.id))
            .input('userID', sql.Int, req.session.user.id)
            .query(`SELECT b.BudgetID, c.CategoryName, b.LimitAmount, b.MonthYear
                    FROM Budgets b
                    INNER JOIN Categories c ON b.CategoryID = c.CategoryID
                    WHERE b.BudgetID = @id AND b.UserID = @userID`);
        if (result.recordset.length === 0) return res.redirect('/budget');
        res.render('budget-edit', {
            user: req.session.user,
            budget: result.recordset[0],
            back: req.query.month || ''
        });
    } catch (err) {
        res.send('Error loading budget: ' + err.message);
    }
});

// Save edited budget
app.post('/budget/:id/edit', requireLogin, async (req, res) => {
    const { limitAmount, month } = req.body;
    try {
        const pool = await getPool();
        await pool.request()
            .input('id', sql.Int, parseInt(req.params.id))
            .input('userID', sql.Int, req.session.user.id)
            .input('limit', sql.Decimal(10, 2), parseFloat(limitAmount))
            .query(`UPDATE Budgets SET LimitAmount = @limit
                    WHERE BudgetID = @id AND UserID = @userID`);
        res.redirect('/budget' + (month ? '?month=' + encodeURIComponent(month) : ''));
    } catch (err) {
        res.send('Error updating budget: ' + err.message);
    }
});

// Delete budget
app.post('/budget/:id/delete', requireLogin, async (req, res) => {
    try {
        const pool = await getPool();
        await pool.request()
            .input('id', sql.Int, parseInt(req.params.id))
            .input('userID', sql.Int, req.session.user.id)
            .query('DELETE FROM Budgets WHERE BudgetID = @id AND UserID = @userID');
        const month = req.body.month;
        res.redirect('/budget' + (month ? '?month=' + encodeURIComponent(month) : ''));
    } catch (err) {
        res.send('Error deleting budget: ' + err.message);
    }
});

// ==================== PROFILE ====================
app.get('/profile', requireLogin, async (req, res) => {
    try {
        const pool = await getPool();
        const result = await pool.request()
            .input('userID', sql.Int, req.session.user.id)
            .query('SELECT * FROM Users WHERE UserID = @userID');
        res.render('profile', {
            user: req.session.user,
            profileData: result.recordset[0],
            success: null,
            error: null
        });
    } catch (err) {
        res.send('Error loading profile: ' + err.message);
    }
});

app.post('/profile', requireLogin, async (req, res) => {
    const { fullname, email } = req.body;
    try {
        const pool = await getPool();
        await pool.request()
            .input('userID', sql.Int, req.session.user.id)
            .input('fullname', sql.VarChar, fullname)
            .input('email', sql.VarChar, email)
            .query(`UPDATE Users SET FullName = @fullname, Email = @email
                    WHERE UserID = @userID`);
        req.session.user.fullname = fullname;
        const result = await pool.request()
            .input('userID', sql.Int, req.session.user.id)
            .query('SELECT * FROM Users WHERE UserID = @userID');
        res.render('profile', {
            user: req.session.user,
            profileData: result.recordset[0],
            success: 'Profile updated successfully!',
            error: null
        });
    } catch (err) {
        res.send('Error updating profile: ' + err.message);
    }
});

app.post('/change-password', requireLogin, async (req, res) => {
    const { currentPassword, newPassword } = req.body;
    try {
        const pool = await getPool();
        const result = await pool.request()
            .input('userID', sql.Int, req.session.user.id)
            .query('SELECT * FROM Users WHERE UserID = @userID');
        const user = result.recordset[0];
        const valid = await bcrypt.compare(currentPassword, user.PasswordHash);
        if (!valid) {
            return res.render('profile', {
                user: req.session.user,
                profileData: user,
                success: null,
                error: 'Current password is incorrect!'
            });
        }
        const newHash = await bcrypt.hash(newPassword, 10);
        await pool.request()
            .input('userID', sql.Int, req.session.user.id)
            .input('hash', sql.VarChar, newHash)
            .query('UPDATE Users SET PasswordHash = @hash WHERE UserID = @userID');
        res.render('profile', {
            user: req.session.user,
            profileData: user,
            success: 'Password changed successfully!',
            error: null
        });
    } catch (err) {
        res.send('Error changing password: ' + err.message);
    }
});



// ==================== START SERVER ====================
const PORT = 3000;
app.listen(PORT, () => {
    console.log(`🚀 Server running at http://localhost:${PORT}`);
});