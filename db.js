const sql = require('mssql');
require('dotenv').config();

const config = {
    user: process.env.DB_USER,
    password: process.env.DB_PASSWORD,
    server: process.env.DB_SERVER || '127.0.0.1',
    port: parseInt(process.env.DB_PORT, 10),
    database: process.env.DB_NAME || 'ExpenseTracker',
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
        console.log('❌ Connection error:', err.message);
        throw err;
    }
}

module.exports = { sql, getPool };