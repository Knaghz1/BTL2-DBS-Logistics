# Ứng dụng web – Phần 3

> Thư mục này đang chờ khung chung. Nhóm cần chốt các mục dưới đây trước khi code.

## Cần chốt

- [ ] Công nghệ (đề xuất: Node.js + Express + `mysql2`, giao diện HTML/CSS/JS thuần)
- [ ] Đường dẫn API: 3.1 `/api/chuyen-xe` (POST/PUT/DELETE), 3.2 `/api/chuyen-xe/tra-cuu`, 3.3 `/api/thong-ke`
- [ ] Định dạng lỗi trả về: `{ ok: false, code, message }`
- [ ] Cách 3.2 mở form 3.1 (ví dụ hàm `moFormChuyenXe(maChuyen)`)
- [ ] Giao diện chung: menu 3 màn hình, file CSS dùng chung
- [ ] Hiển thị: ngày giờ `dd/mm/yyyy hh:mm`, tiền VND có dấu chấm
- [ ] Hạn chót từng màn hình, ngày ghép thử, máy demo

## Cấu trúc dự kiến

```
app/
├── server.js          khởi tạo Express, đăng ký route
├── db.js              pool kết nối MySQL, đọc cấu hình từ .env
├── routes/
│   ├── chuyenXe.js    3.1
│   ├── traCuu.js      3.2
│   └── thongKe.js     3.3
└── public/            HTML, CSS, JS phía trình duyệt
```
