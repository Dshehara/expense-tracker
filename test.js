const { sql, getPool } = require('./db');

async function test() {
    try {
        const pool = await getPool();
        const result = await pool.request()
            .query('SELECT COUNT(*) AS Total FROM Users');
        console.log('✅ Success!');
        console.log('👥 Users in database:', result.recordset[0].Total);
        await sql.close();
    } catch (err) {
        console.log('❌ Failed:', err.message);
    }
}

test();