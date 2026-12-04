-- BTL2 / 1.1 - Ràng buộc ngữ nghĩa, chạy sau BTL2_1_1_MySQL.sql.
-- RB: số thứ tự ràng buộc trong BTL1, không phải thứ tự thực thi.
-- Phạm vi chưa bao phủ đầy đủ được mô tả riêng trong mục Limitations của README.

USE LOGISTICS_DB;
SET NAMES utf8mb4;
DELIMITER $$

-- Chuyên biệt hóa disjoint: một mã không đồng thời thuộc 2 lớp con.
CREATE PROCEDURE sp_KiemTraVaiTro(IN p_id INT, IN p_role VARCHAR(20))
BEGIN
	IF (p_role <> 'TAI_XE' AND EXISTS(SELECT 1 FROM TAI_XE WHERE Ma_Nguoi_Dung=p_id))
	OR (p_role <> 'KHACH_HANG' AND EXISTS(SELECT 1 FROM KHACH_HANG WHERE Ma_Nguoi_Dung=p_id))
	OR (p_role <> 'NHAN_VIEN' AND EXISTS(SELECT 1 FROM NHAN_VIEN WHERE Ma_Nguoi_Dung=p_id)) THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Người dùng đã thuộc một nhóm vai trò khác';
	END IF;
END$$
-- RB5: Kiểm tra hồ sơ khi tài xế ở trạng thái HOAT_DONG: tên người dùng khớp CCCD và tuổi >= 18.
-- CHECK CK_TX_KichHoat trong schema kiểm tra họ tên/ngày sinh trên GPLX và CCCD.
CREATE PROCEDURE sp_KiemTraTaiXe(IN p_id INT, IN p_status VARCHAR(20), IN p_cccd VARCHAR(150), IN p_dob1 DATE)
BEGIN
	IF p_status='HOAT_DONG' THEN
		IF NOT EXISTS(SELECT 1 FROM NGUOI_DUNG WHERE Ma_Nguoi_Dung=p_id AND BINARY Ho_Ten=BINARY p_cccd) THEN
			SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Họ tên tài xế không trùng hồ sơ người dùng';
		END IF;
		IF TIMESTAMPDIFF(YEAR,p_dob1,CURRENT_DATE)<18 THEN
			SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Tài xế chưa đủ 18 tuổi';
		END IF;
	END IF;
END$$
-- RB5 và chuyên biệt hóa disjoint: kiểm tra khi thêm hoặc cập nhật tài xế.
CREATE TRIGGER bi_tai_xe BEFORE INSERT ON TAI_XE FOR EACH ROW
BEGIN
	CALL sp_KiemTraVaiTro(NEW.Ma_Nguoi_Dung,'TAI_XE');
	CALL sp_KiemTraTaiXe(NEW.Ma_Nguoi_Dung,NEW.Trang_Thai_HD,NEW.CCCD_Ho_Ten,NEW.GPLX_Ngay_Sinh);
END$$
CREATE TRIGGER bu_tai_xe BEFORE UPDATE ON TAI_XE FOR EACH ROW
BEGIN
	CALL sp_KiemTraVaiTro(NEW.Ma_Nguoi_Dung,'TAI_XE');
	CALL sp_KiemTraTaiXe(NEW.Ma_Nguoi_Dung,NEW.Trang_Thai_HD,NEW.CCCD_Ho_Ten,NEW.GPLX_Ngay_Sinh);
END$$
-- Chuyên biệt hóa disjoint: kiểm tra khi thêm hoặc cập nhật khách hàng/nhân viên.
CREATE TRIGGER bi_khach_hang BEFORE INSERT ON KHACH_HANG FOR EACH ROW CALL sp_KiemTraVaiTro(NEW.Ma_Nguoi_Dung,'KHACH_HANG')$$
CREATE TRIGGER bu_khach_hang BEFORE UPDATE ON KHACH_HANG FOR EACH ROW CALL sp_KiemTraVaiTro(NEW.Ma_Nguoi_Dung,'KHACH_HANG')$$
CREATE TRIGGER bi_nhan_vien BEFORE INSERT ON NHAN_VIEN FOR EACH ROW CALL sp_KiemTraVaiTro(NEW.Ma_Nguoi_Dung,'NHAN_VIEN')$$
CREATE TRIGGER bu_nhan_vien BEFORE UPDATE ON NHAN_VIEN FOR EACH ROW CALL sp_KiemTraVaiTro(NEW.Ma_Nguoi_Dung,'NHAN_VIEN')$$
-- RB5: Không đổi tên người dùng làm sai lệch hồ sơ tài xế đang hoạt động.
CREATE TRIGGER bu_nguoi_dung BEFORE UPDATE ON NGUOI_DUNG FOR EACH ROW
BEGIN
	IF EXISTS(SELECT 1 FROM TAI_XE WHERE Ma_Nguoi_Dung=OLD.Ma_Nguoi_Dung AND Trang_Thai_HD='HOAT_DONG' AND BINARY CCCD_Ho_Ten<>BINARY NEW.Ho_Ten) THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Tên tài xế đang hoạt động phải khớp hồ sơ đã xác minh';
	END IF;
END$$

