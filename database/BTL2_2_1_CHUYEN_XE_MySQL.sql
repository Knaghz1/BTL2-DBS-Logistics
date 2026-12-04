-- BTL2 - Section 2.1 | MySQL 8.0.16+ / 8.4 LTS
-- Run after BTL2_1_1_MySQL.sql in MySQL Workbench or mysql client.
-- Exactly three procedures; no table, column, index, trigger or sample-data changes.
-- Call outside an existing transaction. NULL update inputs retain current values.
USE LOGISTICS_DB;
SET NAMES utf8mb4;

DROP PROCEDURE IF EXISTS sp_ThemChuyenXe;
DROP PROCEDURE IF EXISTS sp_CapNhatChuyenXe;
DROP PROCEDURE IF EXISTS sp_XoaChuyenXe;

DELIMITER $$

-- 2.1.1 INSERT: create a planned transfer trip
CREATE PROCEDURE sp_ThemChuyenXe(
    IN p_Ma_Chuyen INT,
    IN p_Thoi_Gian_Du_Kien DATETIME(6),
    IN p_Ma_Buu_Cuc_Xuat_Phat INT,
    IN p_Ma_Buu_Cuc_Den_Dich INT,
    IN p_Bien_So_Xe_Su_Dung VARCHAR(8000),
    IN p_Ma_Tai_Xe_Phan_Cong INT
)
BEGIN
    DECLARE v_ExistingTrip INT DEFAULT NULL;
    DECLARE v_BuuCucDau VARCHAR(20) DEFAULT NULL;
    DECLARE v_BuuCucDich VARCHAR(20) DEFAULT NULL;
    DECLARE v_TaiXeStatus VARCHAR(20) DEFAULT NULL;
    DECLARE v_TaiXeCuaXe INT DEFAULT NULL;
    DECLARE v_TaiTrong DECIMAL(12,3);
    DECLARE v_SucChua DECIMAL(32,9);
    DECLARE v_tx_started BOOLEAN DEFAULT FALSE;
    DECLARE v_not_found BOOLEAN DEFAULT FALSE;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_not_found = TRUE;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        IF v_tx_started THEN
            ROLLBACK;
        END IF;
        RESIGNAL;
    END;

    -- SET TRANSACTION rejects calls inside an active transaction (error 1568)
    -- before START TRANSACTION could implicitly commit the caller's work
    SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
    START TRANSACTION;
    SET v_tx_started = TRUE;

    SET p_Bien_So_Xe_Su_Dung = TRIM(p_Bien_So_Xe_Su_Dung);
    IF p_Ma_Chuyen IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52001,
            MESSAGE_TEXT = 'Mã chuyến xe không được để trống.';
    END IF;
    SELECT Ma_Chuyen INTO v_ExistingTrip
    FROM CHUYEN_XE WHERE Ma_Chuyen = p_Ma_Chuyen FOR UPDATE;
    IF v_ExistingTrip IS NOT NULL THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52002,
            MESSAGE_TEXT = 'Mã chuyến xe đã tồn tại.';
    END IF;
    IF p_Thoi_Gian_Du_Kien IS NULL OR p_Thoi_Gian_Du_Kien < SYSDATE(6) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52003,
            MESSAGE_TEXT = 'Thời gian xuất phát dự kiến phải có giá trị và không nằm trong quá khứ.';
    END IF;
    IF p_Ma_Buu_Cuc_Xuat_Phat IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52004,
            MESSAGE_TEXT = 'Bưu cục xuất phát không được để trống.';
    END IF;
    IF p_Ma_Buu_Cuc_Den_Dich IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52005,
            MESSAGE_TEXT = 'Bưu cục đích không được để trống.';
    END IF;
    IF p_Ma_Buu_Cuc_Xuat_Phat = p_Ma_Buu_Cuc_Den_Dich THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52006,
            MESSAGE_TEXT = 'Bưu cục xuất phát và bưu cục đích phải khác nhau.';
    END IF;
    SELECT Trang_Thai_Hoat_Dong INTO v_BuuCucDau
    FROM BUU_CUC WHERE Ma_Buu_Cuc = p_Ma_Buu_Cuc_Xuat_Phat FOR UPDATE;
    IF v_BuuCucDau IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52007,
            MESSAGE_TEXT = 'Bưu cục xuất phát không tồn tại.';
    END IF;
    IF v_BuuCucDau <> 'HOAT_DONG' THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52009,
            MESSAGE_TEXT = 'Bưu cục xuất phát đã ngừng hoạt động.';
    END IF;
    SELECT Trang_Thai_Hoat_Dong INTO v_BuuCucDich
    FROM BUU_CUC WHERE Ma_Buu_Cuc = p_Ma_Buu_Cuc_Den_Dich FOR UPDATE;
    IF v_BuuCucDich IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52008,
            MESSAGE_TEXT = 'Bưu cục đích không tồn tại.';
    END IF;
    IF v_BuuCucDich <> 'HOAT_DONG' THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52010,
            MESSAGE_TEXT = 'Bưu cục đích đã ngừng hoạt động.';
    END IF;
    SELECT Trang_Thai_HD INTO v_TaiXeStatus
    FROM TAI_XE WHERE Ma_Nguoi_Dung = p_Ma_Tai_Xe_Phan_Cong FOR UPDATE;
    IF v_TaiXeStatus IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52011,
            MESSAGE_TEXT = 'Tài xế được phân công không tồn tại hoặc chưa được chọn.';
    END IF;
    IF v_TaiXeStatus <> 'HOAT_DONG' THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52012,
            MESSAGE_TEXT = 'Tài xế chưa được phép hoạt động.';
    END IF;
    IF p_Bien_So_Xe_Su_Dung IS NULL OR CHAR_LENGTH(p_Bien_So_Xe_Su_Dung) NOT BETWEEN 1 AND 20 THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52013,
            MESSAGE_TEXT = 'Biển số xe phải có từ 1 đến 20 ký tự.';
    END IF;
    SELECT Ma_Tai_Xe_Dieu_Khien, Tai_Trong, Chieu_Dai * Chieu_Rong * Chieu_Cao
    INTO v_TaiXeCuaXe, v_TaiTrong, v_SucChua
    FROM PHUONG_TIEN WHERE Bien_So_Xe = p_Bien_So_Xe_Su_Dung FOR UPDATE;
    IF v_TaiXeCuaXe IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52014,
            MESSAGE_TEXT = 'Phương tiện không tồn tại.';
    END IF;
    IF v_TaiXeCuaXe <> p_Ma_Tai_Xe_Phan_Cong THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52015,
            MESSAGE_TEXT = 'Phương tiện không thuộc tài xế được phân công.';
    END IF;

    INSERT INTO CHUYEN_XE (
        Ma_Chuyen, Trang_Thai_Chuyen, Thoi_Gian_Thuc_Te,
        Thoi_Gian_Du_Kien, Ma_Buu_Cuc_Xuat_Phat, Ma_Buu_Cuc_Den_Dich,
        Bien_So_Xe_Su_Dung, Ma_Tai_Xe_Phan_Cong
    ) VALUES (
        p_Ma_Chuyen, 'CHO_XUAT_PHAT', NULL,
        p_Thoi_Gian_Du_Kien, p_Ma_Buu_Cuc_Xuat_Phat, p_Ma_Buu_Cuc_Den_Dich,
        p_Bien_So_Xe_Su_Dung, p_Ma_Tai_Xe_Phan_Cong
    );
    COMMIT;
    SET v_tx_started = FALSE;
    SELECT p_Ma_Chuyen AS Ma_Chuyen, 'CHO_XUAT_PHAT' AS Trang_Thai_Chuyen,
           'Tạo chuyến xe thành công.' AS Thong_Bao;
