# ExpenseTracker

A mobile-responsive web app for tracking daily expenses, income and monthly budgets.
Built with Node.js, Express and Microsoft SQL Server.

## Features
- Register and log in (passwords hashed with bcrypt)
- Add, view, filter (by month) and delete expenses
- Record income
- Dashboard with monthly totals and a spending-by-category chart (pick any month, or all time)
- Monthly budgets per category with progress bars; add, edit and delete budgets
- Edit profile and change password

## Tech Stack
| Layer | Technology |
|-------|-----------|
| Database | Microsoft SQL Server 2025 |
| Backend | Node.js + Express |
| Frontend | EJS + Tailwind CSS |
| Charts | Chart.js |

## Database
Six tables: Users, Categories, Expenses, Budgets, Income, AuditLog.
The `sql/` folder also includes 3 triggers, 3 functions, 2 views, 4 stored procedures
and example queries (joins, UNION, HAVING, CTE, window functions, cursor).

## Setup

### 1. Install
- [SQL Server 2025 Developer](https://www.microsoft.com/en-us/sql-server/sql-server-downloads)
- [SQL Server Management Studio](https://aka.ms/ssmsfullsetup)
- [Node.js](https://nodejs.org)

### 2. Clone and install
```
git clone https://github.com/Dshehara/expense-tracker.git
cd expense-tracker
npm install
```

### 3. Create the database
In SSMS, open and run these files in order:
1. `sql/01_create_tables.sql`
2. `sql/02_sample_data.sql`
3. `sql/03_triggers_functions_views.sql`

### 4. Create the SQL login the app uses
In SSMS, enable SQL Server and Windows Authentication mode
(right-click the server, Properties, Security), restart SQL Server, then run
(replace the password with your own):
```sql
USE master;
CREATE LOGIN expenseadmin WITH PASSWORD = 'YourStrongPassword1!',
    CHECK_POLICY = OFF, CHECK_EXPIRATION = OFF;
GO
USE ExpenseTracker;
CREATE USER expenseadmin FOR LOGIN expenseadmin;
ALTER ROLE db_owner ADD MEMBER expenseadmin;
GO
```

### 5. Find your SQL Server port
Run in SSMS:
```sql
USE master;
EXEC xp_readerrorlog 0, 1, N'Server is listening on';
```
Note the number after `127.0.0.1 <ipv4>`.

### 6. Create your `.env` file
Copy `.env.example` to `.env` and fill it in:
```
DB_USER=expenseadmin
DB_PASSWORD=YourStrongPassword1!
DB_SERVER=127.0.0.1
DB_PORT=<the port from step 5>
DB_NAME=ExpenseTracker
SESSION_SECRET=any-long-random-text
```
`.env` is git-ignored, so your password is never uploaded.

### 7. Run
```
node app.js
```
Open http://localhost:3000 and click **Register**, or log in with a sample account.

## Sample accounts
| Username | Password |
|----------|----------|
| john_doe | password |
| sarah_k | password |
| mike_silva | password |
| priya_m | password |

The sample data is mostly from April and May 2026, so choose those months on the dashboard and budget pages.

## Project Structure
```
expense-tracker/
├── app.js          main server and routes
├── db.js           SQL Server connection (reads .env)
├── .env.example    template for your settings
├── sql/            database scripts
├── views/          EJS pages
│   └── partials/   shared sidebar
└── public/         static files
```

## Troubleshooting
| Problem | Fix |
|---------|-----|
| `Login failed for user 'expenseadmin'` | Enable mixed-mode authentication, restart SQL Server, and check the login password matches `.env` |
| Cannot connect / wrong port | SQL Server may not be running, or its port changed after a restart. Re-run step 5 and update `DB_PORT` |
| `Cannot find module` | Run `npm install` |

## Notes
- SQL Server must be running (Services, SQL Server) before you start the app.
- Never commit your `.env` file.