-- RB6: chống chu trình trực thuộc, đi dọc chuỗi cha.
CREATE PROCEDURE sp_KiemTraChuTrinhBuuCuc(IN p_id INT, IN p_parent INT)
BEGIN
	DECLARE v_parent INT;
	DECLARE v_steps INT DEFAULT 0;
	DECLARE v_max INT;
	SELECT COUNT(*)+1 INTO v_max FROM BUU_CUC;
	SET v_parent=p_parent;
	WHILE v_parent IS NOT NULL DO
		SET v_steps=v_steps+1;
		IF v_parent=p_id OR v_steps>v_max THEN
			SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Quan hệ trực thuộc tạo vòng lặp bưu cục';
		END IF;
		SELECT MAX(Ma_Buu_Cuc_Cap_Tren) INTO v_parent FROM BUU_CUC WHERE Ma_Buu_Cuc=v_parent;
	END WHILE;
END$$
CREATE TRIGGER bi_buu_cuc BEFORE INSERT ON BUU_CUC FOR EACH ROW CALL sp_KiemTraChuTrinhBuuCuc(NEW.Ma_Buu_Cuc,NEW.Ma_Buu_Cuc_Cap_Tren)$$
CREATE TRIGGER bu_buu_cuc BEFORE UPDATE ON BUU_CUC FOR EACH ROW CALL sp_KiemTraChuTrinhBuuCuc(NEW.Ma_Buu_Cuc,NEW.Ma_Buu_Cuc_Cap_Tren)$$

-- RB2: kiểm tra tổng hàng trên chuyến. Mẫu: toàn bộ kiện của mỗi đơn đi cùng chuyến.
CREATE PROCEDURE sp_KiemTraTaiChuyen()
BEGIN
	IF EXISTS (
	SELECT 1 FROM CHUYEN_XE c JOIN PHUONG_TIEN p ON p.Bien_So_Xe=c.Bien_So_Xe_Su_Dung
	JOIN VAN_CHUYEN_TREN v ON v.Ma_Chuyen=c.Ma_Chuyen JOIN KIEN_HANG k ON k.Ma_Don_Kien_Hang=v.Ma_Don_Hang
	WHERE c.Trang_Thai_Chuyen<>'DA_HUY'
	GROUP BY c.Ma_Chuyen,p.Tai_Trong,p.Chieu_Dai,p.Chieu_Rong,p.Chieu_Cao
	HAVING SUM(k.Khoi_Luong)>p.Tai_Trong OR SUM(k.Kich_Thuoc_Quy_Doi)>p.Chieu_Dai*p.Chieu_Rong*p.Chieu_Cao
	) THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Tổng khối lượng hoặc thể tích hàng vượt sức chứa xe';
	END IF;
END$$
CREATE TRIGGER ai_van_chuyen AFTER INSERT ON VAN_CHUYEN_TREN FOR EACH ROW CALL sp_KiemTraTaiChuyen()$$
CREATE TRIGGER au_van_chuyen AFTER UPDATE ON VAN_CHUYEN_TREN FOR EACH ROW CALL sp_KiemTraTaiChuyen()$$
CREATE TRIGGER ai_kien_hang AFTER INSERT ON KIEN_HANG FOR EACH ROW CALL sp_KiemTraTaiChuyen()$$
CREATE TRIGGER au_kien_hang AFTER UPDATE ON KIEN_HANG FOR EACH ROW CALL sp_KiemTraTaiChuyen()$$
CREATE TRIGGER au_phuong_tien AFTER UPDATE ON PHUONG_TIEN FOR EACH ROW CALL sp_KiemTraTaiChuyen()$$
CREATE TRIGGER au_chuyen_xe AFTER UPDATE ON CHUYEN_XE FOR EACH ROW CALL sp_KiemTraTaiChuyen()$$

-- RB9: Hai chuyến DANG_CHAY không được dùng chung xe hoặc tài xế (hai UNIQUE index hàm trong schema).
-- Kiểm tra xung đột giữa chuyến đang chạy và nhiệm vụ giao trực tiếp theo cả hai chiều.
-- Chỉ kiểm tra nhiệm vụ đang thực hiện; schema chưa có đủ mốc thời gian để kiểm tra chồng lấn lịch đầy đủ.
CREATE PROCEDURE sp_KiemTraLichChuyen(IN p_status VARCHAR(20), IN p_tx INT)
BEGIN
	IF p_status='DANG_CHAY' AND EXISTS(
	SELECT 1 FROM DON_HANG WHERE Ma_Tai_Xe_Giao=p_tx
	AND Trang_Thai_Hien_Tai IN ('DA_PHAN_CONG','DA_LAY_HANG','DANG_GIAO','DANG_CHUYEN_HOAN')
	) THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Tài xế đang có nhiệm vụ giao hàng trực tiếp';
	END IF;
END$$
CREATE TRIGGER bi_chuyen_xe BEFORE INSERT ON CHUYEN_XE FOR EACH ROW
	CALL sp_KiemTraLichChuyen(NEW.Trang_Thai_Chuyen,NEW.Ma_Tai_Xe_Phan_Cong)$$
CREATE TRIGGER bu_chuyen_xe BEFORE UPDATE ON CHUYEN_XE FOR EACH ROW
	CALL sp_KiemTraLichChuyen(NEW.Trang_Thai_Chuyen,NEW.Ma_Tai_Xe_Phan_Cong)$$
