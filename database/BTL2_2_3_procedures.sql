-- BTL2 / 2.3 - Hai thủ tục truy vấn hiển thị dữ liệu (MySQL 8.0.16+ / 8.4 LTS)
-- Chạy sau BTL2_1_1_MySQL.sql và BTL2_1_2_seed_data.sql.
-- Yêu cầu đề bài:
--   + Chỉ chứa câu truy vấn hiển thị dữ liệu (SELECT), tham số đầu vào đặt trong WHERE / HAVING.
--   + Thủ tục 1: truy vấn >= 2 bảng, có WHERE, ORDER BY, liên quan đến bảng câu 2.1 (CHUYEN_XE).
--   + Thủ tục 2: truy vấn >= 2 bảng, có aggregate function, GROUP BY, HAVING, WHERE, ORDER BY.

USE LOGISTICS_DB;
SET NAMES utf8mb4;

DROP PROCEDURE IF EXISTS sp_TraCuuChuyenXe;
DROP PROCEDURE IF EXISTS sp_ThongKeTaiTrongChuyenXe;

DELIMITER $$

-- 2.3.1 Thủ tục 1: Tra cứu danh sách chuyến xe trung chuyển liên tỉnh (liên kết 5 bảng).
-- Phục vụ giao diện danh sách, tìm kiếm và lọc chuyến xe ở Phần 3.2.
CREATE PROCEDURE sp_TraCuuChuyenXe(
    IN p_Trang_Thai_Chuyen VARCHAR(20),
    IN p_Ma_Buu_Cuc_Xuat_Phat INT,
    IN p_Ma_Buu_Cuc_Den_Dich INT,
    IN p_Tu_Khoa VARCHAR(100)
)
BEGIN
    SELECT
        cx.Ma_Chuyen,
        cx.Trang_Thai_Chuyen,
        cx.Thoi_Gian_Du_Kien,
        cx.Thoi_Gian_Thuc_Te,
        cx.Ma_Buu_Cuc_Xuat_Phat,
        bc_di.Ten_Buu_Cuc AS Ten_Buu_Cuc_Xuat_Phat,
        cx.Ma_Buu_Cuc_Den_Dich,
        bc_den.Ten_Buu_Cuc AS Ten_Buu_Cuc_Den_Dich,
        cx.Bien_So_Xe_Su_Dung,
        pt.Loai_Phuong_Tien,
        pt.Tai_Trong AS Tai_Trong_Toi_Da_Kg,
        ROUND(pt.Chieu_Dai * pt.Chieu_Rong * pt.Chieu_Cao, 3) AS The_Tich_Toi_Da_M3,
        cx.Ma_Tai_Xe_Phan_Cong,
        nd.Ho_Ten AS Ten_Tai_Xe,
        nd.So_Dien_Thoai AS SDT_Tai_Xe,
        tx.Trang_Thai_HD AS Trang_Thai_Tai_Xe
    FROM CHUYEN_XE AS cx
    JOIN BUU_CUC AS bc_di
        ON bc_di.Ma_Buu_Cuc = cx.Ma_Buu_Cuc_Xuat_Phat
    JOIN BUU_CUC AS bc_den
        ON bc_den.Ma_Buu_Cuc = cx.Ma_Buu_Cuc_Den_Dich
    JOIN PHUONG_TIEN AS pt
        ON pt.Bien_So_Xe = cx.Bien_So_Xe_Su_Dung
    JOIN TAI_XE AS tx
        ON tx.Ma_Nguoi_Dung = cx.Ma_Tai_Xe_Phan_Cong
    JOIN NGUOI_DUNG AS nd
        ON nd.Ma_Nguoi_Dung = tx.Ma_Nguoi_Dung
    WHERE (p_Trang_Thai_Chuyen IS NULL OR TRIM(p_Trang_Thai_Chuyen) = ''
           OR cx.Trang_Thai_Chuyen = UPPER(TRIM(p_Trang_Thai_Chuyen)))
      AND (p_Ma_Buu_Cuc_Xuat_Phat IS NULL
           OR cx.Ma_Buu_Cuc_Xuat_Phat = p_Ma_Buu_Cuc_Xuat_Phat)
      AND (p_Ma_Buu_Cuc_Den_Dich IS NULL
           OR cx.Ma_Buu_Cuc_Den_Dich = p_Ma_Buu_Cuc_Den_Dich)
      AND (p_Tu_Khoa IS NULL OR TRIM(p_Tu_Khoa) = ''
           OR cx.Bien_So_Xe_Su_Dung LIKE CONCAT('%', TRIM(p_Tu_Khoa), '%')
           OR nd.Ho_Ten LIKE CONCAT('%', TRIM(p_Tu_Khoa), '%')
           OR bc_di.Ten_Buu_Cuc LIKE CONCAT('%', TRIM(p_Tu_Khoa), '%')
           OR bc_den.Ten_Buu_Cuc LIKE CONCAT('%', TRIM(p_Tu_Khoa), '%'))
    ORDER BY cx.Thoi_Gian_Du_Kien DESC, cx.Ma_Chuyen DESC;
