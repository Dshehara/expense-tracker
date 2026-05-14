-- =============================================
-- EXPENSE TRACKER DATABASE
-- File 3: Triggers, Functions, Views,
--          Stored Procedures & Advanced Queries
-- Run this file THIRD in SSMS
-- =============================================

USE ExpenseTracker;
GO

-- =============================================
-- TRIGGERS (3 Triggers)
-- =============================================

-- Trigger 1: Log every new expense into AuditLog
CREATE TRIGGER trg_AfterInsertExpense
ON Expenses
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO AuditLog (UserID, Action, TableName, NewValue, LogTime)
    SELECT
        i.UserID,
        'INSERT',
        'Expenses',
        CONCAT('Amount: ', i.Amount,
               ' | Category: ', i.CategoryID,
               ' | Date: ', i.ExpenseDate,
               ' | Method: ', i.PaymentMethod),
        GETDATE()
    FROM inserted i;
END;
GO

-- Trigger 2: Log when expense is deleted
CREATE TRIGGER trg_AfterDeleteExpense
ON Expenses
AFTER DELETE
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO AuditLog (UserID, Action, TableName, OldValue, LogTime)
    SELECT
        d.UserID,
        'DELETE',
        'Expenses',
        CONCAT('Amount: ', d.Amount,
               ' | Category: ', d.CategoryID,
               ' | Date: ', d.ExpenseDate),
        GETDATE()
    FROM deleted d;
END;
GO

-- Trigger 3: Prevent negative or zero budget amount
CREATE TRIGGER trg_ValidateBudget
ON Budgets
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted WHERE LimitAmount <= 0)
    BEGIN
        RAISERROR('Budget limit must be greater than zero.', 16, 1);
        ROLLBACK TRANSACTION;
    END
END;
GO

-- =============================================
-- FUNCTIONS (3 Functions)
-- =============================================

-- Function 1: Get total expenses for a user
CREATE FUNCTION dbo.fn_GetMonthlyTotal
(
    @UserID    INT,
    @MonthYear CHAR(7)
)
RETURNS DECIMAL(10,2)
AS
BEGIN
    DECLARE @Total DECIMAL(10,2);
    SELECT @Total = ISNULL(SUM(Amount), 0)
    FROM Expenses
    WHERE UserID = @UserID
      AND FORMAT(ExpenseDate, 'yyyy-MM') = @MonthYear;
    RETURN @Total;
END;
GO

-- Function 2: Get total by category for a user
CREATE FUNCTION dbo.fn_GetCategoryTotal
(
    @UserID     INT,
    @CategoryID INT
)
RETURNS DECIMAL(10,2)
AS
BEGIN
    DECLARE @Total DECIMAL(10,2);
    SELECT @Total = ISNULL(SUM(Amount), 0)
    FROM Expenses
    WHERE UserID = @UserID AND CategoryID = @CategoryID;
    RETURN @Total;
END;
GO

-- Function 3: Check if budget exceeded
CREATE FUNCTION dbo.fn_IsBudgetExceeded
(
    @UserID     INT,
    @CategoryID INT,
    @MonthYear  CHAR(7)
)
RETURNS VARCHAR(10)
AS
BEGIN
    DECLARE @Spent DECIMAL(10,2);
    DECLARE @Limit DECIMAL(10,2);

    SELECT @Spent = ISNULL(SUM(Amount), 0)
    FROM Expenses
    WHERE UserID = @UserID
      AND CategoryID = @CategoryID
      AND FORMAT(ExpenseDate, 'yyyy-MM') = @MonthYear;

    SELECT @Limit = ISNULL(LimitAmount, 0)
    FROM Budgets
    WHERE UserID = @UserID
      AND CategoryID = @CategoryID
      AND MonthYear = @MonthYear;

    IF @Limit = 0      RETURN 'No Budget';
    IF @Spent > @Limit RETURN 'Exceeded';
    RETURN 'OK';
END;
GO

-- =============================================
-- VIEWS (3 Views)
-- =============================================

