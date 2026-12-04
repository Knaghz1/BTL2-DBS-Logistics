-- BTL2 / 2.2.2 - Trigger tính thuộc tính dẫn xuất của PHIEN_DOI_SOAT_KH.
-- Chạy sau BTL2_1_1_constraints.sql (có thể chạy trước hoặc sau dữ liệu mẫu).
--
-- Thuộc tính dẫn xuất (theo thứ tự tính):
--   B1  Tong_Tien_Cod            = SUM(DON_HANG.Tien_COD_Thuc_Thu) của các đơn thuộc phiên
--   B2  Tong_Cuoc_Phi_Va_Phu_Phi = SUM(DON_HANG.Tong_Cuoc_Phi - tổng AP_DUNG.Gia_Tri_Giam_Thuc_Te của đơn)
--   A   So_Tien_Thuc_Nhan        = B1 - B2   (A dùng B1, B2 nên phải tính B1, B2 trước)
--
-- Thao tác DML làm thay đổi giá trị:
--   DON_HANG          INSERT/DELETE đơn có Ma_Phien_Doi_Soat_KH
--                     UPDATE Ma_Phien_Doi_Soat_KH (phiên cũ và phiên mới), Tien_COD_Thuc_Thu, Tong_Cuoc_Phi
--   AP_DUNG           INSERT/DELETE voucher; UPDATE Gia_Tri_Giam_Thuc_Te hoặc Ma_Don_Hang
--   PHIEN_DOI_SOAT_KH INSERT hoặc UPDATE sửa tay 3 cột trên -> tính lại, không nhận giá trị nhập tay
--
-- Phiên đã THANH_CONG được bảo vệ bởi các trigger RB11 có sẵn (bu_don_hang_cod, *_ap_dung_chot,
-- bu_phien_doi_soat), nên các trigger dưới đây không bao giờ phải sửa phiên đã chốt.

USE LOGISTICS_DB;
SET NAMES utf8mb4;

DROP TRIGGER IF EXISTS bi_phien_dan_xuat;
DROP TRIGGER IF EXISTS bu_phien_dan_xuat;
DROP TRIGGER IF EXISTS ai_don_hang_phien;
DROP TRIGGER IF EXISTS au_don_hang_phien;
DROP TRIGGER IF EXISTS ad_don_hang_phien;
DROP TRIGGER IF EXISTS ai_ap_dung_phien;
DROP TRIGGER IF EXISTS au_ap_dung_phien;
DROP TRIGGER IF EXISTS ad_ap_dung_phien;
DROP PROCEDURE IF EXISTS sp_TinhTongPhienDoiSoat;
DROP PROCEDURE IF EXISTS sp_CapNhatPhienDoiSoat;
DROP PROCEDURE IF EXISTS sp_CapNhatPhienTheoDon;

DELIMITER $$

-- (1) Chỉ TÍNH, không ghi: trả về B1, B2, A của một phiên.
CREATE PROCEDURE sp_TinhTongPhienDoiSoat(
	IN  p_Ma_Phien INT,
	OUT o_Tong_Tien_Cod DECIMAL(19,2),
	OUT o_Tong_Phi DECIMAL(19,2),
	OUT o_Thuc_Nhan DECIMAL(19,2))
BEGIN
	DECLARE v_msg VARCHAR(255);
	-- B1: tổng COD thực thu
	SELECT COALESCE(SUM(d.Tien_COD_Thuc_Thu),0)
	INTO o_Tong_Tien_Cod
	FROM DON_HANG d
	WHERE d.Ma_Phien_Doi_Soat_KH = p_Ma_Phien;

	-- B2: tổng cước sau giảm giá (mỗi đơn: cước - tổng voucher đã áp)
	SELECT COALESCE(SUM(d.Tong_Cuoc_Phi - COALESCE(g.Tong_Giam,0)),0)
	INTO o_Tong_Phi
	FROM DON_HANG d
	LEFT JOIN (SELECT Ma_Don_Hang, SUM(Gia_Tri_Giam_Thuc_Te) AS Tong_Giam
	           FROM AP_DUNG GROUP BY Ma_Don_Hang) g ON g.Ma_Don_Hang = d.Ma_Don_Hang
	WHERE d.Ma_Phien_Doi_Soat_KH = p_Ma_Phien;

	-- A: chỉ tính sau khi đã có B1 và B2
	SET o_Thuc_Nhan = o_Tong_Tien_Cod - o_Tong_Phi;

	IF o_Thuc_Nhan < 0 THEN
		SET v_msg = CONCAT('Phiên đối soát ', p_Ma_Phien, ': tổng cước sau giảm (', o_Tong_Phi,
		                  ') vượt tổng COD thực thu (', o_Tong_Tien_Cod,
		                  '), hệ thống không hỗ trợ quyết toán âm');
		SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO = 53001, MESSAGE_TEXT = v_msg;
	END IF;
END$$

-- (2) Tính rồi GHI vào phiên. Gọi từ trigger của DON_HANG và AP_DUNG.
CREATE PROCEDURE sp_CapNhatPhienDoiSoat(IN p_Ma_Phien INT)
BEGIN
	DECLARE v_cod, v_phi, v_net DECIMAL(19,2);
	IF p_Ma_Phien IS NOT NULL THEN
		CALL sp_TinhTongPhienDoiSoat(p_Ma_Phien, v_cod, v_phi, v_net);
		UPDATE PHIEN_DOI_SOAT_KH
		SET Tong_Tien_Cod = v_cod,
		    Tong_Cuoc_Phi_Va_Phu_Phi = v_phi,
		    So_Tien_Thuc_Nhan = v_net
		WHERE Ma_Phien = p_Ma_Phien;
	END IF;
