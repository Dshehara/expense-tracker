-- =============================================
-- EXPENSE TRACKER DATABASE
-- File 1: Create Database & Tables
-- Run this file FIRST in SSMS
-- =============================================

-- Create Database
CREATE DATABASE ExpenseTracker;
GO

USE ExpenseTracker;
GO

-- 1. Users Table
CREATE TABLE Users (
    UserID       INT IDENTITY(1,1) PRIMARY KEY,
    Username     VARCHAR(50)  NOT NULL UNIQUE,
    PasswordHash VARCHAR(255) NOT NULL,
    Email        VARCHAR(100) NOT NULL UNIQUE,
    FullName     VARCHAR(100) NOT NULL,
    Role         VARCHAR(10)  NOT NULL DEFAULT 'user'
                 CHECK (Role IN ('user', 'admin')),
    IsActive     BIT          NOT NULL DEFAULT 1,
    CreatedAt    DATETIME     NOT NULL DEFAULT GETDATE()
);
GO

-- 2. Categories Table
CREATE TABLE Categories (
    CategoryID   INT IDENTITY(1,1) PRIMARY KEY,
    CategoryName VARCHAR(50)  NOT NULL UNIQUE,
    Description  VARCHAR(200),
    Icon         VARCHAR(50),
    CreatedAt    DATETIME NOT NULL DEFAULT GETDATE()
);
GO

-- 3. Expenses Table
CREATE TABLE Expenses (
    ExpenseID     INT IDENTITY(1,1) PRIMARY KEY,
    UserID        INT            NOT NULL,
    CategoryID    INT            NOT NULL,
    Amount        DECIMAL(10,2)  NOT NULL CHECK (Amount > 0),
    ExpenseDate   DATE           NOT NULL,
    Description   VARCHAR(255),
    PaymentMethod VARCHAR(20)    NOT NULL DEFAULT 'Cash'
                  CHECK (PaymentMethod IN ('Cash','Card','Bank Transfer','Online')),
    CreatedAt     DATETIME       NOT NULL DEFAULT GETDATE(),
    FOREIGN KEY (UserID)     REFERENCES Users(UserID),
    FOREIGN KEY (CategoryID) REFERENCES Categories(CategoryID)
);
GO

-- 4. Budgets Table
CREATE TABLE Budgets (
    BudgetID     INT IDENTITY(1,1) PRIMARY KEY,
    UserID       INT           NOT NULL,
    CategoryID   INT           NOT NULL,
    LimitAmount  DECIMAL(10,2) NOT NULL CHECK (LimitAmount > 0),
    MonthYear    CHAR(7)       NOT NULL,
    CreatedAt    DATETIME      NOT NULL DEFAULT GETDATE(),
    FOREIGN KEY (UserID)     REFERENCES Users(UserID),
    FOREIGN KEY (CategoryID) REFERENCES Categories(CategoryID),
    CONSTRAINT UQ_Budget UNIQUE (UserID, CategoryID, MonthYear)
);
GO

-- 5. Income Table
CREATE TABLE Income (
    IncomeID   INT IDENTITY(1,1) PRIMARY KEY,
    UserID     INT           NOT NULL,
    Amount     DECIMAL(10,2) NOT NULL CHECK (Amount > 0),
    Source     VARCHAR(100)  NOT NULL,
    IncomeDate DATE          NOT NULL,
    Notes      VARCHAR(255),
    CreatedAt  DATETIME      NOT NULL DEFAULT GETDATE(),
    FOREIGN KEY (UserID) REFERENCES Users(UserID)
);
GO

-- 6. AuditLog Table
CREATE TABLE AuditLog (
    LogID      INT IDENTITY(1,1) PRIMARY KEY,
    UserID     INT          NULL,
    Action     VARCHAR(20)  NOT NULL,
    TableName  VARCHAR(50)  NOT NULL,
    OldValue   VARCHAR(MAX) NULL,
    NewValue   VARCHAR(MAX) NULL,
    LogTime    DATETIME     NOT NULL DEFAULT GETDATE(),
    FOREIGN KEY (UserID) REFERENCES Users(UserID)
);
GO

PRINT 'All tables created successfully!';
GO