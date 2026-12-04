-- BTL2 / 2.4 - Kiểm thử và minh họa gọi 2 hàm (chạy sau BTL2_2_4_functions.sql và BTL2_1_2_seed_data.sql).
-- Sử dụng TRANSACTION + ROLLBACK ở các ca tạo dữ liệu tạm để giữ nguyên dữ liệu mẫu.

USE LOGISTICS_DB;
SET NAMES utf8mb4;

DROP PROCEDURE IF EXISTS sp_TestFunctions;
DELIMITER $$
CREATE PROCEDURE sp_TestFunctions()
BEGIN
    DECLARE v_errno INT DEFAULT 0;
    DECLARE v_msg VARCHAR(512) DEFAULT '';
    DECLARE v_val_dec DECIMAL(19,2) DEFAULT NULL;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    DROP TEMPORARY TABLE IF EXISTS tmp_KetQuaFunc;
    CREATE TEMPORARY TABLE tmp_KetQuaFunc (
        STT INT AUTO_INCREMENT PRIMARY KEY,
        Test_Case VARCHAR(140),
        Result VARCHAR(4),
        Gia_Tri_Tra_Ve VARCHAR(50),
        Error_Code INT,
        Error_Message VARCHAR(512)
    ) ENGINE=MEMORY;

    START TRANSACTION;

    -- ========================================================================
    -- NHÓM 1: Kiểm thử fn_TinhTyLeSuDungTaiTrongChuyen
    -- ========================================================================

    -- F01: Tham số NULL -> lỗi 54101
    SET v_errno = 0, v_msg = '';
    BEGIN
        DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
            GET DIAGNOSTICS CONDITION 1 v_errno = MYSQL_ERRNO, v_msg = MESSAGE_TEXT;
        SET v_val_dec = fn_TinhTyLeSuDungTaiTrongChuyen(NULL);
    END;
    INSERT INTO tmp_KetQuaFunc (Test_Case, Result, Gia_Tri_Tra_Ve, Error_Code, Error_Message)
    VALUES ('F01: fn_TinhTyLeSuDungTaiTrongChuyen(NULL)',
            IF(v_errno = 54101, 'PASS', 'FAIL'), 'ERROR', v_errno, v_msg);

    -- F02: Chuyến xe không tồn tại (9999) -> lỗi 54102
    SET v_errno = 0, v_msg = '';
    BEGIN
        DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
            GET DIAGNOSTICS CONDITION 1 v_errno = MYSQL_ERRNO, v_msg = MESSAGE_TEXT;
        SET v_val_dec = fn_TinhTyLeSuDungTaiTrongChuyen(9999);
    END;
    INSERT INTO tmp_KetQuaFunc (Test_Case, Result, Gia_Tri_Tra_Ve, Error_Code, Error_Message)
    VALUES ('F02: fn_TinhTyLeSuDungTaiTrongChuyen(9999 - không tồn tại)',
            IF(v_errno = 54102, 'PASS', 'FAIL'), 'ERROR', v_errno, v_msg);

    -- F03: Chuyến xe 5 có kiện 205 (10 kg) trên xe 51D-10005 (800 kg) -> 1.25%
    SET v_val_dec = fn_TinhTyLeSuDungTaiTrongChuyen(5);
    INSERT INTO tmp_KetQuaFunc (Test_Case, Result, Gia_Tri_Tra_Ve, Error_Code, Error_Message)
    VALUES ('F03: fn_TinhTyLeSuDungTaiTrongChuyen(5) = 1.25%',
            IF(v_val_dec = 1.25, 'PASS', 'FAIL'), CONCAT(v_val_dec, '%'), 0, '');

    -- F04: Chuyến xe 6 chưa có đơn hàng -> 0.00%
    SET v_val_dec = fn_TinhTyLeSuDungTaiTrongChuyen(6);
    INSERT INTO tmp_KetQuaFunc (Test_Case, Result, Gia_Tri_Tra_Ve, Error_Code, Error_Message)
    VALUES ('F04: fn_TinhTyLeSuDungTaiTrongChuyen(6 - chưa có đơn) = 0.00%',
            IF(v_val_dec = 0.00, 'PASS', 'FAIL'), CONCAT(v_val_dec, '%'), 0, '');

    -- ========================================================================
    -- NHÓM 2: Kiểm thử fn_TinhTongTienCODChuaDoiSoatKH
    -- ========================================================================

    -- F05: Tham số âm (-5) -> lỗi 54201
    SET v_errno = 0, v_msg = '';
    BEGIN
        DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
            GET DIAGNOSTICS CONDITION 1 v_errno = MYSQL_ERRNO, v_msg = MESSAGE_TEXT;
        SET v_val_dec = fn_TinhTongTienCODChuaDoiSoatKH(-5);
    END;
    INSERT INTO tmp_KetQuaFunc (Test_Case, Result, Gia_Tri_Tra_Ve, Error_Code, Error_Message)
    VALUES ('F05: fn_TinhTongTienCODChuaDoiSoatKH(-5)',
            IF(v_errno = 54201, 'PASS', 'FAIL'), 'ERROR', v_errno, v_msg);

    -- F06: Khách hàng không tồn tại (1 - là tài xế) -> lỗi 54202
    SET v_errno = 0, v_msg = '';
    BEGIN
        DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
            GET DIAGNOSTICS CONDITION 1 v_errno = MYSQL_ERRNO, v_msg = MESSAGE_TEXT;
        SET v_val_dec = fn_TinhTongTienCODChuaDoiSoatKH(1);
    END;
    INSERT INTO tmp_KetQuaFunc (Test_Case, Result, Gia_Tri_Tra_Ve, Error_Code, Error_Message)
    VALUES ('F06: fn_TinhTongTienCODChuaDoiSoatKH(1 - không phải KH)',
            IF(v_errno = 54202, 'PASS', 'FAIL'), 'ERROR', v_errno, v_msg);

    -- F07: Khách hàng 6 trong seed data đã đối soát hết đơn 101 -> 0.00
    SET v_val_dec = fn_TinhTongTienCODChuaDoiSoatKH(6);
    INSERT INTO tmp_KetQuaFunc (Test_Case, Result, Gia_Tri_Tra_Ve, Error_Code, Error_Message)
    VALUES ('F07: fn_TinhTongTienCODChuaDoiSoatKH(6 - đã đối soát hết) = 0.00',
            IF(v_val_dec = 0.00, 'PASS', 'FAIL'), FORMAT(v_val_dec, 2), 0, '');

    -- F08: Tạo tạm 2 đơn HOAN_THANH chưa đối soát cho KH 6:
    --   + Đơn 191: COD thực thu 400.000, cước 60.000, voucher GIAM02 (-10.000) => ròng 350.000
    --   + Đơn 192: COD thực thu 250.000, cước 50.000, không voucher           => ròng 200.000
    --   Tổng kỳ vọng = 550.000.00
    INSERT INTO DON_HANG (Ma_Don_Hang, Trang_Thai_Hien_Tai, Thoi_Diem_Tao, Tien_Thu_Ho_COD, Tien_COD_Thuc_Thu,
        Tong_Cuoc_Phi, Ma_Tai_Xe_Giao, Ma_Khach_Hang, Ma_Dich_Vu_Thuoc, Ma_Phieu_Doi_Soat, Ma_Phien_Doi_Soat_KH)
    VALUES
        (191, 'NHAP', '2026-11-15 08:00:00', 400000, 0, 60000, 4, 6, 1, NULL, NULL),
        (192, 'NHAP', '2026-11-16 08:00:00', 250000, 0, 50000, 5, 6, 1, NULL, NULL);

    INSERT INTO DIEM_DUNG (DH_Ma_Don_Hang, So_Thu_Tu, Loai_Diem, Dia_Chi_Chi_Tiet, Toa_Do_Dia_Ly, Ten_Lien_He, SDT_Lien_He, Trang_Thai_Thuc_Hien)
    VALUES
        (191, 1, 'LAY_HANG', 'Kho A', ST_GeomFromText('POINT(106.66 10.76)', 4326, 'axis-order=long-lat'), 'A', '0901111111', 'CHO'),
        (191, 2, 'GIAO_HANG', 'Kho B', ST_GeomFromText('POINT(106.67 10.77)', 4326, 'axis-order=long-lat'), 'B', '0902222222', 'CHO'),
        (192, 1, 'LAY_HANG', 'Kho C', ST_GeomFromText('POINT(106.66 10.76)', 4326, 'axis-order=long-lat'), 'C', '0903333333', 'CHO'),
        (192, 2, 'GIAO_HANG', 'Kho D', ST_GeomFromText('POINT(106.67 10.77)', 4326, 'axis-order=long-lat'), 'D', '0904444444', 'CHO');

    INSERT INTO AP_DUNG (Ma_Voucher, Ma_Khach_Hang, Ma_Don_Hang, Gia_Tri_Giam_Thuc_Te)
    VALUES ('GIAM02', 6, 191, 10000);

    -- Đưa đơn 191 và 192 qua quy trình tới HOAN_THANH
    UPDATE DON_HANG SET Trang_Thai_Hien_Tai = 'CHO_TIEP_NHAN' WHERE Ma_Don_Hang IN (191, 192);
    UPDATE DON_HANG SET Trang_Thai_Hien_Tai = 'DA_PHAN_CONG' WHERE Ma_Don_Hang IN (191, 192);
    UPDATE DIEM_DUNG SET Trang_Thai_Thuc_Hien = 'HOAN_THANH' WHERE DH_Ma_Don_Hang IN (191, 192) AND So_Thu_Tu = 1;
    UPDATE DON_HANG SET Trang_Thai_Hien_Tai = 'DA_LAY_HANG' WHERE Ma_Don_Hang IN (191, 192);
    UPDATE DON_HANG SET Trang_Thai_Hien_Tai = 'DANG_GIAO' WHERE Ma_Don_Hang IN (191, 192);
    INSERT INTO BANG_CHUNG_GIAO_HANG (Ma_Bang_Chung, Hinh_Anh, Chu_Ky, Toa_Do_GPS, Thoi_Diem_Xac_Nhan, Ma_Don_Hang_EPOD, So_Thu_Tu_EPOD)
    VALUES
        (391, 'demo/epod_191_2.jpg', NULL, ST_GeomFromText('POINT(106.67 10.77)', 4326, 'axis-order=long-lat'), NOW(6), 191, 2),
        (392, 'demo/epod_192_2.jpg', NULL, ST_GeomFromText('POINT(106.67 10.77)', 4326, 'axis-order=long-lat'), NOW(6), 192, 2);
    UPDATE DIEM_DUNG SET Trang_Thai_Thuc_Hien = 'HOAN_THANH' WHERE DH_Ma_Don_Hang IN (191, 192) AND So_Thu_Tu = 2;
    UPDATE DON_HANG SET Trang_Thai_Hien_Tai = 'HOAN_THANH', Tien_COD_Thuc_Thu = Tien_Thu_Ho_COD WHERE Ma_Don_Hang IN (191, 192);

    SET v_val_dec = fn_TinhTongTienCODChuaDoiSoatKH(6);
    INSERT INTO tmp_KetQuaFunc (Test_Case, Result, Gia_Tri_Tra_Ve, Error_Code, Error_Message)
    VALUES ('F08: fn_TinhTongTienCODChuaDoiSoatKH(6 - có 2 đơn chờ) = 550,000.00',
            IF(v_val_dec = 550000.00, 'PASS', 'FAIL'), FORMAT(v_val_dec, 2), 0, '');

    ROLLBACK;

    SELECT Test_Case, Result, Gia_Tri_Tra_Ve, Error_Code, Error_Message
    FROM tmp_KetQuaFunc ORDER BY STT;
    DROP TEMPORARY TABLE tmp_KetQuaFunc;
END$$
DELIMITER ;

CALL sp_TestFunctions();
DROP PROCEDURE sp_TestFunctions;

-- Câu lệnh SELECT minh họa gọi trực tiếp 2 hàm trên dữ liệu thực tế
SELECT
    cx.Ma_Chuyen,
    cx.Trang_Thai_Chuyen,
    cx.Bien_So_Xe_Su_Dung,
    fn_TinhTyLeSuDungTaiTrongChuyen(cx.Ma_Chuyen) AS Ty_Le_Su_Dung_Tai_Trong_Pct
FROM CHUYEN_XE AS cx
ORDER BY cx.Ma_Chuyen;

SELECT
    kh.Ma_Nguoi_Dung AS Ma_Khach_Hang,
    nd.Ho_Ten AS Ten_Khach_Hang,
    kh.Diem_Tich_Luy,
    fn_TinhTongTienCODChuaDoiSoatKH(kh.Ma_Nguoi_Dung) AS Tien_COD_Cho_Doi_Soat
FROM KHACH_HANG AS kh
JOIN NGUOI_DUNG AS nd ON nd.Ma_Nguoi_Dung = kh.Ma_Nguoi_Dung
ORDER BY kh.Ma_Nguoi_Dung;