// Kết nối MySQL dùng chung cho cả 3 màn hình.
// Cấu hình đọc từ file .env ở thư mục gốc repo (sao chép từ .env.example).
const path = require('path');
require('dotenv').config({ path: path.resolve(__dirname, '..', '.env') });
const mysql = require('mysql2/promise');

const host = process.env.DB_HOST || 'localhost';
const isLocalHost = ['localhost', '127.0.0.1', '::1'].includes(host);

const pool = mysql.createPool({
  host,
  port: Number(process.env.DB_PORT || 3306),
  user: process.env.DB_USER || 'root',
  password: process.env.DB_PASSWORD || '',
  database: process.env.DB_NAME || 'LOGISTICS_DB',
  charset: 'utf8mb4',
  // Trả DATETIME về dạng chuỗi 'YYYY-MM-DD HH:MM:SS' để không bị lệch múi giờ
  // khi chuyển qua lại giữa MySQL, Node và trình duyệt.
  dateStrings: true,
  waitForConnections: true,
  connectionLimit: 10,
  // MySQL 8 xác thực bằng caching_sha2_password. Kết nối tới máy này (localhost) không đi qua mạng
  // nên cho phép lấy khoá công khai của server; kết nối tới máy khác thì đặt DB_SSL=true để dùng TLS.
  ...(process.env.DB_SSL === 'true'
    ? { ssl: { rejectUnauthorized: false } }
    : { allowPublicKeyRetrieval: isLocalHost }),
});

/**
 * Gọi một thủ tục lưu trữ với danh sách tham số (dùng dấu ? nên không bị SQL injection).
 * Trả về các dòng của tập kết quả ĐẦU TIÊN mà thủ tục SELECT ra.
 * Lưu ý: các thủ tục 2.1 tự mở/commit transaction, nên phải gọi ở chế độ autocommit.
 */
async function callProcedure(name, params = []) {
  if (!/^[A-Za-z_][A-Za-z0-9_]*$/.test(name)) {
    throw new Error(`Tên thủ tục không hợp lệ: ${name}`);
  }
  const placeholders = params.map(() => '?').join(', ');
  const [results] = await pool.query(`CALL ${name}(${placeholders})`, params);
  // Với CALL, mysql2 trả về mảng: [rows của SELECT thứ nhất, ..., ResultSetHeader]
  return Array.isArray(results) && Array.isArray(results[0]) ? results[0] : [];
}

module.exports = { pool, callProcedure };