-- RB9: Kiểm tra tài xế của đơn trực tiếp không có chuyến đang chạy hoặc đơn độc lập đang thực hiện khác.
CREATE PROCEDURE sp_KiemTraLichDon(IN p_id INT, IN p_status VARCHAR(25), IN p_tx INT)
BEGIN
	IF p_tx IS NOT NULL AND p_status IN ('DA_PHAN_CONG','DA_LAY_HANG','DANG_GIAO','DANG_CHUYEN_HOAN') THEN
		IF EXISTS(SELECT 1 FROM CHUYEN_XE WHERE Ma_Tai_Xe_Phan_Cong=p_tx AND Trang_Thai_Chuyen='DANG_CHAY')
		OR EXISTS(SELECT 1 FROM DON_HANG WHERE Ma_Don_Hang<>p_id AND Ma_Tai_Xe_Giao=p_tx
		AND Trang_Thai_Hien_Tai IN ('DA_PHAN_CONG','DA_LAY_HANG','DANG_GIAO','DANG_CHUYEN_HOAN')) THEN
			SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Tài xế đã có nhiệm vụ vận chuyển độc lập đang thực hiện';
		END IF;
	END IF;
END$$
CREATE TRIGGER bi_don_hang_lich BEFORE INSERT ON DON_HANG FOR EACH ROW
	CALL sp_KiemTraLichDon(NEW.Ma_Don_Hang,NEW.Trang_Thai_Hien_Tai,NEW.Ma_Tai_Xe_Giao)$$
CREATE TRIGGER bu_don_hang_lich BEFORE UPDATE ON DON_HANG FOR EACH ROW
	CALL sp_KiemTraLichDon(OLD.Ma_Don_Hang,NEW.Trang_Thai_Hien_Tai,NEW.Ma_Tai_Xe_Giao)$$

-- RB1: Trạng thái ban đầu, chuyển trạng thái đơn hợp lệ và lịch sử.
-- RB3: bu_don_hang còn kiểm tra số điểm dừng, điểm lấy và việc hoàn thành toàn bộ điểm dừng.
CREATE TRIGGER bi_don_hang BEFORE INSERT ON DON_HANG FOR EACH ROW
BEGIN
	IF NEW.Trang_Thai_Hien_Tai<>'NHAP' THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Đơn mới phải bắt đầu ở trạng thái NHAP';
	END IF;
END$$
CREATE TRIGGER ai_don_hang AFTER INSERT ON DON_HANG FOR EACH ROW
	INSERT INTO LICH_SU_DON_HANG (DH_Ma_Don_Hang, Thoi_Diem_Cap_Nhat, Noi_Dung_Cap_Nhat, Trang_Thai, Su_Kien_Van_Chuyen) 
		VALUES(NEW.Ma_Don_Hang,NEW.Thoi_Diem_Tao,'Tạo đơn',NEW.Trang_Thai_Hien_Tai,'TAO_DON')$$
CREATE TRIGGER bu_don_hang BEFORE UPDATE ON DON_HANG FOR EACH ROW
BEGIN
	IF NEW.Trang_Thai_Hien_Tai<>OLD.Trang_Thai_Hien_Tai THEN
		IF NOT ((OLD.Trang_Thai_Hien_Tai='NHAP' AND NEW.Trang_Thai_Hien_Tai IN ('CHO_TIEP_NHAN','DA_HUY'))
		OR (OLD.Trang_Thai_Hien_Tai='CHO_TIEP_NHAN' AND NEW.Trang_Thai_Hien_Tai IN ('DA_PHAN_CONG','DA_HUY'))
		OR (OLD.Trang_Thai_Hien_Tai='DA_PHAN_CONG' AND NEW.Trang_Thai_Hien_Tai IN ('DA_LAY_HANG','DA_HUY'))
		OR (OLD.Trang_Thai_Hien_Tai='DA_LAY_HANG' AND NEW.Trang_Thai_Hien_Tai IN ('DANG_TRUNG_CHUYEN','DANG_GIAO'))
		OR (OLD.Trang_Thai_Hien_Tai='DANG_TRUNG_CHUYEN' AND NEW.Trang_Thai_Hien_Tai='DANG_GIAO')
		OR (OLD.Trang_Thai_Hien_Tai='DANG_GIAO' AND NEW.Trang_Thai_Hien_Tai IN ('HOAN_THANH','GIAO_THAT_BAI'))
		OR (OLD.Trang_Thai_Hien_Tai='GIAO_THAT_BAI' AND NEW.Trang_Thai_Hien_Tai IN ('CHO_GIAO_LAI','DANG_CHUYEN_HOAN'))
		OR (OLD.Trang_Thai_Hien_Tai='CHO_GIAO_LAI' AND NEW.Trang_Thai_Hien_Tai IN ('DANG_GIAO','DANG_CHUYEN_HOAN'))
		OR (OLD.Trang_Thai_Hien_Tai='DANG_CHUYEN_HOAN' AND NEW.Trang_Thai_Hien_Tai='DA_CHUYEN_HOAN')) THEN
			SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Chuyển trạng thái đơn hàng không hợp lệ';
		END IF;
		IF NEW.Trang_Thai_Hien_Tai='CHO_TIEP_NHAN' AND (SELECT COUNT(*) FROM DIEM_DUNG WHERE DH_Ma_Don_Hang=OLD.Ma_Don_Hang)<2 THEN
			SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Đơn cần ít nhất một điểm lấy và một điểm giao trước xác nhận';
		END IF;
		IF NEW.Trang_Thai_Hien_Tai='DA_LAY_HANG' AND NOT EXISTS(
		SELECT 1 FROM DIEM_DUNG WHERE DH_Ma_Don_Hang=OLD.Ma_Don_Hang AND So_Thu_Tu=1 AND Trang_Thai_Thuc_Hien='HOAN_THANH'
		) THEN
			SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Phải hoàn thành điểm lấy trước khi xác nhận đã lấy hàng';
		END IF;
		IF NEW.Trang_Thai_Hien_Tai='HOAN_THANH' AND EXISTS(SELECT 1 FROM DIEM_DUNG WHERE DH_Ma_Don_Hang=OLD.Ma_Don_Hang AND Trang_Thai_Thuc_Hien<>'HOAN_THANH') THEN
			SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Chưa hoàn thành mọi điểm dừng của đơn hàng';
		END IF;
	END IF;