END$$

-- 2.1.2 UPDATE: edit a plan or advance its status.
-- All seven arguments must be supplied; NULL means keep the current value.
CREATE PROCEDURE sp_CapNhatChuyenXe(
    IN p_Ma_Chuyen INT,
    IN p_Thoi_Gian_Du_Kien DATETIME(6),
    IN p_Ma_Buu_Cuc_Xuat_Phat INT,
    IN p_Ma_Buu_Cuc_Den_Dich INT,
    IN p_Bien_So_Xe_Su_Dung VARCHAR(8000),
    IN p_Ma_Tai_Xe_Phan_Cong INT,
    IN p_Trang_Thai_Chuyen VARCHAR(8000)
)
BEGIN
    DECLARE v_TrangThaiCu VARCHAR(20) DEFAULT NULL;
    DECLARE v_GioDuKienCu DATETIME(6);
    DECLARE v_GioThucTe DATETIME(6);
    DECLARE v_BuuCucDauCu INT;
    DECLARE v_BuuCucDichCu INT;
    DECLARE v_BienSoCu VARCHAR(20);
    DECLARE v_TaiXeCu INT;
    DECLARE v_DoiKeHoach BOOLEAN DEFAULT FALSE;
    DECLARE v_DonHang INT DEFAULT NULL;
    DECLARE v_ConflictDriver INT DEFAULT NULL;
    DECLARE v_ConflictVehicle INT DEFAULT NULL;
    DECLARE v_ConflictOrder INT DEFAULT NULL;
    DECLARE v_TongKhoiLuong DECIMAL(38,3);
    DECLARE v_TongTheTich DECIMAL(38,6);
    DECLARE v_BuuCucDau VARCHAR(20) DEFAULT NULL;
    DECLARE v_BuuCucDich VARCHAR(20) DEFAULT NULL;
    DECLARE v_TaiXeStatus VARCHAR(20) DEFAULT NULL;
    DECLARE v_TaiXeCuaXe INT DEFAULT NULL;
    DECLARE v_TaiTrong DECIMAL(12,3);
    DECLARE v_SucChua DECIMAL(32,9);
    DECLARE v_tx_started BOOLEAN DEFAULT FALSE;
    DECLARE v_not_found BOOLEAN DEFAULT FALSE;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_not_found = TRUE;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        IF v_tx_started THEN
            ROLLBACK;
        END IF;
        RESIGNAL;
    END;

    -- SET TRANSACTION rejects calls inside an active transaction (error 1568)
    -- before START TRANSACTION could implicitly commit the caller's work
    SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
    START TRANSACTION;
    SET v_tx_started = TRUE;

    IF p_Ma_Chuyen IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52001,
            MESSAGE_TEXT = 'Mã chuyến xe không được để trống.';
    END IF;
    SELECT Trang_Thai_Chuyen, Thoi_Gian_Du_Kien, Thoi_Gian_Thuc_Te,
           Ma_Buu_Cuc_Xuat_Phat, Ma_Buu_Cuc_Den_Dich, Bien_So_Xe_Su_Dung,
           Ma_Tai_Xe_Phan_Cong
    INTO v_TrangThaiCu, v_GioDuKienCu, v_GioThucTe, v_BuuCucDauCu,
         v_BuuCucDichCu, v_BienSoCu, v_TaiXeCu
    FROM CHUYEN_XE WHERE Ma_Chuyen = p_Ma_Chuyen FOR UPDATE;
    IF v_TrangThaiCu IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52101,
            MESSAGE_TEXT = 'Chuyến xe cần cập nhật không tồn tại.';
    END IF;
    IF v_TrangThaiCu IN ('DA_DEN','DA_HUY') THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52102,
            MESSAGE_TEXT = 'Không thể sửa chuyến xe đã đến đích hoặc đã hủy.';
    END IF;

    SET p_Thoi_Gian_Du_Kien = COALESCE(p_Thoi_Gian_Du_Kien,v_GioDuKienCu);
    SET p_Ma_Buu_Cuc_Xuat_Phat = COALESCE(p_Ma_Buu_Cuc_Xuat_Phat,v_BuuCucDauCu);
    SET p_Ma_Buu_Cuc_Den_Dich = COALESCE(p_Ma_Buu_Cuc_Den_Dich,v_BuuCucDichCu);
    SET p_Bien_So_Xe_Su_Dung = COALESCE(TRIM(p_Bien_So_Xe_Su_Dung),v_BienSoCu);
    SET p_Ma_Tai_Xe_Phan_Cong = COALESCE(p_Ma_Tai_Xe_Phan_Cong,v_TaiXeCu);
    SET p_Trang_Thai_Chuyen = COALESCE(UPPER(TRIM(p_Trang_Thai_Chuyen)),v_TrangThaiCu);

    IF p_Trang_Thai_Chuyen NOT IN ('CHO_XUAT_PHAT','DANG_CHAY','DA_DEN','DA_HUY') THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52103,
            MESSAGE_TEXT = 'Trạng thái chuyến xe không hợp lệ.';
    END IF;
    IF NOT ((v_TrangThaiCu = 'CHO_XUAT_PHAT' AND p_Trang_Thai_Chuyen IN ('CHO_XUAT_PHAT','DANG_CHAY','DA_HUY'))
         OR (v_TrangThaiCu = 'DANG_CHAY' AND p_Trang_Thai_Chuyen IN ('DANG_CHAY','DA_DEN'))) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52104,
            MESSAGE_TEXT = 'Không được phép chuyển sang trạng thái này từ trạng thái hiện tại.';
    END IF;
    SET v_DoiKeHoach = (p_Thoi_Gian_Du_Kien <> v_GioDuKienCu
        OR p_Ma_Buu_Cuc_Xuat_Phat <> v_BuuCucDauCu
        OR p_Ma_Buu_Cuc_Den_Dich <> v_BuuCucDichCu
        OR p_Bien_So_Xe_Su_Dung <> v_BienSoCu
        OR p_Ma_Tai_Xe_Phan_Cong <> v_TaiXeCu);
    IF NOT v_DoiKeHoach AND p_Trang_Thai_Chuyen = v_TrangThaiCu THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52105,
            MESSAGE_TEXT = 'Không có thông tin nào thay đổi.';
    END IF;
    IF v_DoiKeHoach AND (v_TrangThaiCu = 'DANG_CHAY' OR p_Trang_Thai_Chuyen = 'DA_HUY') THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52106,
            MESSAGE_TEXT = 'Không thể thay đổi kế hoạch khi chuyến đang chạy hoặc khi hủy chuyến.';
    END IF;

    SELECT Ma_Don_Hang INTO v_DonHang
    FROM VAN_CHUYEN_TREN WHERE Ma_Chuyen = p_Ma_Chuyen LIMIT 1 FOR UPDATE;
    IF v_DonHang IS NOT NULL AND (p_Ma_Buu_Cuc_Xuat_Phat <> v_BuuCucDauCu OR p_Ma_Buu_Cuc_Den_Dich <> v_BuuCucDichCu) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52107,
            MESSAGE_TEXT = 'Không được đổi tuyến khi chuyến xe đã được gán đơn hàng.';
    END IF;
    IF v_DonHang IS NOT NULL AND p_Trang_Thai_Chuyen = 'DA_HUY' THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52108,
            MESSAGE_TEXT = 'Phải điều phối lại các đơn hàng trước khi hủy chuyến xe.';
    END IF;

    -- Revalidate a planned or departing trip, not arrival or cancellation.
    IF v_TrangThaiCu = 'CHO_XUAT_PHAT' AND p_Trang_Thai_Chuyen <> 'DA_HUY' THEN
        IF p_Thoi_Gian_Du_Kien <> v_GioDuKienCu AND p_Thoi_Gian_Du_Kien < SYSDATE(6) THEN
            SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52003,
                MESSAGE_TEXT = 'Thời gian xuất phát dự kiến mới không được nằm trong quá khứ.';
        END IF;
        IF p_Ma_Buu_Cuc_Xuat_Phat = p_Ma_Buu_Cuc_Den_Dich THEN
            SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52006,
                MESSAGE_TEXT = 'Bưu cục xuất phát và bưu cục đích phải khác nhau.';
        END IF;
        SELECT Trang_Thai_Hoat_Dong INTO v_BuuCucDau
        FROM BUU_CUC WHERE Ma_Buu_Cuc = p_Ma_Buu_Cuc_Xuat_Phat FOR UPDATE;
        IF v_BuuCucDau IS NULL THEN
            SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52007,
                MESSAGE_TEXT = 'Bưu cục xuất phát không tồn tại.';
        END IF;
        IF v_BuuCucDau <> 'HOAT_DONG' THEN
            SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52009,
                MESSAGE_TEXT = 'Bưu cục xuất phát đã ngừng hoạt động.';
        END IF;
        SELECT Trang_Thai_Hoat_Dong INTO v_BuuCucDich
        FROM BUU_CUC WHERE Ma_Buu_Cuc = p_Ma_Buu_Cuc_Den_Dich FOR UPDATE;
        IF v_BuuCucDich IS NULL THEN
            SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52008,
                MESSAGE_TEXT = 'Bưu cục đích không tồn tại.';
        END IF;
        IF v_BuuCucDich <> 'HOAT_DONG' THEN
            SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52010,
                MESSAGE_TEXT = 'Bưu cục đích đã ngừng hoạt động.';
        END IF;
        SELECT Trang_Thai_HD INTO v_TaiXeStatus
        FROM TAI_XE WHERE Ma_Nguoi_Dung = p_Ma_Tai_Xe_Phan_Cong FOR UPDATE;
        IF v_TaiXeStatus IS NULL THEN
            SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52011,
                MESSAGE_TEXT = 'Tài xế được phân công không tồn tại hoặc chưa được chọn.';
        END IF;
        IF v_TaiXeStatus <> 'HOAT_DONG' THEN
            SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52012,
                MESSAGE_TEXT = 'Tài xế chưa được phép hoạt động.';
        END IF;
        IF p_Bien_So_Xe_Su_Dung IS NULL OR CHAR_LENGTH(p_Bien_So_Xe_Su_Dung) NOT BETWEEN 1 AND 20 THEN
            SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52013,
                MESSAGE_TEXT = 'Biển số xe phải có từ 1 đến 20 ký tự.';
        END IF;
        SELECT Ma_Tai_Xe_Dieu_Khien, Tai_Trong, Chieu_Dai * Chieu_Rong * Chieu_Cao
        INTO v_TaiXeCuaXe, v_TaiTrong, v_SucChua
        FROM PHUONG_TIEN WHERE Bien_So_Xe = p_Bien_So_Xe_Su_Dung FOR UPDATE;
        IF v_TaiXeCuaXe IS NULL THEN
            SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52014,
                MESSAGE_TEXT = 'Phương tiện không tồn tại.';
        END IF;
        IF v_TaiXeCuaXe <> p_Ma_Tai_Xe_Phan_Cong THEN
            SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52015,
                MESSAGE_TEXT = 'Phương tiện không thuộc tài xế được phân công.';
        END IF;

        -- All packages of every linked order contribute to the load (kg, m3).
        SELECT COALESCE(SUM(k.Khoi_Luong),0), COALESCE(SUM(k.Kich_Thuoc_Quy_Doi),0)
        INTO v_TongKhoiLuong, v_TongTheTich
        FROM VAN_CHUYEN_TREN AS v
        JOIN KIEN_HANG AS k ON k.Ma_Don_Kien_Hang = v.Ma_Don_Hang
        WHERE v.Ma_Chuyen = p_Ma_Chuyen FOR UPDATE;
        IF v_TongKhoiLuong > v_TaiTrong THEN
            SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52109,
                MESSAGE_TEXT = 'Tổng khối lượng kiện hàng vượt tải trọng phương tiện.';
        END IF;
        IF v_TongTheTich > v_SucChua THEN
            SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52110,
                MESSAGE_TEXT = 'Tổng thể tích kiện hàng vượt thể tích thùng xe.';
        END IF;
    END IF;

    IF v_TrangThaiCu = 'CHO_XUAT_PHAT' AND p_Trang_Thai_Chuyen = 'DANG_CHAY' THEN
        SELECT Ma_Chuyen INTO v_ConflictDriver FROM CHUYEN_XE
        WHERE Ma_Chuyen <> p_Ma_Chuyen AND Trang_Thai_Chuyen = 'DANG_CHAY'
          AND Ma_Tai_Xe_Phan_Cong = p_Ma_Tai_Xe_Phan_Cong LIMIT 1 FOR UPDATE;
        IF v_ConflictDriver IS NOT NULL THEN
            SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52111,
                MESSAGE_TEXT = 'Tài xế đang thực hiện một chuyến xe khác.';
        END IF;
        SELECT Ma_Chuyen INTO v_ConflictVehicle FROM CHUYEN_XE
        WHERE Ma_Chuyen <> p_Ma_Chuyen AND Trang_Thai_Chuyen = 'DANG_CHAY'
          AND Bien_So_Xe_Su_Dung = p_Bien_So_Xe_Su_Dung LIMIT 1 FOR UPDATE;
        IF v_ConflictVehicle IS NOT NULL THEN
            SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52112,
                MESSAGE_TEXT = 'Phương tiện đang được sử dụng trên chuyến xe khác.';
        END IF;
        SELECT Ma_Don_Hang INTO v_ConflictOrder FROM DON_HANG
        WHERE Ma_Tai_Xe_Giao = p_Ma_Tai_Xe_Phan_Cong
          AND Trang_Thai_Hien_Tai IN ('DA_PHAN_CONG','DA_LAY_HANG','DANG_GIAO','DANG_CHUYEN_HOAN')
        LIMIT 1 FOR UPDATE;
        IF v_ConflictOrder IS NOT NULL THEN
            SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52113,
                MESSAGE_TEXT = 'Tài xế đang có nhiệm vụ giao hàng trực tiếp chưa hoàn thành.';
        END IF;
        SET v_GioThucTe = SYSDATE(6);
    END IF;
    IF v_TrangThaiCu = 'DANG_CHAY' AND p_Trang_Thai_Chuyen = 'DA_DEN'
       AND (v_GioThucTe IS NULL OR SYSDATE(6) <= v_GioThucTe) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52114,
            MESSAGE_TEXT = 'Không thể xác nhận đến đích trước hoặc tại thời điểm xuất phát.';
    END IF;

    UPDATE CHUYEN_XE
    SET Trang_Thai_Chuyen = p_Trang_Thai_Chuyen,
        Thoi_Gian_Thuc_Te = v_GioThucTe,
        Thoi_Gian_Du_Kien = p_Thoi_Gian_Du_Kien,
        Ma_Buu_Cuc_Xuat_Phat = p_Ma_Buu_Cuc_Xuat_Phat,
        Ma_Buu_Cuc_Den_Dich = p_Ma_Buu_Cuc_Den_Dich,
        Bien_So_Xe_Su_Dung = p_Bien_So_Xe_Su_Dung,
        Ma_Tai_Xe_Phan_Cong = p_Ma_Tai_Xe_Phan_Cong
    WHERE Ma_Chuyen = p_Ma_Chuyen;
    COMMIT;
    SET v_tx_started = FALSE;
    SELECT p_Ma_Chuyen AS Ma_Chuyen, p_Trang_Thai_Chuyen AS Trang_Thai_Chuyen,
           'Cập nhật chuyến xe thành công.' AS Thong_Bao;
