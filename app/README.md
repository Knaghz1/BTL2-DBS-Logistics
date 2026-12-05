# Ứng dụng web – Phần 3

Node.js + Express + `mysql2`, giao diện HTML/CSS/JS thuần (ES module, không cần build). Ứng dụng kết nối thật tới `LOGISTICS_DB`.

| Màn hình | Trang | Trạng thái |
|---|---|---|
| 3.1 Quản lý chuyến xe (thêm/sửa/xoá qua thủ tục 2.1) | `chuyen-xe.html` | Xong |
| 3.2 Tra cứu chuyến xe | `tra-cuu.html` | Xong |
| 3.3 Thống kê tải trọng | `thong-ke.html` | Chờ làm |

## Chạy ứng dụng

Yêu cầu: Node.js 18 trở lên, MySQL đã cài `LOGISTICS_DB` (chạy đủ script trong `database/`, xem README ở thư mục gốc).

```bash
# 1. Ở thư mục gốc repo: tạo file cấu hình kết nối
cp .env.example .env          # Windows: copy .env.example .env
#    rồi mở .env, điền DB_PASSWORD = mật khẩu root MySQL trên máy bạn

# 2. Cài thư viện và chạy
cd app
npm install
npm start
```

Mở http://localhost:3000. Góc phải thanh tiêu đề hiện **chấm xanh `LOGISTICS_DB · MySQL 8.x`** là đã kết nối CSDL thật.

| Lỗi khi chạy | Cách xử lý |
|---|---|
| `ER_ACCESS_DENIED_ERROR` | Sai `DB_USER`/`DB_PASSWORD` trong `.env` |
| `ER_BAD_DB_ERROR` | Chưa chạy script tạo `LOGISTICS_DB` |
| `ECONNREFUSED` | MySQL chưa chạy (Windows: Services → MySQL80 → Start) |
| `EADDRINUSE` | Cổng 3000 đang bận: đổi `PORT` trong `.env` |

## Cấu trúc

```
app/
├── server.js              Express: phục vụ public/, đăng ký route, xử lý lỗi chung
├── db.js                  Pool kết nối MySQL (đọc .env), callProcedure(tên, [tham số])
├── errors.js              Chuyển lỗi về dạng { ok:false, code, message }
├── routes/
│   ├── danhMuc.js         GET bưu cục, tài xế, phương tiện (dùng chung)
│   ├── traCuu.js          3.2: API tra cứu chuyến xe (sp_TraCuuChuyenXe)
│   └── chuyenXe.js        3.1: API thêm/sửa/xoá chuyến xe
└── public/
    ├── chuyen-xe.html     Màn hình 3.1
    ├── tra-cuu.html       Màn hình 3.2
    ├── thong-ke.html      Màn hình 3.3 (khung)
    ├── css/style.css      Giao diện chung
    └── js/
        ├── api.js         Gọi API, ném ApiError { code, message, field }
        ├── ui.js          Menu + trạng thái CSDL, toast, hộp xác nhận, định dạng ngày/tiền/trạng thái
        ├── chuyen-xe-form.js   Form thêm/sửa + xoá (dùng lại ở 3.2)
        ├── chuyen-xe.js   Logic trang 3.1
        └── tra-cuu.js     Logic trang 3.2
```

## API

Thành công: `{ ok: true, data, message? }`. Lỗi: `{ ok: false, code, message, field? }`.
`code` là mã lỗi MySQL/thủ tục (ví dụ `52006`), `'INPUT'` cho lỗi kiểu dữ liệu phát hiện ở server, `404`, hoặc mã kết nối.

| Phương thức | Đường dẫn | Gọi | Body |
|---|---|---|---|
| GET | `/api/health` | `SELECT DATABASE(), VERSION()` | |
| GET | `/api/danh-muc/buu-cuc` · `/tai-xe` · `/phuong-tien` | SELECT | |
| GET | `/api/chuyen-xe/tra-cuu` | **`sp_TraCuuChuyenXe`** | query: `trangThai`, `buuCucXuatPhat`, `buuCucDen`, `tuKhoa` |
| GET | `/api/chuyen-xe` | SELECT (danh sách ngắn cho 3.1) | |
| GET | `/api/chuyen-xe/ma-goi-y` | `MAX(Ma_Chuyen)+1` | |
| GET | `/api/chuyen-xe/:ma` | SELECT 1 chuyến | |
| POST | `/api/chuyen-xe` | **`sp_ThemChuyenXe`** | `maChuyen, thoiGianDuKien, buuCucXuatPhat, buuCucDen, bienSo, taiXe` |
| PUT | `/api/chuyen-xe/:ma` | **`sp_CapNhatChuyenXe`** | chỉ các trường đổi + `trangThai`; trường không gửi = NULL = giữ nguyên |
| DELETE | `/api/chuyen-xe/:ma` | **`sp_XoaChuyenXe`** | |

