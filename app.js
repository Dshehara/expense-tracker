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
    secret: 'expensetracker2026',
    resave: false,
    saveUninitialized: false,
    cookie: { maxAge: 24 * 60 * 60 * 1000 }
}));

// Auth middleware
function requireLogin(req, res, next) {
    if (!req.session.user) return res.redirect('/login');
    next();
}
function requireAdmin(req, res, next) {
    if (!req.session.user || req.session.user.role !== 'admin')
        return res.redirect('/dashboard');
    next();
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
            role: user.Role
        };

        if (user.Role === 'admin') return res.redirect('/admin/dashboard');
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
            .query(`INSERT INTO Users (Username, Email, FullName, PasswordHash, Role)
                    VALUES (@username, @email, @fullname, @hash, 'user')`);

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

        // Total ALL expenses
        const monthly = await pool.request()
            .input('userID', sql.Int, userID)
            .query(`SELECT ISNULL(SUM(Amount),0) AS Total 
                    FROM Expenses WHERE UserID = @userID`);

        // Recent 5 expenses
        const recent = await pool.request()
            .input('userID', sql.Int, userID)
            .query(`SELECT TOP 5 e.ExpenseID, c.CategoryName, e.Amount,
                    e.ExpenseDate, e.Description, e.PaymentMethod
                    FROM Expenses e
                    INNER JOIN Categories c ON e.CategoryID = c.CategoryID
                    WHERE e.UserID = @userID
                    ORDER BY e.CreatedAt DESC`);

        // Category breakdown ALL time
        const categories = await pool.request()
            .input('userID', sql.Int, userID)
            .query(`SELECT c.CategoryName, SUM(e.Amount) AS Total
                    FROM Expenses e
                    INNER JOIN Categories c ON e.CategoryID = c.CategoryID
                    WHERE e.UserID = @userID
                    GROUP BY c.CategoryName
                    ORDER BY Total DESC`);

        // Total ALL income
        const income = await pool.request()
            .input('userID', sql.Int, userID)
            .query(`SELECT ISNULL(SUM(Amount),0) AS Total
                    FROM Income WHERE UserID = @userID`);

        res.render('dashboard', {
            user: req.session.user,
            monthlyTotal: monthly.recordset[0].Total,
            recentExpenses: recent.recordset,
            categoryData: categories.recordset,
            monthlyIncome: income.recordset[0].Total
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
        const budgets = await pool.request()
            .input('userID', sql.Int, req.session.user.id)
            .query(`SELECT b.BudgetID, c.CategoryName, b.LimitAmount,
                    b.MonthYear, ISNULL(SUM(e.Amount),0) AS Spent
                    FROM Budgets b
                    INNER JOIN Categories c ON b.CategoryID = c.CategoryID
                    LEFT JOIN Expenses e ON e.UserID = b.UserID
                        AND e.CategoryID = b.CategoryID
                        AND FORMAT(e.ExpenseDate,'yyyy-MM') = b.MonthYear
                    WHERE b.UserID = @userID
                    GROUP BY b.BudgetID, c.CategoryName, b.LimitAmount, b.MonthYear
                    ORDER BY b.MonthYear DESC`);

        const categories = await pool.request()
            .query('SELECT * FROM Categories ORDER BY CategoryName');

        res.render('budget', {
            user: req.session.user,
            budgets: budgets.recordset,
            categories: categories.recordset,
            success: null,
            error: null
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
        res.redirect('/budget');
    } catch (err) {
        res.send('Error adding budget: ' + err.message);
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

// ==================== ADMIN ====================
app.get('/admin/dashboard', requireLogin, requireAdmin, async (req, res) => {
    try {
        const pool = await getPool();
        const overview = await pool.request()
            .query('SELECT * FROM vw_AdminUserOverview');
        const totalExpenses = await pool.request()
            .query('SELECT ISNULL(SUM(Amount),0) AS Total FROM Expenses');
        const totalUsers = await pool.request()
            .query("SELECT COUNT(*) AS Total FROM Users WHERE Role='user'");

        res.render('admin/dashboard', {
            user: req.session.user,
            users: overview.recordset,
            totalExpenses: totalExpenses.recordset[0].Total,
            totalUsers: totalUsers.recordset[0].Total
        });
    } catch (err) {
        console.error(err);
        res.send('Admin error: ' + err.message);
    }
});

app.get('/admin/reports', requireLogin, requireAdmin, async (req, res) => {
    try {
        const pool = await getPool();
        const monthlyData = await pool.request()
            .query('SELECT * FROM vw_MonthlyExpenseSummary ORDER BY MonthYear DESC');
        const categoryData = await pool.request()
            .query(`SELECT c.CategoryName, SUM(e.Amount) AS Total
                    FROM Expenses e
                    INNER JOIN Categories c ON e.CategoryID = c.CategoryID
                    GROUP BY c.CategoryName ORDER BY Total DESC`);

        res.render('admin/reports', {
            user: req.session.user,
            monthlyData: monthlyData.recordset,
            categoryData: categoryData.recordset
        });
    } catch (err) {
        res.send('Error loading reports: ' + err.message);
    }
});

// ==================== START SERVER ====================
const PORT = 3000;
app.listen(PORT, () => {
    console.log(`🚀 Server running at http://localhost:${PORT}`);
});