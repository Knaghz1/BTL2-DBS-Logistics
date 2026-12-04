-- BTL2 / 2.2.1 - Kiểm thử ePOD triggers. Chạy sau BTL2_1_2_seed_data
-- Mọi thay đổi đều được rollback.
USE LOGISTICS_DB;
SET NAMES utf8mb4;
DROP PROCEDURE IF EXISTS sp_TestEPOD;
DELIMITER $$
CREATE PROCEDURE sp_TestEPOD()
BEGIN
	DECLARE v_errno INT DEFAULT 0;
	DECLARE v_msg VARCHAR(512) DEFAULT '';
	DECLARE EXIT HANDLER FOR SQLEXCEPTION
 BEGIN
	ROLLBACK;
	RESIGNAL;
 END;
 START TRANSACTION;

 SAVEPOINT sp_case;
 SET v_errno=0;
 SET v_msg='';
 BEGIN
	DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
		GET DIAGNOSTICS CONDITION 1 v_errno=MYSQL_ERRNO,v_msg=MESSAGE_TEXT;
	UPDATE DIEM_DUNG SET Trang_Thai_Thuc_Hien='HOAN_THANH' WHERE DH_Ma_Don_Hang=106 AND So_Thu_Tu=2;
 END;
 SELECT 'T01: Complete delivery without evidence' AS Test_Case,
        IF(v_errno=1644 AND v_msg='Điểm giao chưa có bằng chứng ePOD hợp lệ','PASS','FAIL') AS Result,
        v_errno AS Error_Code, v_msg AS Error_Message;
 ROLLBACK TO SAVEPOINT sp_case;
 RELEASE SAVEPOINT sp_case;

 SAVEPOINT sp_case;
 SET v_errno=0;
 SET v_msg='';
 BEGIN
  DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
   GET DIAGNOSTICS CONDITION 1 v_errno=MYSQL_ERRNO,v_msg=MESSAGE_TEXT;
  DELETE FROM BANG_CHUNG_GIAO_HANG WHERE Ma_Bang_Chung=301;
 END;
 SELECT 'T02: Delete finalized evidence' AS Test_Case,
        IF(v_errno=1644 AND v_msg='Không được xóa ePOD của điểm giao đã hoàn thành','PASS','FAIL') AS Result,
        v_errno AS Error_Code, v_msg AS Error_Message;
 ROLLBACK TO SAVEPOINT sp_case;
 RELEASE SAVEPOINT sp_case;

 SAVEPOINT sp_case;
 SET v_errno=0;
 SET v_msg='';
 BEGIN
  DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
   GET DIAGNOSTICS CONDITION 1 v_errno=MYSQL_ERRNO,v_msg=MESSAGE_TEXT;
  UPDATE BANG_CHUNG_GIAO_HANG SET Hinh_Anh='demo/changed.jpg' WHERE Ma_Bang_Chung=301;
 END;
 SELECT 'T03: Modify finalized evidence' AS Test_Case,
        IF(v_errno=1644 AND v_msg='Không được sửa ePOD của điểm giao đã hoàn thành','PASS','FAIL') AS Result,
        v_errno AS Error_Code, v_msg AS Error_Message;
 ROLLBACK TO SAVEPOINT sp_case;
 RELEASE SAVEPOINT sp_case;

 SAVEPOINT sp_case;
 SET v_errno=0;
 SET v_msg='';
 BEGIN
  DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
   GET DIAGNOSTICS CONDITION 1 v_errno=MYSQL_ERRNO,v_msg=MESSAGE_TEXT;
  INSERT INTO BANG_CHUNG_GIAO_HANG (Ma_Bang_Chung,Hinh_Anh,Chu_Ky,Toa_Do_GPS,Thoi_Diem_Xac_Nhan,Ma_Don_Hang_EPOD,So_Thu_Tu_EPOD) VALUES (399,'demo/invalid.jpg',NULL,ST_GeomFromText('POINT(106.66 10.81)',4326,'axis-order=long-lat'),NOW(6),106,1);
 END;
 SELECT 'T04: Link evidence to pickup (DDL CHECK)' AS Test_Case,
        IF(v_errno=3819,'PASS','FAIL') AS Result,
        v_errno AS Error_Code, v_msg AS Error_Message;
 ROLLBACK TO SAVEPOINT sp_case;
 RELEASE SAVEPOINT sp_case;

 SAVEPOINT sp_case;
 SET v_errno=0;
 SET v_msg='';
 BEGIN
  DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
   GET DIAGNOSTICS CONDITION 1 v_errno=MYSQL_ERRNO,v_msg=MESSAGE_TEXT;
  INSERT INTO DIEM_DUNG (DH_Ma_Don_Hang,So_Thu_Tu,Loai_Diem,Dia_Chi_Chi_Tiet,Toa_Do_Dia_Ly,Ten_Lien_He,SDT_Lien_He,Trang_Thai_Thuc_Hien) VALUES (107,3,'GIAO_HANG','Địa chỉ kiểm thử',NULL,'Liên hệ thử','0910000999','HOAN_THANH');
 END;
 SELECT 'T05: Insert completed new stop (RB3)' AS Test_Case,
        IF(v_errno=1644 AND v_msg='Điểm dừng mới phải ở trạng thái CHO','PASS','FAIL') AS Result,
        v_errno AS Error_Code, v_msg AS Error_Message;
 ROLLBACK TO SAVEPOINT sp_case;
 RELEASE SAVEPOINT sp_case;

 -- Luồng hợp lệ: ghi bằng chứng giao hàng hợp lệ và chỉ hoàn thành điểm dừng tiếp theo.
 SAVEPOINT sp_case;
 SET v_errno=0;
 SET v_msg='';
 BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
   GET DIAGNOSTICS CONDITION 1 v_errno=MYSQL_ERRNO,v_msg=MESSAGE_TEXT;
  INSERT INTO BANG_CHUNG_GIAO_HANG
   (Ma_Bang_Chung,Hinh_Anh,Chu_Ky,Toa_Do_GPS,Thoi_Diem_Xac_Nhan,Ma_Don_Hang_EPOD,So_Thu_Tu_EPOD)
  VALUES (399,'demo/epod_106_2.jpg',NULL,
   ST_GeomFromText('POINT(106.67 10.81)',4326,'axis-order=long-lat'),NOW(6),106,2);
  UPDATE DIEM_DUNG SET Trang_Thai_Thuc_Hien='HOAN_THANH'
   WHERE DH_Ma_Don_Hang=106 AND So_Thu_Tu=2;
 END;
 SELECT 'T06: Complete with valid evidence' AS Test_Case,
  IF(v_errno=0 AND EXISTS(
   SELECT 1 FROM DIEM_DUNG WHERE DH_Ma_Don_Hang=106 AND So_Thu_Tu=2
   AND Trang_Thai_Thuc_Hien='HOAN_THANH'
  ) AND EXISTS(SELECT 1 FROM BANG_CHUNG_GIAO_HANG WHERE Ma_Bang_Chung=399
   AND Ma_Don_Hang_EPOD=106 AND So_Thu_Tu_EPOD=2),'PASS','FAIL') AS Result,
  v_errno AS Error_Code,v_msg AS Error_Message;
 ROLLBACK TO SAVEPOINT sp_case;
 RELEASE SAVEPOINT sp_case;
 ROLLBACK;
END$$
DELIMITER ;
CALL sp_TestEPOD();
DROP PROCEDURE sp_TestEPOD;