Thêm/sửa/xoá **chỉ** đi qua 3 thủ tục 2.1 (không có INSERT/UPDATE/DELETE trong code). Tham số truyền bằng `?`, không nối chuỗi SQL. `thoiGianDuKien` dạng `YYYY-MM-DDTHH:MM` (giờ địa phương).

## Màn hình 3.1

- **Bảng chuyến xe** với tuyến, giờ dự kiến/thực tế, xe, tài xế, số đơn đã gán, trạng thái. Nút Sửa/Xoá tự khoá theo luật nghiệp vụ; di chuột vào nút bị khoá để xem lý do.
- **Form thêm:** gợi ý mã kế tiếp, chọn giờ, bưu cục (combobox), tài xế, và **xe lọc theo tài xế đã chọn**.
- **Form sửa:** khoá mã; chỉ gửi trường đã đổi. Trạng thái chỉ cho các bước hợp lệ (Chờ xuất phát → Bắt đầu chạy / Huỷ; Đang chạy → Đã đến). Đang chạy hoặc huỷ thì khoá kế hoạch; chuyến đã gán đơn thì khoá tuyến. Đổi trạng thái có hộp xác nhận.
- **Xoá:** hộp xác nhận kèm tóm tắt chuyến.
- **Kiểm tra dữ liệu 2 lớp:** giao diện kiểm tra trước (ô bỏ trống, mã không phải số, giờ ở quá khứ, trùng bưu cục, chưa đổi gì); thủ tục kiểm tra luật nghiệp vụ. Lỗi từ thủ tục hiện nguyên văn kèm mã (ví dụ **Lỗi 52006**) và tô đỏ ô liên quan.
- **Công tắc "Kiểm tra dữ liệu ở giao diện"**: tắt đi để gửi thẳng dữ liệu xuống thủ tục và xem lỗi do CSDL trả về (dùng khi demo).

## Dùng lại form 3.1 ở màn hình 3.2

```js
import { moFormChuyenXe, xoaChuyenXe } from './js/chuyen-xe-form.js';

moFormChuyenXe({ onSaved: () => taiLaiDanhSach() });                 // nút "Tạo mới"
moFormChuyenXe({ maChuyen: 6, onSaved: () => taiLaiDanhSach() });    // nút Sửa trên dòng
xoaChuyenXe(dong /* object có Ma_Chuyen... hoặc chỉ mã */, { onDeleted: () => taiLaiDanhSach() });
```

Hoặc chuyển trang: `chuyen-xe.html?them=1`, `chuyen-xe.html?sua=6`.

Thêm route cho 3.2/3.3 trong `server.js` (xem chú thích ở đó), dùng `callProcedure('sp_TraCuuChuyenXe', [...])` trong `db.js`, và `renderHeader()` trong `ui.js` để có menu chung.

## Kịch bản demo 3.1

1. Mở trang: chỉ chấm xanh kết nối CSDL; nút Xoá của chuyến 1–5 (đã đến), 8 (đã gán đơn) bị khoá.
2. **Thêm** chuyến mới (mã gợi ý 11): chọn tài xế 5 → danh sách xe chỉ còn 2 xe của tài xế 5 → Lưu → dòng mới được tô vàng.
3. Bấm Lưu khi bỏ trống / chọn trùng bưu cục → lỗi hiện ngay ở từng ô.
4. **Sửa** chuyến 11: đổi giờ → Lưu. Mở lại, chọn "Bắt đầu chạy" → xác nhận → có giờ xuất phát thực tế, nút Xoá bị khoá. Mở lại: kế hoạch bị khoá, chỉ còn "Xác nhận đã đến đích".
5. **Xoá** chuyến 7 → xác nhận → biến mất khỏi bảng.
6. **Tắt** "Kiểm tra dữ liệu ở giao diện" để thủ tục tự bắt lỗi:
   - Thêm chuyến xuất phát trùng đích → **Lỗi 52006**.
   - Chọn xe của tài xế khác → **Lỗi 52015**.
   - Xoá chuyến 8 → **Lỗi 52203** (đã gán đơn). Xoá chuyến 9 → **Lỗi 52202** (đang chạy).
   - Sửa chuyến 1 → **Lỗi 52102** (đã đến).

Sau khi demo, chạy lại script `database/` nếu muốn trả dữ liệu về như ban đầu.
