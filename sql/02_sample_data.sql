-- =============================================
-- EXPENSE TRACKER DATABASE
-- File 2: Sample Data
-- Run this file SECOND in SSMS
-- =============================================

USE ExpenseTracker;
GO

-- Categories (10 records)
INSERT INTO Categories (CategoryName, Description, Icon) VALUES
('Food & Dining',    'Restaurants, groceries, food delivery',  'utensils'),
('Transport',        'Fuel, bus, taxi, uber',                  'car'),
('Shopping',         'Clothes, electronics, general shopping', 'shopping-bag'),
('Utilities',        'Electricity, water, internet, phone',    'zap'),
('Health',           'Medicine, doctor, hospital',             'heart'),
('Entertainment',    'Movies, games, subscriptions',           'film'),
('Education',        'Books, courses, tuition fees',           'book'),
('Rent & Housing',   'Rent, maintenance, repairs',             'home'),
('Travel',           'Hotels, flights, vacation expenses',     'map'),
('Miscellaneous',    'Other uncategorized expenses',           'more-horizontal');
GO

-- Users (5 records)
-- Password for all users: password123 (bcrypt hash)
INSERT INTO Users (Username, PasswordHash, Email, FullName, Role) VALUES
('admin',
 '$2b$10$PmkWhNMDnMqpSqoBpHjMt.5NBq0K.rJPMNX4MoEf1yBjCVJ5pIJoG',
 'admin@expensetracker.com', 'System Admin', 'admin'),
('john_doe',
 '$2b$10$PmkWhNMDnMqpSqoBpHjMt.5NBq0K.rJPMNX4MoEf1yBjCVJ5pIJoG',
 'john@example.com', 'John Doe', 'user'),
('sarah_k',
 '$2b$10$PmkWhNMDnMqpSqoBpHjMt.5NBq0K.rJPMNX4MoEf1yBjCVJ5pIJoG',
 'sarah@example.com', 'Sarah Kumar', 'user'),
('mike_silva',
 '$2b$10$PmkWhNMDnMqpSqoBpHjMt.5NBq0K.rJPMNX4MoEf1yBjCVJ5pIJoG',
 'mike@example.com', 'Mike Silva', 'user'),
('priya_m',
 '$2b$10$PmkWhNMDnMqpSqoBpHjMt.5NBq0K.rJPMNX4MoEf1yBjCVJ5pIJoG',
 'priya@example.com', 'Priya Mendis', 'user');
GO

-- Income (10 records)
INSERT INTO Income (UserID, Amount, Source, IncomeDate, Notes) VALUES
(2, 85000.00, 'Monthly Salary',    '2026-04-01', 'April salary'),
(2,  5000.00, 'Freelance Project', '2026-04-15', 'Web design project'),
(3, 72000.00, 'Monthly Salary',    '2026-04-01', 'April salary'),
(3,  3000.00, 'Part-time Work',    '2026-04-20', 'Weekend tutoring'),
(4, 95000.00, 'Monthly Salary',    '2026-04-01', 'April salary'),
(4,  8000.00, 'Bonus',             '2026-04-10', 'Performance bonus'),
(5, 68000.00, 'Monthly Salary',    '2026-04-01', 'April salary'),
(2, 87000.00, 'Monthly Salary',    '2026-05-01', 'May salary'),
(3, 72000.00, 'Monthly Salary',    '2026-05-01', 'May salary'),
(4, 95000.00, 'Monthly Salary',    '2026-05-01', 'May salary');
GO

-- Expenses (30 records)
INSERT INTO Expenses (UserID, CategoryID, Amount, ExpenseDate, Description, PaymentMethod) VALUES
-- John (UserID=2)
(2, 1,  1200.00, '2026-04-02', 'Grocery shopping at Keells',       'Card'),
(2, 2,   850.00, '2026-04-03', 'Uber rides for the week',          'Online'),
(2, 8, 25000.00, '2026-04-05', 'Monthly house rent',               'Bank Transfer'),
(2, 4,  2800.00, '2026-04-07', 'Electricity and water bill',       'Online'),
(2, 1,  1500.00, '2026-04-10', 'Restaurant dinner with family',    'Cash'),
(2, 6,   990.00, '2026-04-12', 'Netflix and Spotify monthly',      'Card'),
(2, 3,  4500.00, '2026-04-15', 'New shoes and shirt',              'Card'),
(2, 5,  1200.00, '2026-04-18', 'Doctor consultation and medicine', 'Cash'),
(2, 1,   750.00, '2026-05-01', 'Weekly groceries',                 'Card'),
(2, 2,   600.00, '2026-05-03', 'Bus and taxi fare',                'Cash'),
-- Sarah (UserID=3)
(3, 1,  2200.00, '2026-04-02', 'Monthly groceries',                'Card'),
(3, 8, 18000.00, '2026-04-05', 'Room rent April',                  'Bank Transfer'),
(3, 7,  5500.00, '2026-04-08', 'Online course subscription',       'Card'),
(3, 4,  1800.00, '2026-04-10', 'Internet and phone bill',          'Online'),
(3, 6,  1200.00, '2026-04-14', 'Movie and dinner outing',          'Cash'),
(3, 2,  1100.00, '2026-04-16', 'Weekly transport costs',           'Cash'),
(3, 5,   800.00, '2026-04-20', 'Pharmacy and vitamins',            'Cash'),
(3, 3,  3200.00, '2026-04-25', 'Clothing purchase',                'Card'),
-- Mike (UserID=4)
(4, 8, 32000.00, '2026-04-01', 'Monthly apartment rent',           'Bank Transfer'),
(4, 1,  3500.00, '2026-04-04', 'Supermarket monthly shop',         'Card'),
(4, 2,  4200.00, '2026-04-06', 'Fuel for car',                     'Card'),
(4, 9, 15000.00, '2026-04-08', 'Weekend trip to Kandy',            'Card'),
(4, 4,  3200.00, '2026-04-10', 'All utilities combined',           'Online'),
(4, 6,  2500.00, '2026-04-15', 'Gaming subscription and movies',   'Card'),
(4, 5,  1500.00, '2026-04-22', 'Gym membership',                   'Card'),
-- Priya (UserID=5)
(5, 1,  1800.00, '2026-04-03', 'Grocery shopping',                 'Cash'),
(5, 7,  8000.00, '2026-04-05', 'University textbooks',             'Card'),
(5, 2,   950.00, '2026-04-07', 'Bus pass monthly',                 'Cash'),
(5, 4,  1600.00, '2026-04-12', 'Phone and internet bill',          'Online'),
(5, 6,   600.00, '2026-04-18', 'Streaming services',               'Card');
GO

-- Budgets (12 records)
INSERT INTO Budgets (UserID, CategoryID, LimitAmount, MonthYear) VALUES
(2, 1,  3000.00, '2026-04'),
(2, 2,  2000.00, '2026-04'),
(2, 8, 30000.00, '2026-04'),
(2, 6,  1500.00, '2026-04'),
(3, 1,  3000.00, '2026-04'),
(3, 7,  6000.00, '2026-04'),
(3, 8, 20000.00, '2026-04'),
(4, 1,  5000.00, '2026-04'),
(4, 2,  5000.00, '2026-04'),
(4, 9, 20000.00, '2026-04'),
(5, 1,  2500.00, '2026-04'),
(5, 7, 10000.00, '2026-04');
GO

PRINT 'All sample data inserted successfully!';
PRINT 'Login password for ALL users: Password@123';
GO