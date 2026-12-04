# BTL2 – Hệ cơ sở dữ liệu: Hệ thống Logistics

Bài tập lớn 2 môn Hệ cơ sở dữ liệu. CSDL **MySQL 8.0.16+** (`LOGISTICS_DB`, 22 bảng) và ứng dụng web minh hoạ kết nối CSDL (Phần 3).

## Cấu trúc

```
database/   Script SQL Phần 1 + Phần 2 và README chi tiết từng phần
app/        Ứng dụng web Phần 3 (3.1, 3.2, 3.3)
```

## 1. Cài CSDL

Mở MySQL Workbench, kết nối `Local instance`, rồi mở từng file trong `database/` và bấm ⚡ (chạy cả file) **theo đúng thứ tự**. Nếu cần làm lại từ đầu: `DROP DATABASE IF EXISTS LOGISTICS_DB;`

| # | File | Phần | Kết quả mong đợi |
|---:|---|---|---|
| 1 | `BTL2_1_1_MySQL.sql` | 1.1 Bảng, khoá, CHECK | 22 bảng |
| 2 | `BTL2_1_1_constraints.sql` | 1.1 Ràng buộc ngữ nghĩa (trigger) | |
| 3 | `BTL2_2_1_CHUYEN_XE_MySQL.sql` | 2.1 Thủ tục thêm/sửa/xoá `CHUYEN_XE` | |
| 4 | `BTL2_2_2_1_epod_trigger.sql` | 2.2.1 Trigger ràng buộc ePOD | |
| 5 | `BTL2_2_2_2_derived_trigger.sql` | 2.2.2 Trigger thuộc tính dẫn xuất | |
| 6 | `BTL2_2_3_procedures.sql` | 2.3 Thủ tục truy vấn | |
| 7 | `BTL2_2_4_functions.sql` | 2.4 Hàm (cursor, IF/LOOP) | |
| 8 | `BTL2_1_2_seed_data.sql` | 1.2 Dữ liệu mẫu | Tổng 234 dòng |
| 9 | `BTL2_2_2_1_epod_trigger_test.sql` | Test 2.2.1 | 6/6 PASS |
| 10 | `BTL2_2_2_2_derived_trigger_test.sql` | Test 2.2.2 | 11/11 PASS |
| 11 | `BTL2_2_3_procedures_test.sql` | Minh hoạ 2.3 | Các bảng kết quả |
| 12 | `BTL2_2_4_functions_test.sql` | Test 2.4 | 8/8 PASS |

Các file test đều ROLLBACK, không làm thay đổi dữ liệu mẫu và chạy lại được nhiều lần. Dấu ⚠ vàng "does not exist" khi chạy lần đầu là bình thường.

Chi tiết: `database/README_constraints_seed_trigger.md` (1.1, 1.2, 2.2.1), `database/README_BTL2_2_1_MySQL.md` (2.1), `database/README_BTL2_2_2_2_derived_trigger.md` (2.2.2).

## 2. Routine dùng cho ứng dụng (Phần 3)

| Routine | Phần | Dùng ở |
|---|---|---|
| `sp_ThemChuyenXe(ma, thoi_gian_du_kien, bc_xuat_phat, bc_den, bien_so, tai_xe)` | 2.1 | 3.1 thêm |
| `sp_CapNhatChuyenXe(ma, thoi_gian, bc_xp, bc_den, bien_so, tai_xe, trang_thai)` – 7 tham số, NULL = giữ nguyên | 2.1 | 3.1, 3.2 sửa |
| `sp_XoaChuyenXe(ma)` | 2.1 | 3.1, 3.2 xoá |
| `sp_TraCuuChuyenXe(trang_thai, bc_xuat_phat, bc_den, tu_khoa)` | 2.3 | 3.2 danh sách, tìm kiếm |
| `sp_ThongKeTaiTrongChuyenXe(trang_thai, tu_ngay, den_ngay, so_don_toi_thieu, ty_le_tai_toi_thieu)` | 2.3 | 3.3 |
| `fn_TinhTyLeSuDungTaiTrongChuyen(ma_chuyen)` | 2.4 | 3.3 (tuỳ chọn) |
| `fn_TinhTongTienCODChuaDoiSoatKH(ma_khach_hang)` | 2.4 | 3.3 (tuỳ chọn) |

Thủ tục báo lỗi bằng `SIGNAL` với mã riêng (52xxx: 2.1, 53001: 2.2.2, 54xxx: 2.4; 1644: trigger ràng buộc) kèm thông báo tiếng Việt. Ứng dụng hiển thị nguyên văn mã và thông báo. Thủ tục 2.1 tự quản lý transaction, nên gọi ở chế độ autocommit.

## 3. Ứng dụng (Phần 3)

Cách chạy: tạo `.env` từ `.env.example` (điền mật khẩu MySQL), rồi `cd app && npm install && npm start` và mở http://localhost:3000. Chi tiết: `app/README.md`.

| Màn hình | Nội dung | Phụ trách |
|---|---|---|
| 3.1 | Thêm / sửa / xoá chuyến xe (gọi thủ tục 2.1) | Khang (xong) |
| 3.2 | Danh sách chuyến xe từ `sp_TraCuuChuyenXe`: tìm kiếm, sắp xếp, sửa/xoá trên từng dòng, mở form 3.1 để tạo mới | _(điền tên)_ |
| 3.3 | Minh hoạ thủ tục 2.3 / hàm 2.4 (thống kê tải trọng) | _(điền tên)_ |

## Quy ước làm việc

- Mỗi người làm trên nhánh riêng: `feature/3.1`, `feature/3.2`, `feature/3.3`, rồi tạo Pull Request vào `main`.
- **Không commit file `.env`** (chứa mật khẩu MySQL). Sao chép `.env.example` thành `.env` và điền mật khẩu trên máy mình.
- Sửa file SQL trong `database/` thì báo cả nhóm và chạy lại đủ 12 file để kiểm tra.
