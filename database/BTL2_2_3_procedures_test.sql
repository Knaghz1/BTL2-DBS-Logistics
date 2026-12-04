-- BTL2 / 2.3 - Minh họa gọi 2 thủ tục truy vấn trên dữ liệu mẫu (BTL2_1_2_seed_data.sql).
USE LOGISTICS_DB;
SET NAMES utf8mb4;

-- ============================================================================
-- 1. Minh họa sp_TraCuuChuyenXe (Truy vấn >= 2 bảng, WHERE, ORDER BY)
-- ============================================================================

-- 1a. Lấy toàn bộ danh sách chuyến xe (không lọc)
CALL sp_TraCuuChuyenXe(NULL, NULL, NULL, NULL);

-- 1b. Lọc các chuyến xe đang chờ xuất phát (CHO_XUAT_PHAT) từ bưu cục 1 (Kho trung chuyển TP.HCM)
CALL sp_TraCuuChuyenXe('CHO_XUAT_PHAT', 1, NULL, NULL);

-- 1c. Tìm kiếm theo từ khóa tên tài xế hoặc biển số xe
CALL sp_TraCuuChuyenXe(NULL, NULL, NULL, '51C');

-- ============================================================================
-- 2. Minh họa sp_ThongKeTaiTrongChuyenXe (Aggregate, GROUP BY, HAVING, WHERE, ORDER BY)
-- ============================================================================

-- 2a. Thống kê tất cả các chuyến xe có ít nhất 1 đơn hàng được gán
CALL sp_ThongKeTaiTrongChuyenXe(NULL, NULL, NULL, 1, 0);

-- 2b. Thống kê các chuyến xe đã đến đích (DA_DEN) trong tháng 11/2026
--     có ít nhất 1 đơn hàng và tỷ lệ tải trọng >= 0.40%
CALL sp_ThongKeTaiTrongChuyenXe(
    'DA_DEN',
    '2026-11-01 00:00:00',
    '2026-11-30 23:59:59',
    1,
    0.40
);