-- View 1: Monthly expense summary per user
CREATE VIEW vw_MonthlyExpenseSummary AS
SELECT
    u.UserID,
    u.FullName,
    u.Username,
    FORMAT(e.ExpenseDate, 'yyyy-MM') AS MonthYear,
    COUNT(e.ExpenseID)               AS TotalTransactions,
    SUM(e.Amount)                    AS TotalSpent,
    AVG(e.Amount)                    AS AvgExpense,
    MAX(e.Amount)                    AS HighestExpense,
    MIN(e.Amount)                    AS LowestExpense
FROM Users u
INNER JOIN Expenses e ON u.UserID = e.UserID
GROUP BY u.UserID, u.FullName, u.Username,
         FORMAT(e.ExpenseDate, 'yyyy-MM');
GO

-- View 2: Spending by category with budget comparison
CREATE VIEW vw_CategoryBudgetStatus AS
SELECT
    u.UserID,
    u.FullName,
    c.CategoryName,
    FORMAT(e.ExpenseDate, 'yyyy-MM')         AS MonthYear,
    SUM(e.Amount)                            AS TotalSpent,
    ISNULL(b.LimitAmount, 0)                 AS BudgetLimit,
    ISNULL(b.LimitAmount, 0) - SUM(e.Amount) AS Remaining,
    CASE
        WHEN b.LimitAmount IS NULL              THEN 'No Budget Set'
        WHEN SUM(e.Amount) > b.LimitAmount      THEN 'Over Budget'
        WHEN SUM(e.Amount) >= b.LimitAmount*0.9 THEN 'Near Limit'
        ELSE 'Within Budget'
    END AS BudgetStatus
FROM Expenses e
INNER JOIN Users      u ON e.UserID     = u.UserID
INNER JOIN Categories c ON e.CategoryID = c.CategoryID
LEFT  JOIN Budgets    b ON e.UserID     = b.UserID
                       AND e.CategoryID = b.CategoryID
                       AND FORMAT(e.ExpenseDate,'yyyy-MM') = b.MonthYear
GROUP BY u.UserID, u.FullName, c.CategoryName,
         FORMAT(e.ExpenseDate,'yyyy-MM'), b.LimitAmount;
GO

-- View 3: Admin view of all users
CREATE VIEW vw_AdminUserOverview AS
SELECT
    u.UserID,
    u.FullName,
    u.Email,
    u.Role,
    COUNT(DISTINCT e.ExpenseID)        AS TotalExpenses,
    ISNULL(SUM(e.Amount), 0)           AS TotalAmountSpent,
    ISNULL(SUM(i.Amount), 0)           AS TotalIncome,
    ISNULL(SUM(i.Amount),0) -
    ISNULL(SUM(e.Amount),0)            AS NetBalance,
    u.CreatedAt                        AS MemberSince
FROM Users u
LEFT JOIN Expenses e ON u.UserID = e.UserID
LEFT JOIN Income   i ON u.UserID = i.UserID
WHERE u.Role = 'user'
GROUP BY u.UserID, u.FullName, u.Email, u.Role, u.CreatedAt;
GO

-- =============================================
-- STORED PROCEDURES (4 Procedures)
-- =============================================

-- Procedure 1: Add a new expense
CREATE PROCEDURE dbo.sp_AddExpense
    @UserID        INT,
    @CategoryID    INT,
    @Amount        DECIMAL(10,2),
    @ExpenseDate   DATE,
    @Description   VARCHAR(255),
    @PaymentMethod VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        INSERT INTO Expenses
            (UserID, CategoryID, Amount, ExpenseDate, Description, PaymentMethod)
        VALUES
            (@UserID, @CategoryID, @Amount, @ExpenseDate, @Description, @PaymentMethod);
        SELECT 'Success' AS Status,
               SCOPE_IDENTITY() AS NewExpenseID,
               'Expense added' AS Message;
    END TRY
    BEGIN CATCH
        SELECT 'Error' AS Status, ERROR_MESSAGE() AS Message;
    END CATCH
