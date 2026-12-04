# BTL2 – 2.2.2: Trigger tính thuộc tính dẫn xuất (MySQL)

**CSDL:** MySQL 8.0.16 trở lên (khuyến nghị 8.4 LTS), `LOGISTICS_DB`.
**File:** `BTL2_2_2_2_derived_trigger.sql` (trigger), `BTL2_2_2_2_derived_trigger_test.sql` (kiểm thử).
**Phụ thuộc:** `BTL2_1_1_MySQL.sql`, `BTL2_1_1_constraints.sql` (cần các trigger RB11 có sẵn).

## 1. Thuộc tính dẫn xuất được chọn

Bảng `PHIEN_DOI_SOAT_KH` biểu diễn một lần công ty chuyển tiền thu hộ (COD) cho khách hàng sau khi trừ cước. Ba cột của bảng không được nhập tay mà được tính từ các đơn hàng thuộc phiên (`DON_HANG.Ma_Phien_Doi_Soat_KH`) và các voucher đã áp dụng cho các đơn đó (`AP_DUNG`).

| Ký hiệu | Cột | Công thức |
|---|---|---|
| B1 | `Tong_Tien_Cod` | Σ `DON_HANG.Tien_COD_Thuc_Thu` của các đơn thuộc phiên |
| B2 | `Tong_Cuoc_Phi_Va_Phu_Phi` | Σ (`DON_HANG.Tong_Cuoc_Phi` − Σ `AP_DUNG.Gia_Tri_Giam_Thuc_Te` của đơn) |
| A | `So_Tien_Thuc_Nhan` | B1 − B2 |

A được tính từ hai thuộc tính dẫn xuất B1 và B2. Vì vậy thủ tục tính luôn tính B1 và B2 trước, sau đó mới tính A, và không giả định B1, B2 đã có sẵn trong bảng.

Phiên có tổng cước sau giảm lớn hơn tổng COD (A < 0) không được hỗ trợ: cột `So_Tien_Thuc_Nhan` có CHECK `>= 0`, và hệ thống chưa mô hình hoá việc khách phải trả thêm. Khi đó trigger báo lỗi **53001** kèm số tiền cụ thể, và thao tác gây ra lỗi bị huỷ.

## 2. Cài đặt

Chạy trong MySQL Workbench theo thứ tự:

| Thứ tự | File |
|---:|---|
| 1 | `BTL2_1_1_MySQL.sql` |
| 2 | `BTL2_1_1_constraints.sql` |
| 3 | `BTL2_2_1_CHUYEN_XE_MySQL.sql` |
| 4 | `BTL2_2_2_1_epod_trigger.sql` |
| **5** | **`BTL2_2_2_2_derived_trigger.sql`** |
| 6 | `BTL2_1_2_seed_data.sql` |
| 7 | `BTL2_2_2_1_epod_trigger_test.sql` |
| **8** | **`BTL2_2_2_2_derived_trigger_test.sql`** |

File trigger có thể chạy trước hoặc sau dữ liệu mẫu, vì giá trị tính ra trùng với giá trị trong `BTL2_1_2_seed_data.sql`. File xoá rồi tạo lại các routine của chính nó, nên chạy lại nhiều lần được. Cuối file có một câu `SELECT` hiển thị 3 cột dẫn xuất của các phiên để kiểm tra nhanh.

## 3. Thao tác DML làm thay đổi giá trị và trigger tương ứng

| Bảng | Thao tác | Ảnh hưởng | Trigger |
|---|---|---|---|
| `DON_HANG` | INSERT đơn có gắn phiên | B1, B2 → A | `ai_don_hang_phien` |
| `DON_HANG` | UPDATE `Ma_Phien_Doi_Soat_KH` | Phiên cũ **và** phiên mới | `au_don_hang_phien` |
| `DON_HANG` | UPDATE `Tien_COD_Thuc_Thu` | B1 → A | `au_don_hang_phien` |
| `DON_HANG` | UPDATE `Tong_Cuoc_Phi` | B2 → A | `au_don_hang_phien` |
| `DON_HANG` | DELETE đơn có gắn phiên | B1, B2 → A | `ad_don_hang_phien` |
| `AP_DUNG` | INSERT voucher | B2 → A | `ai_ap_dung_phien` |
| `AP_DUNG` | UPDATE `Gia_Tri_Giam_Thuc_Te` hoặc `Ma_Don_Hang` | B2 → A (cả đơn cũ và đơn mới) | `au_ap_dung_phien` |
| `AP_DUNG` | DELETE voucher | B2 → A | `ad_ap_dung_phien` |
| `PHIEN_DOI_SOAT_KH` | INSERT (nhập tay 3 cột) | Bỏ qua giá trị nhập, tính lại | `bi_phien_dan_xuat` |
| `PHIEN_DOI_SOAT_KH` | UPDATE sửa tay 3 cột | Bỏ qua giá trị nhập, tính lại | `bu_phien_dan_xuat` |

Các thay đổi khác (ví dụ chỉ đổi trạng thái đơn) không ảnh hưởng tới công thức, nên trigger không tính lại.

## 4. Cấu trúc cài đặt

