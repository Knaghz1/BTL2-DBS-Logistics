-- BTL2 / 2.2.2 - Kiểm thử trigger thuộc tính dẫn xuất của PHIEN_DOI_SOAT_KH.
-- Chạy sau BTL2_2_2_2_derived_trigger.sql và BTL2_1_2_seed_data.sql.
-- Các bước chạy nối tiếp nhau trong MỘT transaction, cuối cùng ROLLBACK toàn bộ:
-- dữ liệu mẫu không bị thay đổi, có thể chạy lại bao nhiêu lần cũng được.
-- Kết quả: một bảng gồm Test_Case, Result, 3 giá trị dẫn xuất, Error_Code, Error_Message.
--
-- Dữ liệu minh hoạ tạo tạm trong test:
--   Phiên 901, 902 của khách hàng 6 (trạng thái CHO_CHUYEN)
--   Đơn 109: COD 300.000, cước 70.000 | Đơn 110: COD 100.000, cước 40.000
--   Đơn 106, 107 (có sẵn): COD 0, cước 50.000 / 60.000 | Voucher GIAM02: giảm 10.000

USE LOGISTICS_DB;
SET NAMES utf8mb4;
DROP PROCEDURE IF EXISTS sp_TestDanXuat;
DELIMITER $$
CREATE PROCEDURE sp_TestDanXuat()
BEGIN
	DECLARE v_errno INT DEFAULT 0;
	DECLARE v_msg VARCHAR(512) DEFAULT '';
	DECLARE EXIT HANDLER FOR SQLEXCEPTION
	BEGIN
		ROLLBACK;
		RESIGNAL;
	END;

	-- Bảng kết quả dùng ENGINE=MEMORY (không theo transaction) để không bị mất khi ROLLBACK.
	DROP TEMPORARY TABLE IF EXISTS tmp_KetQua;
	CREATE TEMPORARY TABLE tmp_KetQua (
		STT INT AUTO_INCREMENT PRIMARY KEY,
		Test_Case VARCHAR(120),
		Result VARCHAR(4),
		Ma_Phien INT,
		Tong_Tien_Cod DECIMAL(19,2),
		Tong_Phi DECIMAL(19,2),
		Thuc_Nhan DECIMAL(19,2),
		Error_Code INT,
		Error_Message VARCHAR(512)
	) ENGINE=MEMORY;

	START TRANSACTION;

	-- T01: INSERT phiên, cố ý nhập tay 999 -> trigger bỏ qua, phiên chưa có đơn nên = 0.
	INSERT INTO PHIEN_DOI_SOAT_KH (Ma_Phien, Tong_Cuoc_Phi_Va_Phu_Phi, Trang_Thai_Chuyen_Khoan,
		Tai_Khoan_Ngan_Hang_Nhan, So_Tien_Thuc_Nhan, Tong_Tien_Cod, Ma_Khach_Hang_Nhan)
	VALUES (901, 999, 'CHO_CHUYEN', 'DEMO-BANK-901', 999, 999, 6);
	INSERT INTO tmp_KetQua (Test_Case, Result, Ma_Phien, Tong_Tien_Cod, Tong_Phi, Thuc_Nhan, Error_Code)
	SELECT 'T01: INSERT phiên, bỏ qua giá trị nhập tay',
		IF((Tong_Tien_Cod, Tong_Cuoc_Phi_Va_Phu_Phi, So_Tien_Thuc_Nhan) = (0, 0, 0), 'PASS', 'FAIL'),
		Ma_Phien, Tong_Tien_Cod, Tong_Cuoc_Phi_Va_Phu_Phi, So_Tien_Thuc_Nhan, 0
	FROM PHIEN_DOI_SOAT_KH WHERE Ma_Phien = 901;

	-- T02: INSERT DON_HANG đã gắn phiên -> B1 = 300.000, B2 = 70.000, A = 230.000.
	INSERT INTO DON_HANG (Ma_Don_Hang, Trang_Thai_Hien_Tai, Thoi_Diem_Tao, Tien_Thu_Ho_COD, Tien_COD_Thuc_Thu,
		Tong_Cuoc_Phi, Ma_Tai_Xe_Giao, Ma_Khach_Hang, Ma_Dich_Vu_Thuoc, Ma_Phieu_Doi_Soat, Ma_Phien_Doi_Soat_KH)
	VALUES (109, 'NHAP', '2026-11-20 08:00:00', 300000, 300000, 70000, NULL, 6, 1, NULL, 901);
	INSERT INTO tmp_KetQua (Test_Case, Result, Ma_Phien, Tong_Tien_Cod, Tong_Phi, Thuc_Nhan, Error_Code)
	SELECT 'T02: INSERT đơn 109 vào phiên 901',
		IF((Tong_Tien_Cod, Tong_Cuoc_Phi_Va_Phu_Phi, So_Tien_Thuc_Nhan) = (300000, 70000, 230000), 'PASS', 'FAIL'),
		Ma_Phien, Tong_Tien_Cod, Tong_Cuoc_Phi_Va_Phu_Phi, So_Tien_Thuc_Nhan, 0
	FROM PHIEN_DOI_SOAT_KH WHERE Ma_Phien = 901;

	-- T03: INSERT AP_DUNG (voucher giảm 10.000) -> B2 giảm, A tăng.
	INSERT INTO AP_DUNG (Ma_Voucher, Ma_Khach_Hang, Ma_Don_Hang, Gia_Tri_Giam_Thuc_Te)
	VALUES ('GIAM02', 6, 109, 10000);
	INSERT INTO tmp_KetQua (Test_Case, Result, Ma_Phien, Tong_Tien_Cod, Tong_Phi, Thuc_Nhan, Error_Code)
	SELECT 'T03: INSERT voucher GIAM02 cho đơn 109',
		IF((Tong_Tien_Cod, Tong_Cuoc_Phi_Va_Phu_Phi, So_Tien_Thuc_Nhan) = (300000, 60000, 240000), 'PASS', 'FAIL'),
		Ma_Phien, Tong_Tien_Cod, Tong_Cuoc_Phi_Va_Phu_Phi, So_Tien_Thuc_Nhan, 0
	FROM PHIEN_DOI_SOAT_KH WHERE Ma_Phien = 901;

	-- T04: UPDATE COD thực thu của đơn -> B1 và A thay đổi.
	UPDATE DON_HANG SET Tien_COD_Thuc_Thu = 250000 WHERE Ma_Don_Hang = 109;
	INSERT INTO tmp_KetQua (Test_Case, Result, Ma_Phien, Tong_Tien_Cod, Tong_Phi, Thuc_Nhan, Error_Code)
	SELECT 'T04: UPDATE COD thực thu đơn 109 = 250.000',
		IF((Tong_Tien_Cod, Tong_Cuoc_Phi_Va_Phu_Phi, So_Tien_Thuc_Nhan) = (250000, 60000, 190000), 'PASS', 'FAIL'),
		Ma_Phien, Tong_Tien_Cod, Tong_Cuoc_Phi_Va_Phu_Phi, So_Tien_Thuc_Nhan, 0
	FROM PHIEN_DOI_SOAT_KH WHERE Ma_Phien = 901;

	-- T05: UPDATE gắn đơn có sẵn 106 (COD 0, cước 50.000) vào phiên -> phiên có 2 đơn.
	UPDATE DON_HANG SET Ma_Phien_Doi_Soat_KH = 901 WHERE Ma_Don_Hang = 106;
	INSERT INTO tmp_KetQua (Test_Case, Result, Ma_Phien, Tong_Tien_Cod, Tong_Phi, Thuc_Nhan, Error_Code)
	SELECT 'T05: UPDATE gắn đơn 106 vào phiên 901',
		IF((Tong_Tien_Cod, Tong_Cuoc_Phi_Va_Phu_Phi, So_Tien_Thuc_Nhan) = (250000, 110000, 140000), 'PASS', 'FAIL'),
		Ma_Phien, Tong_Tien_Cod, Tong_Cuoc_Phi_Va_Phu_Phi, So_Tien_Thuc_Nhan, 0
	FROM PHIEN_DOI_SOAT_KH WHERE Ma_Phien = 901;

	-- T06: Sửa tay cột dẫn xuất -> bị tính lại, giữ nguyên giá trị đúng.
	UPDATE PHIEN_DOI_SOAT_KH SET Tong_Tien_Cod = 1, Tong_Cuoc_Phi_Va_Phu_Phi = 1, So_Tien_Thuc_Nhan = 1
	WHERE Ma_Phien = 901;
	INSERT INTO tmp_KetQua (Test_Case, Result, Ma_Phien, Tong_Tien_Cod, Tong_Phi, Thuc_Nhan, Error_Code)
	SELECT 'T06: Sửa tay 3 cột dẫn xuất của phiên 901',
		IF((Tong_Tien_Cod, Tong_Cuoc_Phi_Va_Phu_Phi, So_Tien_Thuc_Nhan) = (250000, 110000, 140000), 'PASS', 'FAIL'),
		Ma_Phien, Tong_Tien_Cod, Tong_Cuoc_Phi_Va_Phu_Phi, So_Tien_Thuc_Nhan, 0
	FROM PHIEN_DOI_SOAT_KH WHERE Ma_Phien = 901;

	-- T07: DELETE AP_DUNG (gỡ voucher) -> B2 tăng lại, A giảm.
	DELETE FROM AP_DUNG WHERE Ma_Voucher = 'GIAM02' AND Ma_Don_Hang = 109;
	INSERT INTO tmp_KetQua (Test_Case, Result, Ma_Phien, Tong_Tien_Cod, Tong_Phi, Thuc_Nhan, Error_Code)
	SELECT 'T07: DELETE voucher của đơn 109',
		IF((Tong_Tien_Cod, Tong_Cuoc_Phi_Va_Phu_Phi, So_Tien_Thuc_Nhan) = (250000, 120000, 130000), 'PASS', 'FAIL'),
		Ma_Phien, Tong_Tien_Cod, Tong_Cuoc_Phi_Va_Phu_Phi, So_Tien_Thuc_Nhan, 0
	FROM PHIEN_DOI_SOAT_KH WHERE Ma_Phien = 901;

	-- T08: Chuyển đơn 106 từ phiên 901 sang phiên 902 -> CẢ HAI phiên được tính lại.
	INSERT INTO PHIEN_DOI_SOAT_KH (Ma_Phien, Trang_Thai_Chuyen_Khoan, Tai_Khoan_Ngan_Hang_Nhan, Ma_Khach_Hang_Nhan)
	VALUES (902, 'CHO_CHUYEN', 'DEMO-BANK-902', 6);
	INSERT INTO DON_HANG (Ma_Don_Hang, Trang_Thai_Hien_Tai, Thoi_Diem_Tao, Tien_Thu_Ho_COD, Tien_COD_Thuc_Thu,
		Tong_Cuoc_Phi, Ma_Tai_Xe_Giao, Ma_Khach_Hang, Ma_Dich_Vu_Thuoc, Ma_Phieu_Doi_Soat, Ma_Phien_Doi_Soat_KH)
	VALUES (110, 'NHAP', '2026-11-21 08:00:00', 100000, 100000, 40000, NULL, 6, 1, NULL, 902);
	UPDATE DON_HANG SET Ma_Phien_Doi_Soat_KH = 902 WHERE Ma_Don_Hang = 106;
	INSERT INTO tmp_KetQua (Test_Case, Result, Ma_Phien, Tong_Tien_Cod, Tong_Phi, Thuc_Nhan, Error_Code)
	SELECT 'T08a: Chuyển đơn 106 sang 902 - phiên cũ 901',
		IF((Tong_Tien_Cod, Tong_Cuoc_Phi_Va_Phu_Phi, So_Tien_Thuc_Nhan) = (250000, 70000, 180000), 'PASS', 'FAIL'),
		Ma_Phien, Tong_Tien_Cod, Tong_Cuoc_Phi_Va_Phu_Phi, So_Tien_Thuc_Nhan, 0
	FROM PHIEN_DOI_SOAT_KH WHERE Ma_Phien = 901;
	INSERT INTO tmp_KetQua (Test_Case, Result, Ma_Phien, Tong_Tien_Cod, Tong_Phi, Thuc_Nhan, Error_Code)
	SELECT 'T08b: Chuyển đơn 106 sang 902 - phiên mới 902',
		IF((Tong_Tien_Cod, Tong_Cuoc_Phi_Va_Phu_Phi, So_Tien_Thuc_Nhan) = (100000, 90000, 10000), 'PASS', 'FAIL'),
		Ma_Phien, Tong_Tien_Cod, Tong_Cuoc_Phi_Va_Phu_Phi, So_Tien_Thuc_Nhan, 0
	FROM PHIEN_DOI_SOAT_KH WHERE Ma_Phien = 902;

	-- T09: Gắn đơn 107 (COD 0, cước 60.000) vào 902 -> A âm -> lỗi 53001, phiên 902 giữ nguyên.
	SET v_errno = 0, v_msg = '';
	BEGIN
		DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
			GET DIAGNOSTICS CONDITION 1 v_errno = MYSQL_ERRNO, v_msg = MESSAGE_TEXT;
		UPDATE DON_HANG SET Ma_Phien_Doi_Soat_KH = 902 WHERE Ma_Don_Hang = 107;
	END;
	INSERT INTO tmp_KetQua (Test_Case, Result, Ma_Phien, Tong_Tien_Cod, Tong_Phi, Thuc_Nhan, Error_Code, Error_Message)
	SELECT 'T09: Quyết toán âm bị chặn (gắn đơn 107 vào 902)',
		IF(v_errno = 53001 AND (Tong_Tien_Cod, Tong_Cuoc_Phi_Va_Phu_Phi, So_Tien_Thuc_Nhan) = (100000, 90000, 10000)
		   AND (SELECT Ma_Phien_Doi_Soat_KH FROM DON_HANG WHERE Ma_Don_Hang = 107) IS NULL, 'PASS', 'FAIL'),
		Ma_Phien, Tong_Tien_Cod, Tong_Cuoc_Phi_Va_Phu_Phi, So_Tien_Thuc_Nhan, v_errno, v_msg
	FROM PHIEN_DOI_SOAT_KH WHERE Ma_Phien = 902;

	-- T10: Phiên đã chuyển tiền (801) không bị sửa, trigger RB11 có sẵn chặn (lỗi 1644).
	SET v_errno = 0, v_msg = '';
	BEGIN
		DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
			GET DIAGNOSTICS CONDITION 1 v_errno = MYSQL_ERRNO, v_msg = MESSAGE_TEXT;
		UPDATE PHIEN_DOI_SOAT_KH SET Tong_Tien_Cod = 1 WHERE Ma_Phien = 801;
	END;
	INSERT INTO tmp_KetQua (Test_Case, Result, Ma_Phien, Tong_Tien_Cod, Tong_Phi, Thuc_Nhan, Error_Code, Error_Message)
	SELECT 'T10: Phiên đã chốt 801 không bị sửa',
		IF(v_errno = 1644 AND (Tong_Tien_Cod, Tong_Cuoc_Phi_Va_Phu_Phi, So_Tien_Thuc_Nhan) = (200000, 55000, 145000), 'PASS', 'FAIL'),
		Ma_Phien, Tong_Tien_Cod, Tong_Cuoc_Phi_Va_Phu_Phi, So_Tien_Thuc_Nhan, v_errno, v_msg
	FROM PHIEN_DOI_SOAT_KH WHERE Ma_Phien = 801;

	ROLLBACK; -- trả dữ liệu mẫu về như cũ

	SELECT Test_Case, Result, Ma_Phien, Tong_Tien_Cod, Tong_Phi, Thuc_Nhan, Error_Code, Error_Message
	FROM tmp_KetQua ORDER BY STT;
	DROP TEMPORARY TABLE tmp_KetQua;
END$$
DELIMITER ;

CALL sp_TestDanXuat();
DROP PROCEDURE sp_TestDanXuat;