END;
GO

-- Procedure 2: Get expense report for a user
CREATE PROCEDURE dbo.sp_GetUserExpenseReport
    @UserID    INT,
    @StartDate DATE,
    @EndDate   DATE
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        e.ExpenseID,
        c.CategoryName,
        e.Amount,
        e.ExpenseDate,
        e.Description,
        e.PaymentMethod,
        e.CreatedAt
    FROM Expenses e
    INNER JOIN Categories c ON e.CategoryID = c.CategoryID
    WHERE e.UserID = @UserID
      AND e.ExpenseDate BETWEEN @StartDate AND @EndDate
    ORDER BY e.ExpenseDate DESC;
END;
GO

-- Procedure 3: Monthly summary with budget
CREATE PROCEDURE dbo.sp_GetMonthlySummary
    @UserID    INT,
    @MonthYear CHAR(7)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT dbo.fn_GetMonthlyTotal(@UserID, @MonthYear) AS TotalSpent;

    SELECT
        c.CategoryName,
        SUM(e.Amount) AS Spent,
        ISNULL(b.LimitAmount, 0) AS Budget,
        dbo.fn_IsBudgetExceeded(@UserID, e.CategoryID, @MonthYear) AS BudgetStatus
    FROM Expenses e
    INNER JOIN Categories c ON e.CategoryID  = c.CategoryID
    LEFT  JOIN Budgets    b ON b.UserID      = e.UserID
                           AND b.CategoryID  = e.CategoryID
                           AND b.MonthYear   = @MonthYear
    WHERE e.UserID = @UserID
      AND FORMAT(e.ExpenseDate, 'yyyy-MM') = @MonthYear
    GROUP BY c.CategoryName, e.CategoryID, b.LimitAmount;
END;
GO

-- Procedure 4: Delete an expense
CREATE PROCEDURE dbo.sp_DeleteExpense
    @ExpenseID INT,
    @UserID    INT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF EXISTS (SELECT 1 FROM Expenses
                   WHERE ExpenseID = @ExpenseID AND UserID = @UserID)
        BEGIN
            DELETE FROM Expenses
            WHERE ExpenseID = @ExpenseID AND UserID = @UserID;
            SELECT 'Success' AS Status, 'Expense deleted' AS Message;
        END
        ELSE
            SELECT 'Error' AS Status, 'Expense not found' AS Message;
    END TRY
    BEGIN CATCH
        SELECT 'Error' AS Status, ERROR_MESSAGE() AS Message;
    END CATCH
END;
GO

-- =============================================
-- ADVANCED QUERIES
-- =============================================

-- 1. INNER JOIN
SELECT e.ExpenseID, u.FullName, c.CategoryName,
       e.Amount, e.ExpenseDate, e.PaymentMethod
FROM Expenses e
INNER JOIN Users      u ON e.UserID     = u.UserID
INNER JOIN Categories c ON e.CategoryID = c.CategoryID
ORDER BY e.ExpenseDate DESC;
GO

-- 2. LEFT OUTER JOIN
SELECT u.UserID, u.FullName, u.Email,
       COUNT(e.ExpenseID)       AS TotalExpenses,
       ISNULL(SUM(e.Amount), 0) AS TotalSpent
FROM Users u
LEFT JOIN Expenses e ON u.UserID = e.UserID
WHERE u.Role = 'user'
GROUP BY u.UserID, u.FullName, u.Email;
GO

-- 3. RIGHT OUTER JOIN
SELECT c.CategoryName, c.Description,
       COUNT(e.ExpenseID)       AS TimesUsed,
       ISNULL(SUM(e.Amount), 0) AS TotalAmount
FROM Expenses e
RIGHT JOIN Categories c ON e.CategoryID = c.CategoryID
GROUP BY c.CategoryID, c.CategoryName, c.Description
ORDER BY TotalAmount DESC;
GO

