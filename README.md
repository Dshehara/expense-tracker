# ExpenseTracker

A mobile-responsive web app for tracking daily expenses, income and monthly budgets.
Built with Node.js, Express and Microsoft SQL Server.

## Features
- Register and log in (passwords hashed with bcrypt)
- Add, view, filter (by month) and delete expenses
- Record income
- Set monthly budgets per category and track progress
- Dashboard with spending charts (Chart.js)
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
The `sql/` folder also includes triggers, functions, views, stored procedures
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
(right-click the server, Properties, Security), restart SQL Server, then run:
```sql
USE master;
CREATE LOGIN expenseadmin WITH PASSWORD = 'Admin@1234',
    CHECK_POLICY = OFF, CHECK_EXPIRATION = OFF;
GO
USE ExpenseTracker;
CREATE USER expenseadmin FOR LOGIN expenseadmin;
ALTER ROLE db_owner ADD MEMBER expenseadmin;
GO
```

### 5. Set your SQL Server port
Run in SSMS:
```sql
USE master;
EXEC xp_readerrorlog 0, 1, N'Server is listening on';
```
Put the `127.0.0.1 <ipv4>` port number into the `port:` line in `db.js`.

### 6. Run
```
node app.js
```
Open http://localhost:3000 and click **Register** to create an account.

## Project Structure
```
expense-tracker/
├── app.js        main server and routes
├── db.js         SQL Server connection
├── sql/          database scripts
├── views/        EJS pages
└── public/       static files
```

## Notes
- SQL Server must be running (Services, SQL Server) before you start the app.
- The port can change after a restart, so re-check it if the connection fails.
- `db.js` contains the local database password. Move it to a `.env` file before deploying anywhere public.