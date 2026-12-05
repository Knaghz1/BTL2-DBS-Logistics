const path = require('path');
const express = require('express');
const { pool } = require('./db');
const { toApiError, asyncRoute } = require('./errors');

const app = express();
app.use(express.json());
app.use(express.static(path.join(__dirname, 'public')));

// Kiểm tra kết nối CSDL (hiển thị trên thanh tiêu đề của mọi màn hình).
app.get('/api/health', asyncRoute(async (req, res) => {
  const [rows] = await pool.query('SELECT DATABASE() AS db, VERSION() AS version');
  res.json({ ok: true, data: rows[0] });
}));

// Danh mục dùng chung (bưu cục, tài xế, phương tiện).
app.use('/api/danh-muc', require('./routes/danhMuc'));
// 3.2 - Tra cứu chuyến xe (đặt TRƯỚC /api/chuyen-xe).
app.use('/api/chuyen-xe/tra-cuu', require('./routes/traCuu'));
// 3.1 - Thêm / sửa / xoá chuyến xe.
app.use('/api/chuyen-xe', require('./routes/chuyenXe'));
// 3.3: đăng ký route tại đây khi hoàn thành, ví dụ:
// app.use('/api/thong-ke', require('./routes/thongKe'));
// Danh mục dùng chung (bưu cục, tài xế, phương tiện).
app.use('/api/danh-muc', require('./routes/danhMuc'));
// 3.1 - Thêm / sửa / xoá chuyến xe.
app.use('/api/chuyen-xe', require('./routes/chuyenXe'));
// 3.3 - Thống kê tải trọng & đối soát COD.
app.use('/api/thong-ke', require('./routes/thongKe'));

app.use('/api', (req, res) => {
  res.status(404).json({ ok: false, code: 404, message: `Không có API ${req.method} ${req.originalUrl}` });
});

// eslint-disable-next-line no-unused-vars
app.use((err, req, res, next) => {
  if (err && err.type === 'entity.parse.failed') {
    return res.status(400).json({ ok: false, code: 'INPUT', message: 'Dữ liệu gửi lên không phải JSON hợp lệ.' });
  }
  const { status, body } = toApiError(err);
  res.status(status).json(body);
});

const PORT = Number(process.env.PORT || 3000);
app.listen(PORT, () => {
  console.log(`Ứng dụng chạy tại http://localhost:${PORT}`);
  pool.query('SELECT DATABASE() AS db')
    .then(([rows]) => console.log(`Đã kết nối CSDL ${rows[0].db}`))
    .catch((err) => console.error(`CHƯA kết nối được CSDL: ${err.code || err.message}. Kiểm tra file .env`));
});