-- 4. FULL OUTER JOIN
SELECT
    ISNULL(b.UserID, e.UserID) AS UserID,
    ISNULL(bc.CategoryName, ec.CategoryName) AS CategoryName,
    ISNULL(b.MonthYear, FORMAT(e.ExpenseDate,'yyyy-MM')) AS MonthYear,
    ISNULL(b.LimitAmount, 0)   AS BudgetSet,
    ISNULL(SUM(e.Amount), 0)   AS ActualSpent
FROM Budgets b
FULL OUTER JOIN Expenses e
    ON  b.UserID     = e.UserID
    AND b.CategoryID = e.CategoryID
    AND b.MonthYear  = FORMAT(e.ExpenseDate,'yyyy-MM')
LEFT JOIN Categories bc ON b.CategoryID = bc.CategoryID
LEFT JOIN Categories ec ON e.CategoryID = ec.CategoryID
GROUP BY
    ISNULL(b.UserID, e.UserID),
    ISNULL(bc.CategoryName, ec.CategoryName),
    ISNULL(b.MonthYear, FORMAT(e.ExpenseDate,'yyyy-MM')),
    b.LimitAmount;
GO

-- 5. UNION ALL
SELECT u.FullName, 'EXPENSE' AS Type,
       e.Amount, e.ExpenseDate AS TxDate, c.CategoryName AS Source
FROM Expenses e
INNER JOIN Users      u ON e.UserID     = u.UserID
INNER JOIN Categories c ON e.CategoryID = c.CategoryID
UNION ALL
SELECT u.FullName, 'INCOME' AS Type,
       i.Amount, i.IncomeDate AS TxDate, i.Source
FROM Income i
INNER JOIN Users u ON i.UserID = u.UserID
ORDER BY TxDate DESC;
GO

-- 6. GROUP BY + HAVING
SELECT u.FullName, u.Email,
       COUNT(e.ExpenseID) AS NumberOfExpenses,
       SUM(e.Amount)      AS TotalSpent,
       AVG(e.Amount)      AS AveragePerExpense
FROM Expenses e
INNER JOIN Users u ON e.UserID = u.UserID
GROUP BY u.UserID, u.FullName, u.Email
HAVING SUM(e.Amount) > 10000
ORDER BY TotalSpent DESC;
GO

-- 7. HAVING with COUNT
SELECT c.CategoryName,
       COUNT(e.ExpenseID) AS UsageCount,
       SUM(e.Amount)      AS TotalSpent
FROM Expenses e
INNER JOIN Categories c ON e.CategoryID = c.CategoryID
GROUP BY c.CategoryID, c.CategoryName
HAVING COUNT(e.ExpenseID) > 3
ORDER BY UsageCount DESC;
GO

-- 8. Subquery - Above average expenses
SELECT u.FullName, c.CategoryName, e.Amount, e.ExpenseDate
FROM Expenses e
INNER JOIN Users      u ON e.UserID     = u.UserID
INNER JOIN Categories c ON e.CategoryID = c.CategoryID
WHERE e.Amount > (SELECT AVG(Amount) FROM Expenses)
ORDER BY e.Amount DESC;
GO

-- 9. EXISTS
SELECT u.UserID, u.FullName, u.Email
FROM Users u
WHERE EXISTS (SELECT 1 FROM Budgets b WHERE b.UserID = u.UserID)
  AND u.Role = 'user';
GO

-- 10. NOT EXISTS
SELECT u.UserID, u.FullName, u.Email
FROM Users u
WHERE NOT EXISTS (SELECT 1 FROM Budgets b WHERE b.UserID = u.UserID)
  AND u.Role = 'user';
GO

-- 11. CASE WHEN
SELECT u.FullName, c.CategoryName, e.Amount,
    CASE
        WHEN e.Amount < 1000  THEN 'Small'
        WHEN e.Amount < 5000  THEN 'Medium'
        WHEN e.Amount < 20000 THEN 'Large'
        ELSE 'Very Large'
    END AS ExpenseSize,
    CASE e.PaymentMethod
        WHEN 'Cash'          THEN 'Physical'
        WHEN 'Card'          THEN 'Digital'
        WHEN 'Bank Transfer' THEN 'Digital'
        WHEN 'Online'        THEN 'Digital'
        ELSE 'Other'
    END AS PaymentType
