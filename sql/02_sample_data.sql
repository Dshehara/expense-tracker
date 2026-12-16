-- EXPENSE TRACKER DATABASE
-- File 2: Sample Data
-- Run this file SECOND in SSMS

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

-- Users (4 records)
-- Password for all sample users: password
INSERT INTO Users (Username, PasswordHash, Email, FullName) VALUES
('john_doe',   '$2a$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', 'john@example.com',  'John Doe'),
('sarah_k',    '$2a$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', 'sarah@example.com', 'Sarah Kumar'),
('mike_silva', '$2a$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', 'mike@example.com',  'Mike Silva'),
('priya_m',    '$2a$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', 'priya@example.com', 'Priya Mendis');
GO

-- Income (10 records)
INSERT INTO Income (UserID, Amount, Source, IncomeDate, Notes) VALUES
(1, 85000.00, 'Monthly Salary',    '2026-04-01', 'April salary'),
(1,  5000.00, 'Freelance Project', '2026-04-15', 'Web design project'),
(2, 72000.00, 'Monthly Salary',    '2026-04-01', 'April salary'),
(2,  3000.00, 'Part-time Work',    '2026-04-20', 'Weekend tutoring'),
(3, 95000.00, 'Monthly Salary',    '2026-04-01', 'April salary'),
(3,  8000.00, 'Bonus',             '2026-04-10', 'Performance bonus'),
(4, 68000.00, 'Monthly Salary',    '2026-04-01', 'April salary'),
(1, 87000.00, 'Monthly Salary',    '2026-05-01', 'May salary'),
(2, 72000.00, 'Monthly Salary',    '2026-05-01', 'May salary'),
(3, 95000.00, 'Monthly Salary',    '2026-05-01', 'May salary');
GO

-- Expenses (30 records)
INSERT INTO Expenses (UserID, CategoryID, Amount, ExpenseDate, Description, PaymentMethod) VALUES
-- John (UserID=1)
(1, 1,  1200.00, '2026-04-02', 'Grocery shopping at Keells',       'Card'),
(1, 2,   850.00, '2026-04-03', 'Uber rides for the week',          'Online'),
(1, 8, 25000.00, '2026-04-05', 'Monthly house rent',               'Bank Transfer'),
(1, 4,  2800.00, '2026-04-07', 'Electricity and water bill',       'Online'),
(1, 1,  1500.00, '2026-04-10', 'Restaurant dinner with family',    'Cash'),
(1, 6,   990.00, '2026-04-12', 'Netflix and Spotify monthly',      'Card'),
(1, 3,  4500.00, '2026-04-15', 'New shoes and shirt',              'Card'),
(1, 5,  1200.00, '2026-04-18', 'Doctor consultation and medicine', 'Cash'),
(1, 1,   750.00, '2026-05-01', 'Weekly groceries',                 'Card'),
(1, 2,   600.00, '2026-05-03', 'Bus and taxi fare',                'Cash'),
-- Sarah (UserID=2)
(2, 1,  2200.00, '2026-04-02', 'Monthly groceries',                'Card'),
(2, 8, 18000.00, '2026-04-05', 'Room rent April',                  'Bank Transfer'),
(2, 7,  5500.00, '2026-04-08', 'Online course subscription',       'Card'),
(2, 4,  1800.00, '2026-04-10', 'Internet and phone bill',          'Online'),
(2, 6,  1200.00, '2026-04-14', 'Movie and dinner outing',          'Cash'),
(2, 2,  1100.00, '2026-04-16', 'Weekly transport costs',           'Cash'),
(2, 5,   800.00, '2026-04-20', 'Pharmacy and vitamins',            'Cash'),
(2, 3,  3200.00, '2026-04-25', 'Clothing purchase',                'Card'),
-- Mike (UserID=3)
(3, 8, 32000.00, '2026-04-01', 'Monthly apartment rent',           'Bank Transfer'),
(3, 1,  3500.00, '2026-04-04', 'Supermarket monthly shop',         'Card'),
(3, 2,  4200.00, '2026-04-06', 'Fuel for car',                     'Card'),
(3, 9, 15000.00, '2026-04-08', 'Weekend trip to Kandy',            'Card'),
(3, 4,  3200.00, '2026-04-10', 'All utilities combined',           'Online'),
(3, 6,  2500.00, '2026-04-15', 'Gaming subscription and movies',   'Card'),
(3, 5,  1500.00, '2026-04-22', 'Gym membership',                   'Card'),
-- Priya (UserID=4)
(4, 1,  1800.00, '2026-04-03', 'Grocery shopping',                 'Cash'),
(4, 7,  8000.00, '2026-04-05', 'University textbooks',             'Card'),
(4, 2,   950.00, '2026-04-07', 'Bus pass monthly',                 'Cash'),
(4, 4,  1600.00, '2026-04-12', 'Phone and internet bill',          'Online'),
(4, 6,   600.00, '2026-04-18', 'Streaming services',               'Card');
GO

-- Budgets (12 records)
INSERT INTO Budgets (UserID, CategoryID, LimitAmount, MonthYear) VALUES
(1, 1,  3000.00, '2026-04'),
(1, 2,  2000.00, '2026-04'),
(1, 8, 30000.00, '2026-04'),
(1, 6,  1500.00, '2026-04'),
(2, 1,  3000.00, '2026-04'),
(2, 7,  6000.00, '2026-04'),
(2, 8, 20000.00, '2026-04'),
(3, 1,  5000.00, '2026-04'),
(3, 2,  5000.00, '2026-04'),
(3, 9, 20000.00, '2026-04'),
(4, 1,  2500.00, '2026-04'),
(4, 7, 10000.00, '2026-04');
GO

PRINT 'All sample data inserted successfully!';
PRINT 'Login password for ALL sample users: password';
GO