END$$
-- RB1: Tự ghi lịch sử khi thay đổi trạng thái và ngăn sửa/xóa lịch sử.
CREATE TRIGGER au_don_hang AFTER UPDATE ON DON_HANG FOR EACH ROW
BEGIN
	DECLARE v_time DATETIME(6);
	IF NEW.Trang_Thai_Hien_Tai<>OLD.Trang_Thai_Hien_Tai THEN
		SELECT GREATEST(NOW(6),COALESCE(DATE_ADD(MAX(Thoi_Diem_Cap_Nhat),INTERVAL 1 MICROSECOND),NOW(6))) 
			INTO v_time FROM LICH_SU_DON_HANG WHERE DH_Ma_Don_Hang=OLD.Ma_Don_Hang;
		INSERT INTO LICH_SU_DON_HANG (DH_Ma_Don_Hang, Thoi_Diem_Cap_Nhat, Noi_Dung_Cap_Nhat, Trang_Thai, Su_Kien_Van_Chuyen) 
			VALUES(NEW.Ma_Don_Hang,v_time,CONCAT(OLD.Trang_Thai_Hien_Tai,' -> ',NEW.Trang_Thai_Hien_Tai),NEW.Trang_Thai_Hien_Tai,'DOI_TRANG_THAI');
	END IF;
END$$
CREATE TRIGGER bu_lich_su BEFORE UPDATE ON LICH_SU_DON_HANG FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Không được sửa lịch sử trạng thái'$$
CREATE TRIGGER bd_lich_su BEFORE DELETE ON LICH_SU_DON_HANG FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Không được xóa lịch sử trạng thái'$$

-- RB3: Thứ tự điểm dừng, chỉ thêm/xóa điểm theo quy định khi đơn NHAP; thực hiện đúng thứ tự.
-- RB4 (hỗ trợ): Điểm mới phải ở CHO; không đổi khóa điểm hoặc đảo trạng thái đã hoàn thành.
CREATE TRIGGER bi_diem_dung_sequence BEFORE INSERT ON DIEM_DUNG FOR EACH ROW
BEGIN
	IF NOT EXISTS(SELECT 1 FROM DON_HANG WHERE Ma_Don_Hang=NEW.DH_Ma_Don_Hang AND Trang_Thai_Hien_Tai='NHAP') THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Chỉ thêm điểm dừng trước xác nhận đơn';
	END IF;
	IF NEW.So_Thu_Tu<>(SELECT COALESCE(MAX(So_Thu_Tu),0)+1 FROM DIEM_DUNG WHERE DH_Ma_Don_Hang=NEW.DH_Ma_Don_Hang) THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Số thứ tự điểm dừng phải liên tục từ 1';
	END IF;
	IF NEW.Trang_Thai_Thuc_Hien<>'CHO' THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Điểm dừng mới phải ở trạng thái CHO';
	END IF;
END$$
CREATE TRIGGER bu_diem_dung_sequence BEFORE UPDATE ON DIEM_DUNG FOR EACH ROW
BEGIN
	IF NEW.DH_Ma_Don_Hang<>OLD.DH_Ma_Don_Hang OR NEW.So_Thu_Tu<>OLD.So_Thu_Tu THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Không đổi khóa điểm dừng, cần quy trình đổi tuyến riêng';
	END IF;
	IF OLD.Trang_Thai_Thuc_Hien='HOAN_THANH' AND NEW.Trang_Thai_Thuc_Hien<>'HOAN_THANH' THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Không được đảo trạng thái điểm đã hoàn thành';
	END IF;
	IF NEW.Trang_Thai_Thuc_Hien IN ('DANG_THUC_HIEN','HOAN_THANH','THAT_BAI') AND NEW.Trang_Thai_Thuc_Hien<>OLD.Trang_Thai_Thuc_Hien THEN
		IF NOT EXISTS(SELECT 1 FROM DON_HANG WHERE Ma_Don_Hang=NEW.DH_Ma_Don_Hang AND Trang_Thai_Hien_Tai IN ('DA_PHAN_CONG','DA_LAY_HANG','DANG_TRUNG_CHUYEN','DANG_GIAO')) THEN
			SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Đơn chưa ở giai đoạn thực hiện vận chuyển';
		END IF;
		IF EXISTS(SELECT 1 FROM DIEM_DUNG WHERE DH_Ma_Don_Hang=NEW.DH_Ma_Don_Hang AND So_Thu_Tu<NEW.So_Thu_Tu AND Trang_Thai_Thuc_Hien<>'HOAN_THANH') THEN
			SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Phải hoàn thành các điểm dừng trước theo đúng thứ tự';
		END IF;
	END IF;
