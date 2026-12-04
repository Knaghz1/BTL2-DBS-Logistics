-- BTL2 / 2.2.1 - RB4: Điểm giao hàng hoàn thành bắt buộc phải có bằng chứng ePOD hợp lệ.
-- DDL: ảnh không rỗng, tọa độ GPS dạng POINT SRID 4326, thời điểm không được NULL, khóa ngoại ghép tới DIEM_DUNG và ràng buộc CHECK So_Thu_Tu_EPOD > 1.
-- bi_diem_dung_sequence (02) ép điểm dừng mới về trạng thái CHO, không có trigger trùng lặp.
-- bu_diem_dung_sequence (02) cấm hoàn tác điểm dừng đã hoàn thành hoặc đổi khóa của điểm đó.
USE LOGISTICS_DB;
SET NAMES utf8mb4;
DELIMITER $$

CREATE TRIGGER bu_diem_dung_epod BEFORE UPDATE ON DIEM_DUNG
FOR EACH ROW PRECEDES bu_diem_dung_sequence
BEGIN
	IF (NEW.Loai_Diem='GIAO_HANG' 
		AND NEW.Trang_Thai_Thuc_Hien='HOAN_THANH'
		AND NOT EXISTS(
			SELECT 1 FROM BANG_CHUNG_GIAO_HANG b
			WHERE b.Ma_Don_Hang_EPOD=NEW.DH_Ma_Don_Hang AND b.So_Thu_Tu_EPOD=NEW.So_Thu_Tu
		)) THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Điểm giao chưa có bằng chứng ePOD hợp lệ';
	END IF;
END$$

-- Giữ nguyên chứng từ đã chốt (kể cả khi giá trị khóa mới được đề xuất khác khóa cũ).
CREATE TRIGGER bu_epod BEFORE UPDATE ON BANG_CHUNG_GIAO_HANG FOR EACH ROW
BEGIN
	IF (EXISTS(SELECT 1 FROM DIEM_DUNG WHERE DH_Ma_Don_Hang=OLD.Ma_Don_Hang_EPOD
	AND So_Thu_Tu=OLD.So_Thu_Tu_EPOD AND Trang_Thai_Thuc_Hien='HOAN_THANH')) THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Không được sửa ePOD của điểm giao đã hoàn thành';
	END IF;
END$$

CREATE TRIGGER bd_epod BEFORE DELETE ON BANG_CHUNG_GIAO_HANG FOR EACH ROW
BEGIN
	IF (EXISTS(SELECT 1 FROM DIEM_DUNG WHERE DH_Ma_Don_Hang=OLD.Ma_Don_Hang_EPOD
		AND So_Thu_Tu=OLD.So_Thu_Tu_EPOD AND Trang_Thai_Thuc_Hien='HOAN_THANH')) THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Không được xóa ePOD của điểm giao đã hoàn thành';
	END IF;
END$$
DELIMITER ;