FROM Expenses e
INNER JOIN Users      u ON e.UserID     = u.UserID
INNER JOIN Categories c ON e.CategoryID = c.CategoryID
ORDER BY e.Amount DESC;
GO

-- 12. CTE (Common Table Expression)
WITH MonthlySpending AS (
    SELECT u.FullName,
           FORMAT(e.ExpenseDate, 'yyyy-MM') AS MonthYear,
           SUM(e.Amount)                    AS TotalSpent,
           COUNT(e.ExpenseID)               AS Transactions
    FROM Expenses e
    INNER JOIN Users u ON e.UserID = u.UserID
    GROUP BY u.FullName, FORMAT(e.ExpenseDate, 'yyyy-MM')
)
SELECT FullName, MonthYear, TotalSpent, Transactions,
       RANK() OVER (PARTITION BY MonthYear ORDER BY TotalSpent DESC) AS SpendingRank
FROM MonthlySpending
ORDER BY MonthYear, SpendingRank;
GO

-- 13. Window Function - Running Total
SELECT u.FullName, e.ExpenseDate, c.CategoryName, e.Amount,
    SUM(e.Amount) OVER (
        PARTITION BY e.UserID
        ORDER BY e.ExpenseDate
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS RunningTotal
FROM Expenses e
INNER JOIN Users      u ON e.UserID     = u.UserID
INNER JOIN Categories c ON e.CategoryID = c.CategoryID
ORDER BY e.UserID, e.ExpenseDate;
GO

-- 14. CURSOR
DECLARE @CursorUserID   INT;
DECLARE @CursorName     VARCHAR(100);
DECLARE @CursorTotal    DECIMAL(10,2);
DECLARE @MonthParam     CHAR(7) = '2026-04';

DECLARE user_cursor CURSOR FOR
    SELECT UserID, FullName FROM Users WHERE Role = 'user';

OPEN user_cursor;
FETCH NEXT FROM user_cursor INTO @CursorUserID, @CursorName;

WHILE @@FETCH_STATUS = 0
BEGIN
    SET @CursorTotal = dbo.fn_GetMonthlyTotal(@CursorUserID, @MonthParam);
    PRINT 'User: ' + @CursorName +
          ' | April 2026 Total: LKR ' +
          CAST(@CursorTotal AS VARCHAR(20));
    FETCH NEXT FROM user_cursor INTO @CursorUserID, @CursorName;
END;

CLOSE user_cursor;
DEALLOCATE user_cursor;
GO

-- 15. Test Stored Procedures
EXEC dbo.sp_AddExpense
    @UserID = 2, @CategoryID = 1, @Amount = 1350.00,
    @ExpenseDate = '2026-05-09',
    @Description = 'Weekly grocery run',
    @PaymentMethod = 'Card';
GO

EXEC dbo.sp_GetUserExpenseReport
    @UserID = 2, @StartDate = '2026-04-01', @EndDate = '2026-05-31';
GO

EXEC dbo.sp_GetMonthlySummary @UserID = 2, @MonthYear = '2026-04';
GO

-- 16. Test Views
SELECT * FROM vw_MonthlyExpenseSummary;
SELECT * FROM vw_CategoryBudgetStatus;
SELECT * FROM vw_AdminUserOverview;
GO

-- 17. Test Functions
SELECT dbo.fn_GetMonthlyTotal(2, '2026-04')     AS JohnAprilTotal;
SELECT dbo.fn_GetCategoryTotal(2, 1)             AS JohnFoodTotal;
SELECT dbo.fn_IsBudgetExceeded(2, 1, '2026-04')  AS BudgetStatus;
GO

PRINT 'All triggers, functions, views, procedures and queries created!';
GO