END$$

-- 2.3.2 Thủ tục 2: Thống kê số đơn, số kiện và tỷ lệ sử dụng tải trọng trên các chuyến xe
-- (liên kết 6 bảng, có Aggregate Function, GROUP BY, HAVING, WHERE, ORDER BY).
-- Phục vụ giao diện báo cáo/thống kê vận hành ở Phần 3.3.
CREATE PROCEDURE sp_ThongKeTaiTrongChuyenXe(
    IN p_Trang_Thai_Chuyen VARCHAR(20),
    IN p_Tu_Ngay DATETIME(6),
    IN p_Den_Ngay DATETIME(6),
    IN p_So_Don_Toi_Thieu INT,
    IN p_Ty_Le_Tai_Toi_Thieu DECIMAL(6,2)
)
BEGIN
    SELECT
        cx.Ma_Chuyen,
        cx.Trang_Thai_Chuyen,
        cx.Thoi_Gian_Du_Kien,
        bc_di.Ten_Buu_Cuc AS Buu_Cuc_Xuat_Phat,
        bc_den.Ten_Buu_Cuc AS Buu_Cuc_Den_Dich,
        pt.Bien_So_Xe,
        nd.Ho_Ten AS Ten_Tai_Xe,
        pt.Tai_Trong AS Tai_Trong_Xe_Kg,
        COUNT(DISTINCT vct.Ma_Don_Hang) AS So_Don_Hang,
        COUNT(kh.Ma_Kien_Hang) AS So_Kien_Hang,
        COALESCE(SUM(kh.Khoi_Luong), 0.000) AS Tong_Khoi_Luong_Kg,
        COALESCE(SUM(kh.Kich_Thuoc_Quy_Doi), 0.000000) AS Tong_The_Tich_M3,
        ROUND(COALESCE(SUM(kh.Khoi_Luong), 0) / pt.Tai_Trong * 100, 2) AS Ty_Le_Su_Dung_Tai_Trong_Pct
    FROM CHUYEN_XE AS cx
    JOIN BUU_CUC AS bc_di
        ON bc_di.Ma_Buu_Cuc = cx.Ma_Buu_Cuc_Xuat_Phat
    JOIN BUU_CUC AS bc_den
        ON bc_den.Ma_Buu_Cuc = cx.Ma_Buu_Cuc_Den_Dich
    JOIN PHUONG_TIEN AS pt
        ON pt.Bien_So_Xe = cx.Bien_So_Xe_Su_Dung
    JOIN NGUOI_DUNG AS nd
        ON nd.Ma_Nguoi_Dung = cx.Ma_Tai_Xe_Phan_Cong
    LEFT JOIN VAN_CHUYEN_TREN AS vct
        ON vct.Ma_Chuyen = cx.Ma_Chuyen
    LEFT JOIN KIEN_HANG AS kh
        ON kh.Ma_Don_Kien_Hang = vct.Ma_Don_Hang
    WHERE (p_Trang_Thai_Chuyen IS NULL OR TRIM(p_Trang_Thai_Chuyen) = ''
           OR cx.Trang_Thai_Chuyen = UPPER(TRIM(p_Trang_Thai_Chuyen)))
      AND (p_Tu_Ngay IS NULL OR cx.Thoi_Gian_Du_Kien >= p_Tu_Ngay)
      AND (p_Den_Ngay IS NULL OR cx.Thoi_Gian_Du_Kien <= p_Den_Ngay)
    GROUP BY
        cx.Ma_Chuyen,
        cx.Trang_Thai_Chuyen,
        cx.Thoi_Gian_Du_Kien,
        bc_di.Ten_Buu_Cuc,
        bc_den.Ten_Buu_Cuc,
        pt.Bien_So_Xe,
        nd.Ho_Ten,
        pt.Tai_Trong
    HAVING COUNT(DISTINCT vct.Ma_Don_Hang) >= COALESCE(p_So_Don_Toi_Thieu, 0)
       AND ROUND(COALESCE(SUM(kh.Khoi_Luong), 0) / pt.Tai_Trong * 100, 2) >= COALESCE(p_Ty_Le_Tai_Toi_Thieu, 0)
    ORDER BY Ty_Le_Su_Dung_Tai_Trong_Pct DESC, So_Don_Hang DESC, cx.Ma_Chuyen ASC;
END$$

DELIMITER ;