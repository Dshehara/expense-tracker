const sql = require('mssql');

const config = {
    server: '127.0.0.1',
    port: 55736,
    database: 'ExpenseTracker',
    user: 'expenseadmin',
    password: 'Admin@1234',
    options: {
        encrypt: false,
        trustServerCertificate: true,
        enableArithAbort: true
    }
};

let pool = null;

async function getPool() {
    if (pool) return pool;
    try {
        pool = await new sql.ConnectionPool(config).connect();
        console.log('✅ Connected to SQL Server!');
        return pool;
    } catch (err) {
        pool = null;
        console.log('❌ Error:', err.message);
        throw err;
    }
}

module.exports = { sql, getPool };