END$$

-- 2.1.3 DELETE: remove an unused, unstarted plan only
CREATE PROCEDURE sp_XoaChuyenXe(IN p_Ma_Chuyen INT)
BEGIN
    DECLARE v_TrangThai VARCHAR(20) DEFAULT NULL;
    DECLARE v_GioThucTe DATETIME(6);
    DECLARE v_DonHang INT DEFAULT NULL;
    DECLARE v_tx_started BOOLEAN DEFAULT FALSE;
    DECLARE v_not_found BOOLEAN DEFAULT FALSE;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_not_found = TRUE;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        IF v_tx_started THEN
            ROLLBACK;
        END IF;
        RESIGNAL;
    END;

    -- SET TRANSACTION rejects calls inside an active transaction (error 1568)
    -- before START TRANSACTION could implicitly commit the caller's work
    SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
    START TRANSACTION;
    SET v_tx_started = TRUE;

    IF p_Ma_Chuyen IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52001,
            MESSAGE_TEXT = 'Mã chuyến xe không được để trống.';
    END IF;
    SELECT Trang_Thai_Chuyen, Thoi_Gian_Thuc_Te INTO v_TrangThai, v_GioThucTe
    FROM CHUYEN_XE WHERE Ma_Chuyen = p_Ma_Chuyen FOR UPDATE;
    IF v_TrangThai IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52201,
            MESSAGE_TEXT = 'Chuyến xe cần xóa không tồn tại.';
    END IF;
    IF v_TrangThai <> 'CHO_XUAT_PHAT' OR v_GioThucTe IS NOT NULL THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52202,
            MESSAGE_TEXT = 'Chỉ được xóa chuyến xe đang chờ xuất phát và chưa có thời điểm xuất phát thực tế.';
    END IF;
    SELECT Ma_Don_Hang INTO v_DonHang
    FROM VAN_CHUYEN_TREN WHERE Ma_Chuyen = p_Ma_Chuyen LIMIT 1 FOR UPDATE;
    IF v_DonHang IS NOT NULL THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 52203,
            MESSAGE_TEXT = 'Không thể xóa chuyến xe đã được gán đơn hàng.';
    END IF;

    DELETE FROM CHUYEN_XE WHERE Ma_Chuyen = p_Ma_Chuyen;
    COMMIT;
    SET v_tx_started = FALSE;
    SELECT p_Ma_Chuyen AS Ma_Chuyen, 'Xóa chuyến xe thành công.' AS Thong_Bao;
END$$

DELIMITER ;
