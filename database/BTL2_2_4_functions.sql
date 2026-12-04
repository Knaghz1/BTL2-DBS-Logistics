-- BTL2 / 2.4 - Hai hàm tính toán sử dụng con trỏ (CURSOR), IF/LOOP và kiểm tra tham số đầu vào.
-- Chạy sau BTL2_1_1_MySQL.sql và BTL2_1_2_seed_data.sql.
-- Mã lỗi nghiệp vụ riêng: 54101-54102 (Hàm 1), 54201-54202 (Hàm 2).

USE LOGISTICS_DB;
SET NAMES utf8mb4;

DROP FUNCTION IF EXISTS fn_TinhTyLeSuDungTaiTrongChuyen;
DROP FUNCTION IF EXISTS fn_TinhTongTienCODChuaDoiSoatKH;

DELIMITER $$

-- 2.4.1 Hàm 1: Tính tỷ lệ (%) tải trọng đang sử dụng của một chuyến xe.
-- Duyệt từng kiện hàng thuộc các đơn trên chuyến (loại trừ đơn đã hủy) bằng CURSOR + LOOP + IF.
CREATE FUNCTION fn_TinhTyLeSuDungTaiTrongChuyen(
    p_Ma_Chuyen INT
)
RETURNS DECIMAL(6,2)
NOT DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_Tai_Trong_Xe DECIMAL(12,3) DEFAULT NULL;
    DECLARE v_Tong_Khoi_Luong DECIMAL(19,3) DEFAULT 0.000;
    DECLARE v_Khoi_Luong_Kien DECIMAL(12,3) DEFAULT 0.000;
    DECLARE v_Trang_Thai_Don VARCHAR(25) DEFAULT NULL;
    DECLARE v_done BOOLEAN DEFAULT FALSE;

    -- Con trỏ lấy danh sách kiện hàng và trạng thái đơn hàng thuộc chuyến xe
    DECLARE cur_KienHang CURSOR FOR
        SELECT kh.Khoi_Luong, dh.Trang_Thai_Hien_Tai
        FROM VAN_CHUYEN_TREN AS vct
        JOIN DON_HANG AS dh
            ON dh.Ma_Don_Hang = vct.Ma_Don_Hang
        JOIN KIEN_HANG AS kh
            ON kh.Ma_Don_Kien_Hang = dh.Ma_Don_Hang
        WHERE vct.Ma_Chuyen = p_Ma_Chuyen;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = TRUE;

    -- 1. Kiểm tra tham số đầu vào
    IF p_Ma_Chuyen IS NULL OR p_Ma_Chuyen <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 54101,
            MESSAGE_TEXT = 'Mã chuyến xe đầu vào không hợp lệ (phải là số nguyên dương).';
    END IF;

    SELECT pt.Tai_Trong
    INTO v_Tai_Trong_Xe
    FROM CHUYEN_XE AS cx
    JOIN PHUONG_TIEN AS pt
        ON pt.Bien_So_Xe = cx.Bien_So_Xe_Su_Dung
    WHERE cx.Ma_Chuyen = p_Ma_Chuyen;

    IF v_Tai_Trong_Xe IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 54102,
            MESSAGE_TEXT = 'Không tìm thấy chuyến xe hoặc phương tiện tương ứng.';
    END IF;

    -- 2. Mở con trỏ và duyệt tính toán tổng khối lượng các kiện hàng hợp lệ
    OPEN cur_KienHang;
    read_loop: LOOP
        FETCH cur_KienHang INTO v_Khoi_Luong_Kien, v_Trang_Thai_Don;
        IF v_done THEN
            LEAVE read_loop;
        END IF;

        IF v_Trang_Thai_Don <> 'DA_HUY' THEN
            SET v_Tong_Khoi_Luong = v_Tong_Khoi_Luong + v_Khoi_Luong_Kien;
        END IF;
    END LOOP;
    CLOSE cur_KienHang;

    RETURN ROUND((v_Tong_Khoi_Luong / v_Tai_Trong_Xe) * 100, 2);
END$$