END$$
CREATE TRIGGER bd_diem_dung_sequence BEFORE DELETE ON DIEM_DUNG FOR EACH ROW
BEGIN
	IF (NOT EXISTS(SELECT 1 FROM DON_HANG WHERE Ma_Don_Hang=OLD.DH_Ma_Don_Hang AND Trang_Thai_Hien_Tai='NHAP') 
	OR EXISTS(SELECT 1 FROM DIEM_DUNG WHERE DH_Ma_Don_Hang=OLD.DH_Ma_Don_Hang AND So_Thu_Tu>OLD.So_Thu_Tu)) THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Chỉ được xóa điểm cuối khi đơn chưa xác nhận';
	END IF;
END$$

-- RB12: voucher phải hợp lệ tại lúc đặt, đủ cước, chưa hết lượt.
CREATE PROCEDURE sp_KiemTraVoucher(IN p_code VARCHAR(30), IN p_order INT, IN p_old_code VARCHAR(30), IN p_exclude INT, IN p_discount DECIMAL(19,2))
BEGIN
	DECLARE v_fee DECIMAL(19,2); DECLARE v_min DECIMAL(19,2); DECLARE v_limit INT;
	DECLARE v_date DATETIME(6); DECLARE v_start DATETIME(6); DECLARE v_end DATETIME(6);
	DECLARE v_type VARCHAR(15); DECLARE v_value DECIMAL(19,2);
	SELECT Tong_Cuoc_Phi,Thoi_Diem_Tao INTO v_fee,v_date FROM DON_HANG WHERE Ma_Don_Hang=p_order;
	SELECT Gia_Tri_Don_Toi_Thieu,Gioi_Han_Luot_Dung,Thoi_Gian_Bat_Dau,Thoi_Gian_Ket_Thuc,Hinh_Thuc_Giam,Gia_Tri_Giam
		INTO v_min,v_limit,v_start,v_end,v_type,v_value FROM VOUCHER WHERE Ma_Voucher=p_code;
	IF v_fee IS NULL OR v_limit IS NULL THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Không tìm thấy đơn hàng hoặc voucher';
	END IF;
	IF v_date NOT BETWEEN v_start AND v_end THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Voucher không có hiệu lực tại thời điểm đặt đơn'; 
	END IF;
	IF v_fee<v_min THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Cước đơn chưa đạt mức tối thiểu để áp dụng voucher';
	END IF;
	IF (SELECT COUNT(*) FROM AP_DUNG WHERE Ma_Voucher=p_code AND (p_exclude IS NULL OR NOT (Ma_Voucher=p_old_code AND Ma_Don_Hang=p_exclude)))>=v_limit THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Voucher đã hết lượt sử dụng'; 
	END IF;
	IF p_discount<>LEAST(v_fee,IF(v_type='CO_DINH',v_value,ROUND(v_fee*v_value/100,2))) THEN 
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Giá trị giảm thực tế không khớp chính sách voucher';
	END IF;
	IF p_discount + (SELECT COALESCE(SUM(Gia_Tri_Giam_Thuc_Te),0) FROM AP_DUNG
					WHERE Ma_Don_Hang=p_order AND (p_exclude IS NULL OR NOT(Ma_Voucher=p_old_code AND Ma_Don_Hang=p_exclude)))>v_fee THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Tổng giảm giá không được vượt quá cước phí';
	END IF;
END$$
CREATE TRIGGER bi_ap_dung BEFORE INSERT ON AP_DUNG FOR EACH ROW CALL sp_KiemTraVoucher(NEW.Ma_Voucher,NEW.Ma_Don_Hang,NULL,NULL,NEW.Gia_Tri_Giam_Thuc_Te)$$
CREATE TRIGGER bu_ap_dung BEFORE UPDATE ON AP_DUNG FOR EACH ROW CALL sp_KiemTraVoucher(NEW.Ma_Voucher,NEW.Ma_Don_Hang,OLD.Ma_Voucher,OLD.Ma_Don_Hang,NEW.Gia_Tri_Giam_Thuc_Te)$$
-- RB12: Khóa chính sách voucher đã được áp dụng, không sửa hồi tố.
CREATE TRIGGER bu_voucher BEFORE UPDATE ON VOUCHER FOR EACH ROW
BEGIN
	IF (EXISTS(SELECT 1 FROM AP_DUNG WHERE Ma_Voucher=OLD.Ma_Voucher) 
		AND NOT(NEW.Hinh_Thuc_Giam<=>OLD.Hinh_Thuc_Giam 
				AND NEW.Gia_Tri_Giam<=>OLD.Gia_Tri_Giam 
				AND NEW.Thoi_Gian_Bat_Dau<=>OLD.Thoi_Gian_Bat_Dau 
                AND NEW.Thoi_Gian_Ket_Thuc<=>OLD.Thoi_Gian_Ket_Thuc 
				AND NEW.Gia_Tri_Don_Toi_Thieu<=>OLD.Gia_Tri_Don_Toi_Thieu 
                AND NEW.Gioi_Han_Luot_Dung<=>OLD.Gioi_Han_Luot_Dung)) THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Không sửa hồi tố chính sách voucher đã sử dụng';
	END IF;