| Thành phần | Vai trò |
|---|---|
| `sp_TinhTongPhienDoiSoat(p_Ma_Phien, OUT cod, OUT phi, OUT thuc_nhan)` | Chỉ tính, không ghi. Tính B1, rồi B2, rồi A = B1 − B2. Báo lỗi 53001 nếu A < 0. |
| `sp_CapNhatPhienDoiSoat(p_Ma_Phien)` | Gọi thủ tục tính rồi `UPDATE` 3 cột của phiên. Bỏ qua khi mã phiên là NULL (đơn chưa gắn phiên). |
| `sp_CapNhatPhienTheoDon(p_Ma_Don_Hang)` | Tìm phiên của đơn rồi cập nhật phiên đó; dùng cho trigger trên `AP_DUNG`. |

Các quyết định thiết kế:

- **Một chỗ duy nhất chứa công thức.** Cả 8 trigger đều gọi chung thủ tục tính, nên công thức không bị lặp lại.
- **Trigger đặt trên bảng nguồn, cập nhật sang bảng khác.** MySQL không cho trigger sửa chính bảng đang kích hoạt nó (lỗi 1442). Trigger trên `DON_HANG`/`AP_DUNG` cập nhật `PHIEN_DOI_SOAT_KH`, là bảng khác, nên hợp lệ. Trigger trên `PHIEN_DOI_SOAT_KH` là `BEFORE` và chỉ gán `NEW.*`.
- **Thứ tự trigger.** `bi_phien_dan_xuat` và `bu_phien_dan_xuat` khai báo `PRECEDES bi_phien_doi_soat` / `PRECEDES bu_phien_doi_soat`. Nhờ vậy giá trị được tính đúng **trước** khi trigger RB11 có sẵn kiểm tra điều kiện chốt phiên.
- **Không đụng tới dữ liệu đã chốt.** Phiên `THANH_CONG` đã được các trigger RB11 có sẵn bảo vệ (`bu_don_hang_cod`, `*_ap_dung_chot`, `bu_phien_doi_soat`). Với phiên đã chốt, `bu_phien_dan_xuat` không tính lại mà để `bu_phien_doi_soat` báo lỗi.

## 5. Kiểm thử

Chạy `BTL2_2_2_2_derived_trigger_test.sql` sau khi đã nạp dữ liệu mẫu. Các bước chạy nối tiếp trong một transaction và `ROLLBACK` ở cuối, nên dữ liệu mẫu không thay đổi và có thể chạy lại nhiều lần. Kết quả hiển thị trong một bảng gồm các cột `Test_Case`, `Result`, `Ma_Phien`, `Tong_Tien_Cod`, `Tong_Phi`, `Thuc_Nhan`, `Error_Code`, `Error_Message`.

Dữ liệu tạm dùng trong test: phiên 901, 902 của khách hàng 6; đơn 109 (COD 300.000, cước 70.000); đơn 110 (COD 100.000, cước 40.000); đơn có sẵn 106, 107 (COD 0, cước 50.000 / 60.000); voucher GIAM02 (giảm 10.000).

| ID | Thao tác | Phiên | B1 / B2 / A mong đợi | Mã lỗi |
|---|---|---:|---|---:|
| T01 | INSERT phiên 901, cố ý nhập tay 999 | 901 | 0 / 0 / 0 | 0 |
| T02 | INSERT đơn 109 gắn vào phiên 901 | 901 | 300.000 / 70.000 / 230.000 | 0 |
| T03 | INSERT voucher GIAM02 cho đơn 109 | 901 | 300.000 / 60.000 / 240.000 | 0 |
| T04 | UPDATE COD thực thu đơn 109 = 250.000 | 901 | 250.000 / 60.000 / 190.000 | 0 |
| T05 | UPDATE gắn đơn 106 vào phiên 901 | 901 | 250.000 / 110.000 / 140.000 | 0 |
| T06 | UPDATE sửa tay 3 cột dẫn xuất = 1 | 901 | 250.000 / 110.000 / 140.000 | 0 |
| T07 | DELETE voucher của đơn 109 | 901 | 250.000 / 120.000 / 130.000 | 0 |
| T08a | Chuyển đơn 106 sang phiên 902 (phiên cũ) | 901 | 250.000 / 70.000 / 180.000 | 0 |
| T08b | Chuyển đơn 106 sang phiên 902 (phiên mới) | 902 | 100.000 / 90.000 / 10.000 | 0 |
| T09 | Gắn đơn 107 vào phiên 902, A sẽ âm | 902 | Không đổi: 100.000 / 90.000 / 10.000 | 53001 |
| T10 | Sửa phiên đã chốt 801 | 801 | Không đổi: 200.000 / 55.000 / 145.000 | 1644 |

Kết quả đã chạy thử trên MySQL 8.0: 11/11 PASS; chạy lần hai vẫn PASS và số dòng các bảng không đổi.

## 6. Hạn chế

- Không hỗ trợ quyết toán âm (khách nợ công ty). Khi gom đơn vào phiên nên gắn các đơn có COD trước, đơn chỉ có cước sau.
- Mỗi thay đổi tính lại toàn bộ phiên bằng `SUM`, không cộng/trừ dồn. Cách này đơn giản và luôn đúng; với số đơn của một phiên trong thực tế, chi phí không đáng kể.
- Đơn hàng có lịch sử trạng thái (`LICH_SU_DON_HANG`) không xoá được do trigger RB1 chặn, nên trong thực tế `ad_don_hang_phien` ít khi được kích hoạt. Trigger vẫn được giữ để mọi đường DML đều được xử lý đầy đủ.
- Chưa kiểm thử ghi đồng thời từ nhiều phiên làm việc (giống các phần khác của nhóm).