END$$

-- (3) Từ mã đơn tìm ra phiên rồi cập nhật (dùng cho AP_DUNG).
CREATE PROCEDURE sp_CapNhatPhienTheoDon(IN p_Ma_Don_Hang INT)
BEGIN
	DECLARE v_phien INT DEFAULT NULL;
	SELECT Ma_Phien_Doi_Soat_KH INTO v_phien FROM DON_HANG WHERE Ma_Don_Hang = p_Ma_Don_Hang;
	CALL sp_CapNhatPhienDoiSoat(v_phien);
END$$

-- ===== PHIEN_DOI_SOAT_KH: không nhận giá trị nhập tay =====
-- PRECEDES: chạy TRƯỚC trigger kiểm tra RB11 có sẵn, để RB11 kiểm tra trên giá trị đã tính đúng.
CREATE TRIGGER bi_phien_dan_xuat BEFORE INSERT ON PHIEN_DOI_SOAT_KH
FOR EACH ROW PRECEDES bi_phien_doi_soat
BEGIN
	DECLARE v_cod, v_phi, v_net DECIMAL(19,2);
	CALL sp_TinhTongPhienDoiSoat(NEW.Ma_Phien, v_cod, v_phi, v_net); -- phiên mới chưa có đơn -> 0
	SET NEW.Tong_Tien_Cod = v_cod,
	    NEW.Tong_Cuoc_Phi_Va_Phu_Phi = v_phi,
	    NEW.So_Tien_Thuc_Nhan = v_net;
END$$

CREATE TRIGGER bu_phien_dan_xuat BEFORE UPDATE ON PHIEN_DOI_SOAT_KH
FOR EACH ROW PRECEDES bu_phien_doi_soat
BEGIN
	DECLARE v_cod, v_phi, v_net DECIMAL(19,2);
	IF OLD.Trang_Thai_Chuyen_Khoan <> 'THANH_CONG' THEN -- phiên đã chốt: để bu_phien_doi_soat báo lỗi
		CALL sp_TinhTongPhienDoiSoat(OLD.Ma_Phien, v_cod, v_phi, v_net);
		SET NEW.Tong_Tien_Cod = v_cod,
		    NEW.Tong_Cuoc_Phi_Va_Phu_Phi = v_phi,
		    NEW.So_Tien_Thuc_Nhan = v_net;
	END IF;
END$$

-- ===== DON_HANG =====
CREATE TRIGGER ai_don_hang_phien AFTER INSERT ON DON_HANG FOR EACH ROW
BEGIN
	CALL sp_CapNhatPhienDoiSoat(NEW.Ma_Phien_Doi_Soat_KH);
END$$

CREATE TRIGGER au_don_hang_phien AFTER UPDATE ON DON_HANG FOR EACH ROW
BEGIN
	IF NOT (NEW.Ma_Phien_Doi_Soat_KH <=> OLD.Ma_Phien_Doi_Soat_KH) THEN
		CALL sp_CapNhatPhienDoiSoat(OLD.Ma_Phien_Doi_Soat_KH); -- phiên cũ mất đơn
		CALL sp_CapNhatPhienDoiSoat(NEW.Ma_Phien_Doi_Soat_KH); -- phiên mới thêm đơn
	ELSEIF NEW.Tien_COD_Thuc_Thu <> OLD.Tien_COD_Thuc_Thu
	    OR NEW.Tong_Cuoc_Phi <> OLD.Tong_Cuoc_Phi THEN
		CALL sp_CapNhatPhienDoiSoat(NEW.Ma_Phien_Doi_Soat_KH);
	END IF;
END$$

CREATE TRIGGER ad_don_hang_phien AFTER DELETE ON DON_HANG FOR EACH ROW
BEGIN
	CALL sp_CapNhatPhienDoiSoat(OLD.Ma_Phien_Doi_Soat_KH);
END$$

-- ===== AP_DUNG =====
CREATE TRIGGER ai_ap_dung_phien AFTER INSERT ON AP_DUNG FOR EACH ROW
BEGIN
	CALL sp_CapNhatPhienTheoDon(NEW.Ma_Don_Hang);
END$$

CREATE TRIGGER au_ap_dung_phien AFTER UPDATE ON AP_DUNG FOR EACH ROW
BEGIN
	IF NEW.Ma_Don_Hang <> OLD.Ma_Don_Hang THEN
		CALL sp_CapNhatPhienTheoDon(OLD.Ma_Don_Hang);
		CALL sp_CapNhatPhienTheoDon(NEW.Ma_Don_Hang);
	ELSEIF NEW.Gia_Tri_Giam_Thuc_Te <> OLD.Gia_Tri_Giam_Thuc_Te THEN
		CALL sp_CapNhatPhienTheoDon(NEW.Ma_Don_Hang);
	END IF;
END$$

CREATE TRIGGER ad_ap_dung_phien AFTER DELETE ON AP_DUNG FOR EACH ROW
BEGIN
	CALL sp_CapNhatPhienTheoDon(OLD.Ma_Don_Hang);
END$$

DELIMITER ;

-- Kiểm tra nhanh: giá trị lưu trữ phải khớp giá trị tính lại.
SELECT p.Ma_Phien, p.Trang_Thai_Chuyen_Khoan, p.Tong_Tien_Cod, p.Tong_Cuoc_Phi_Va_Phu_Phi, p.So_Tien_Thuc_Nhan
FROM PHIEN_DOI_SOAT_KH p ORDER BY p.Ma_Phien;