END$$
CREATE TRIGGER bu_don_hang_voucher BEFORE UPDATE ON DON_HANG FOR EACH ROW
BEGIN
	IF ((NEW.Tong_Cuoc_Phi<>OLD.Tong_Cuoc_Phi OR NEW.Thoi_Diem_Tao<>OLD.Thoi_Diem_Tao) 
    AND EXISTS(SELECT 1 FROM AP_DUNG WHERE Ma_Don_Hang=OLD.Ma_Don_Hang)) THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Cần xử lý voucher trước khi thay đổi cước hoặc thời điểm đặt';
	END IF;
END$$
DELIMITER ;

-- RB11: Kiểm tra tổng COD, phí và giao dịch sổ cái khi xác nhận phiếu/phiên đối soát.
-- Bảo vệ dữ liệu đã chốt; không có khoản điều chỉnh riêng ngoài cước/phụ phí.
DELIMITER $$
CREATE TRIGGER bi_phieu_doi_soat BEFORE INSERT ON PHIEU_DOI_SOAT FOR EACH ROW
BEGIN
	IF NEW.Trang_Thai_Xu_Ly='DA_XAC_NHAN' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Tạo phiếu chờ xác nhận trước khi gắn đơn'; END IF;
END$$
CREATE TRIGGER bu_phieu_doi_soat BEFORE UPDATE ON PHIEU_DOI_SOAT FOR EACH ROW
BEGIN
	IF OLD.Trang_Thai_Xu_Ly='DA_XAC_NHAN' THEN 
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Phiếu đã chốt không được sửa trực tiếp'; 
    END IF;
	IF NEW.Trang_Thai_Xu_Ly='DA_XAC_NHAN' THEN
		IF (NOT EXISTS(SELECT 1 FROM DON_HANG WHERE Ma_Phieu_Doi_Soat=OLD.Ma_Phieu)
		OR NEW.So_Tien_Thuc_Nhan<>(SELECT COALESCE(SUM(Tien_COD_Thuc_Thu),0) FROM DON_HANG WHERE Ma_Phieu_Doi_Soat=OLD.Ma_Phieu)
		OR NOT EXISTS(SELECT 1 FROM SO_CAI_GIAO_DICH 
					  WHERE Ma_Giao_Dich=NEW.Ma_Giao_Dich AND Trang_Thai_Xu_Ly='DA_GHI_SO' AND Loai_Nghiep_Vu='BAN_GIAO_COD' AND So_Tien=NEW.So_Tien_Thuc_Nhan)
		OR EXISTS(SELECT 1 FROM DON_HANG WHERE Ma_Phieu_Doi_Soat=OLD.Ma_Phieu AND Trang_Thai_Hien_Tai<>'HOAN_THANH')) THEN
			SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Phiếu không khớp COD thực thu hoặc tài xế/đơn bàn giao';
		END IF;
	END IF;
END$$
CREATE TRIGGER bi_phien_doi_soat BEFORE INSERT ON PHIEN_DOI_SOAT_KH FOR EACH ROW
BEGIN
	IF NEW.Trang_Thai_Chuyen_Khoan='THANH_CONG' THEN 
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Tạo phiên chờ chuyển trước khi gắn đơn';
	END IF;
END$$
CREATE TRIGGER bu_phien_doi_soat BEFORE UPDATE ON PHIEN_DOI_SOAT_KH FOR EACH ROW
BEGIN
	IF OLD.Trang_Thai_Chuyen_Khoan='THANH_CONG' THEN 
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Phiên đã chuyển tiền không được sửa trực tiếp'; 
	END IF;
	IF NEW.Trang_Thai_Chuyen_Khoan='THANH_CONG' THEN
		IF (NOT EXISTS(SELECT 1 FROM DON_HANG WHERE Ma_Phien_Doi_Soat_KH=OLD.Ma_Phien)
		OR NEW.Tong_Tien_Cod<>(SELECT COALESCE(SUM(Tien_COD_Thuc_Thu),0) FROM DON_HANG WHERE Ma_Phien_Doi_Soat_KH=OLD.Ma_Phien)
		OR (NEW.So_Tien_Thuc_Nhan>0 AND NOT EXISTS(SELECT 1 FROM SO_CAI_GIAO_DICH 
			WHERE Ma_Giao_Dich=NEW.Ma_Giao_Dich AND Trang_Thai_Xu_Ly='DA_GHI_SO' AND Loai_Nghiep_Vu='DOI_SOAT_KH' AND So_Tien=NEW.So_Tien_Thuc_Nhan))
		OR (NEW.So_Tien_Thuc_Nhan=0 AND NEW.Ma_Giao_Dich IS NOT NULL)
		OR NEW.Tong_Cuoc_Phi_Va_Phu_Phi<>(SELECT COALESCE(SUM(d.Tong_Cuoc_Phi-COALESCE((
										  SELECT SUM(a.Gia_Tri_Giam_Thuc_Te) FROM AP_DUNG a WHERE a.Ma_Don_Hang=d.Ma_Don_Hang),0)),0) 
										  FROM DON_HANG d WHERE d.Ma_Phien_Doi_Soat_KH=OLD.Ma_Phien)
		OR EXISTS(SELECT 1 FROM DON_HANG d LEFT JOIN PHIEU_DOI_SOAT p ON p.Ma_Phieu=d.Ma_Phieu_Doi_Soat 
				  WHERE d.Ma_Phien_Doi_Soat_KH=OLD.Ma_Phien AND (p.Ma_Phieu IS NULL OR p.Trang_Thai_Xu_Ly<>'DA_XAC_NHAN'))) THEN
			SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Phiên đối soát không khớp COD, phí hoặc phiếu bàn giao chưa chốt';
		END IF;
	END IF;