-- 2.4.2 Hàm 2: Tính tổng tiền COD thực nhận dự kiến đang chờ đối soát của một khách hàng.
-- Duyệt các đơn hàng đã HOAN_THANH nhưng chưa vào phiên đối soát (Ma_Phien_Doi_Soat_KH IS NULL),
-- trừ cước phí thực tế (sau khi áp dụng voucher) bằng CURSOR + LOOP + IF.
CREATE FUNCTION fn_TinhTongTienCODChuaDoiSoatKH(
    p_Ma_Khach_Hang INT
)
RETURNS DECIMAL(19,2)
NOT DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_Ton_Tai_KH INT DEFAULT NULL;
    DECLARE v_Tong_Thuc_Nhan DECIMAL(19,2) DEFAULT 0.00;
    DECLARE v_COD_Thuc_Thu DECIMAL(19,2) DEFAULT 0.00;
    DECLARE v_Tong_Cuoc_Phi DECIMAL(19,2) DEFAULT 0.00;
    DECLARE v_Tong_Giam_Voucher DECIMAL(19,2) DEFAULT 0.00;
    DECLARE v_Cuoc_Thuc_Te DECIMAL(19,2) DEFAULT 0.00;
    DECLARE v_Chenh_Lech_Don DECIMAL(19,2) DEFAULT 0.00;
    DECLARE v_done BOOLEAN DEFAULT FALSE;

    -- Con trỏ lấy các đơn hàng đã hoàn thành nhưng chưa quyết toán của khách hàng
    DECLARE cur_DonChuaDoiSoat CURSOR FOR
        SELECT
            dh.Tien_COD_Thuc_Thu,
            dh.Tong_Cuoc_Phi,
            COALESCE(SUM(ad.Gia_Tri_Giam_Thuc_Te), 0.00) AS Tong_Giam
        FROM DON_HANG AS dh
        LEFT JOIN AP_DUNG AS ad
            ON ad.Ma_Don_Hang = dh.Ma_Don_Hang
        WHERE dh.Ma_Khach_Hang = p_Ma_Khach_Hang
          AND dh.Trang_Thai_Hien_Tai = 'HOAN_THANH'
          AND dh.Ma_Phien_Doi_Soat_KH IS NULL
        GROUP BY dh.Ma_Don_Hang, dh.Tien_COD_Thuc_Thu, dh.Tong_Cuoc_Phi;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = TRUE;

    -- 1. Kiểm tra tham số đầu vào
    IF p_Ma_Khach_Hang IS NULL OR p_Ma_Khach_Hang <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 54201,
            MESSAGE_TEXT = 'Mã khách hàng đầu vào không hợp lệ (phải là số nguyên dương).';
    END IF;

    SELECT Ma_Nguoi_Dung
    INTO v_Ton_Tai_KH
    FROM KHACH_HANG
    WHERE Ma_Nguoi_Dung = p_Ma_Khach_Hang;

    IF v_Ton_Tai_KH IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 54202,
            MESSAGE_TEXT = 'Khách hàng không tồn tại trong hệ thống.';
    END IF;

    -- 2. Mở con trỏ duyệt từng đơn hàng chưa đối soát để cộng dồn số tiền COD ròng
    OPEN cur_DonChuaDoiSoat;
    read_loop: LOOP
        FETCH cur_DonChuaDoiSoat INTO v_COD_Thuc_Thu, v_Tong_Cuoc_Phi, v_Tong_Giam_Voucher;
        IF v_done THEN
            LEAVE read_loop;
        END IF;

        IF v_Tong_Cuoc_Phi > v_Tong_Giam_Voucher THEN
            SET v_Cuoc_Thuc_Te = v_Tong_Cuoc_Phi - v_Tong_Giam_Voucher;
        ELSE
            SET v_Cuoc_Thuc_Te = 0.00;
        END IF;

        IF v_COD_Thuc_Thu > 0 THEN
            SET v_Chenh_Lech_Don = v_COD_Thuc_Thu - v_Cuoc_Thuc_Te;
            SET v_Tong_Thuc_Nhan = v_Tong_Thuc_Nhan + v_Chenh_Lech_Don;
        END IF;
    END LOOP;
    CLOSE cur_DonChuaDoiSoat;

    RETURN v_Tong_Thuc_Nhan;
END$$

DELIMITER ;