END$$
-- RB11: Không thêm/xóa đơn thuộc phiếu hoặc phiên đã chốt.
CREATE TRIGGER bi_don_hang_cod BEFORE INSERT ON DON_HANG FOR EACH ROW
BEGIN
	IF (EXISTS(SELECT 1 FROM PHIEU_DOI_SOAT WHERE Ma_Phieu=NEW.Ma_Phieu_Doi_Soat AND Trang_Thai_Xu_Ly='DA_XAC_NHAN')
    OR EXISTS(SELECT 1 FROM PHIEN_DOI_SOAT_KH WHERE Ma_Phien=NEW.Ma_Phien_Doi_Soat_KH AND Trang_Thai_Chuyen_Khoan='THANH_CONG')) THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Không thêm đơn vào phiếu hoặc phiên đã chốt';
	END IF;
END$$
-- RB10: CHECK CK_DH_COD giới hạn COD thực thu; khóa COD yêu cầu khi trạng thái cũ khác NHAP.
-- RB11: Bảo vệ dữ liệu nguồn của phiếu và phiên đối soát đã chốt.
CREATE TRIGGER bu_don_hang_cod BEFORE UPDATE ON DON_HANG FOR EACH ROW
BEGIN
	-- RB10: Không thay đổi COD yêu cầu sau khi đơn rời NHAP.
	IF OLD.Trang_Thai_Hien_Tai<>'NHAP' AND NEW.Tien_Thu_Ho_COD<>OLD.Tien_Thu_Ho_COD THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Không đổi COD yêu cầu sau khi xác nhận đơn';
	END IF;
	IF (NOT(NEW.Ma_Phieu_Doi_Soat<=>OLD.Ma_Phieu_Doi_Soat) 
		OR NEW.Tien_COD_Thuc_Thu<>OLD.Tien_COD_Thuc_Thu 
		OR NEW.Tien_Thu_Ho_COD<>OLD.Tien_Thu_Ho_COD 
        OR NOT(NEW.Ma_Tai_Xe_Giao<=>OLD.Ma_Tai_Xe_Giao) 
        OR NEW.Trang_Thai_Hien_Tai<>OLD.Trang_Thai_Hien_Tai)
		AND EXISTS(SELECT 1 FROM PHIEU_DOI_SOAT WHERE Ma_Phieu IN (OLD.Ma_Phieu_Doi_Soat,NEW.Ma_Phieu_Doi_Soat) AND Trang_Thai_Xu_Ly='DA_XAC_NHAN') THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Không thay đổi dữ liệu bàn giao COD của phiếu đã chốt';
	END IF;
	IF (NOT(NEW.Ma_Phien_Doi_Soat_KH<=>OLD.Ma_Phien_Doi_Soat_KH)
		OR NEW.Tien_COD_Thuc_Thu<>OLD.Tien_COD_Thuc_Thu
        OR NEW.Tien_Thu_Ho_COD<>OLD.Tien_Thu_Ho_COD
        OR NEW.Tong_Cuoc_Phi<>OLD.Tong_Cuoc_Phi
        OR NEW.Ma_Khach_Hang<>OLD.Ma_Khach_Hang
        OR NOT(NEW.Ma_Phieu_Doi_Soat<=>OLD.Ma_Phieu_Doi_Soat))
	AND EXISTS(SELECT 1 FROM PHIEN_DOI_SOAT_KH WHERE Ma_Phien IN (OLD.Ma_Phien_Doi_Soat_KH,NEW.Ma_Phien_Doi_Soat_KH) AND Trang_Thai_Chuyen_Khoan='THANH_CONG') THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Không thay đổi dữ liệu của phiên đã chuyển tiền';
	END IF;
END$$
CREATE TRIGGER bd_don_hang_cod BEFORE DELETE ON DON_HANG FOR EACH ROW
BEGIN
	IF (EXISTS(SELECT 1 FROM PHIEU_DOI_SOAT WHERE Ma_Phieu=OLD.Ma_Phieu_Doi_Soat AND Trang_Thai_Xu_Ly='DA_XAC_NHAN') 
	OR EXISTS(SELECT 1 FROM PHIEN_DOI_SOAT_KH WHERE Ma_Phien=OLD.Ma_Phien_Doi_Soat_KH AND Trang_Thai_Chuyen_Khoan='THANH_CONG')) THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Không xóa đơn thuộc đối soát đã chốt';
	END IF;
END$$
DELIMITER ;

-- RB11 (liên quan RB12): Bảo toàn giá trị quyết toán nếu voucher bị thêm/sửa/gỡ sau chốt.
DELIMITER $$
CREATE TRIGGER bi_ap_dung_chot BEFORE INSERT ON AP_DUNG FOR EACH ROW
BEGIN
	IF (EXISTS(SELECT 1 FROM DON_HANG d JOIN PHIEN_DOI_SOAT_KH p ON p.Ma_Phien=d.Ma_Phien_Doi_Soat_KH 
				WHERE d.Ma_Don_Hang=NEW.Ma_Don_Hang AND p.Trang_Thai_Chuyen_Khoan='THANH_CONG')) THEN 
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Không áp voucher vào đơn đã đối soát';
	END IF;
END$$
CREATE TRIGGER bu_ap_dung_chot BEFORE UPDATE ON AP_DUNG FOR EACH ROW
BEGIN
	IF (EXISTS(SELECT 1 FROM DON_HANG d JOIN PHIEN_DOI_SOAT_KH p ON p.Ma_Phien=d.Ma_Phien_Doi_Soat_KH 
				WHERE d.Ma_Don_Hang IN (OLD.Ma_Don_Hang,NEW.Ma_Don_Hang) AND p.Trang_Thai_Chuyen_Khoan='THANH_CONG')) THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Không sửa voucher của đơn đã đối soát';
	END IF;
END$$
CREATE TRIGGER bd_ap_dung_chot BEFORE DELETE ON AP_DUNG FOR EACH ROW
BEGIN
	IF (EXISTS(SELECT 1 FROM DON_HANG d JOIN PHIEN_DOI_SOAT_KH p ON p.Ma_Phien=d.Ma_Phien_Doi_Soat_KH
				WHERE d.Ma_Don_Hang=OLD.Ma_Don_Hang AND p.Trang_Thai_Chuyen_Khoan='THANH_CONG')) THEN 
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Không gỡ voucher của đơn đã đối soát'; END IF;
END$$
DELIMITER ;

-- RB13: kiểm tra cân bằng Nợ/Có khi chốt, khóa chứng từ đã ghi sổ.
DELIMITER $$
CREATE TRIGGER bi_so_cai BEFORE INSERT ON SO_CAI_GIAO_DICH FOR EACH ROW
BEGIN
	IF NEW.Trang_Thai_Xu_Ly<>'NHAP' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Giao dịch mới phải chờ ghi sổ'; END IF;
END$$
CREATE TRIGGER bu_so_cai BEFORE UPDATE ON SO_CAI_GIAO_DICH FOR EACH ROW
BEGIN
	DECLARE v_no DECIMAL(30,2); DECLARE v_co DECIMAL(30,2);
	IF OLD.Trang_Thai_Xu_Ly='DA_GHI_SO' THEN 
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Giao dịch đã ghi sổ chỉ được điều chỉnh bằng giao dịch mới';
	END IF;
	IF OLD.Trang_Thai_Xu_Ly='DA_HUY' AND NEW.Trang_Thai_Xu_Ly<>'DA_HUY' THEN 
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Không mở lại giao dịch đã hủy';
	END IF;
	IF NEW.Trang_Thai_Xu_Ly='DA_GHI_SO' THEN
		SELECT COALESCE(SUM(CASE WHEN Loai_But_Toan='NO' THEN So_Tien ELSE 0 END),0),
				COALESCE(SUM(CASE WHEN Loai_But_Toan='CO' THEN So_Tien ELSE 0 END),0) INTO v_no,v_co FROM BUT_TOAN WHERE Ma_Giao_Dich=OLD.Ma_Giao_Dich;
		IF v_no<>v_co OR v_no<>NEW.So_Tien OR v_no<=0 THEN 
			SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Không ghi sổ: tổng Nợ, tổng Có và số tiền giao dịch phải bằng nhau';
		END IF;
	END IF;
END$$
CREATE TRIGGER bd_so_cai BEFORE DELETE ON SO_CAI_GIAO_DICH FOR EACH ROW
BEGIN
	IF OLD.Trang_Thai_Xu_Ly='DA_GHI_SO' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Không xóa giao dịch đã ghi sổ'; END IF;
END$$
CREATE TRIGGER bi_but_toan BEFORE INSERT ON BUT_TOAN FOR EACH ROW
BEGIN
	IF NOT EXISTS(SELECT 1 FROM SO_CAI_GIAO_DICH WHERE Ma_Giao_Dich=NEW.Ma_Giao_Dich AND Trang_Thai_Xu_Ly='NHAP') THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Chỉ thêm bút toán vào giao dịch chờ ghi sổ'; 
	END IF;
END$$
CREATE TRIGGER bu_but_toan BEFORE UPDATE ON BUT_TOAN FOR EACH ROW
BEGIN
	IF (NOT EXISTS(SELECT 1 FROM SO_CAI_GIAO_DICH WHERE Ma_Giao_Dich=OLD.Ma_Giao_Dich AND Trang_Thai_Xu_Ly='NHAP') 
    OR NOT EXISTS(SELECT 1 FROM SO_CAI_GIAO_DICH WHERE Ma_Giao_Dich=NEW.Ma_Giao_Dich AND Trang_Thai_Xu_Ly='NHAP')) THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Không sửa bút toán của giao dịch đã khóa';
	END IF;
END$$
CREATE TRIGGER bd_but_toan BEFORE DELETE ON BUT_TOAN FOR EACH ROW
BEGIN
	IF NOT EXISTS(SELECT 1 FROM SO_CAI_GIAO_DICH WHERE Ma_Giao_Dich=OLD.Ma_Giao_Dich AND Trang_Thai_Xu_Ly='NHAP') THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Không xóa bút toán của giao dịch đã khóa';
	END IF;
END$$
DELIMITER ;
