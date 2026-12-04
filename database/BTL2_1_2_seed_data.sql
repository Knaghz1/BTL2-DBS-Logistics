-- BTL2 / 1.2 - Dữ liệu mẫu. Chạy sau BTL2_1_1_constraints và BTL2_2_1_CHUYEN_XE_MySQL.
-- Cân nặng: kg
-- Độ dài: metres
-- Thể tích: m3;
-- Hệ quy chiếu tọa độ địa lý: POINT SRID 4326.
-- Có một routine tạm thời rollback toàn bộ khi gặp lỗi.

USE LOGISTICS_DB;
SET NAMES utf8mb4;
DROP PROCEDURE IF EXISTS sp_seedData;
DELIMITER $$
CREATE PROCEDURE sp_seedData()
BEGIN
	DECLARE EXIT HANDLER FOR SQLEXCEPTION
	BEGIN
		ROLLBACK;
		RESIGNAL;
	END;
	START TRANSACTION;
INSERT INTO NGUOI_DUNG (Ma_Nguoi_Dung, Ho_Ten, So_Dien_Thoai, Email, Mat_Khau, Trang_Thai_TK, Thoi_Diem_Tao) VALUES
(1,'Nguyễn Minh An','0900000001','demo1@example.invalid','DEMO_HASH_NOT_FOR_LOGIN','HOAT_DONG','2026-10-01 08:00:00'),
(2,'Trần Hoàng Bình','0900000002','demo2@example.invalid','DEMO_HASH_NOT_FOR_LOGIN','HOAT_DONG','2026-10-01 08:00:00'),
(3,'Lê Hải Châu','0900000003','demo3@example.invalid','DEMO_HASH_NOT_FOR_LOGIN','HOAT_DONG','2026-10-01 08:00:00'),
(4,'Phạm Đức Dũng','0900000004','demo4@example.invalid','DEMO_HASH_NOT_FOR_LOGIN','HOAT_DONG','2026-10-01 08:00:00'),
(5,'Võ Thanh Hà','0900000005','demo5@example.invalid','DEMO_HASH_NOT_FOR_LOGIN','HOAT_DONG','2026-10-01 08:00:00'),
(6,'Đỗ Minh Khang','0900000006','demo6@example.invalid','DEMO_HASH_NOT_FOR_LOGIN','HOAT_DONG','2026-10-01 08:00:00'),
(7,'Bùi Ngọc Linh','0900000007','demo7@example.invalid','DEMO_HASH_NOT_FOR_LOGIN','HOAT_DONG','2026-10-01 08:00:00'),
(8,'Nguyễn Hải Nam','0900000008','demo8@example.invalid','DEMO_HASH_NOT_FOR_LOGIN','HOAT_DONG','2026-10-01 08:00:00'),
(9,'Trần Thu Phương','0900000009','demo9@example.invalid','DEMO_HASH_NOT_FOR_LOGIN','HOAT_DONG','2026-10-01 08:00:00'),
(10,'Lê Hoàng Quân','0900000010','demo10@example.invalid','DEMO_HASH_NOT_FOR_LOGIN','HOAT_DONG','2026-10-01 08:00:00'),
(11,'Phạm Thanh Sơn','0900000011','demo11@example.invalid','DEMO_HASH_NOT_FOR_LOGIN','HOAT_DONG','2026-10-01 08:00:00'),
(12,'Võ Minh Thư','0900000012','demo12@example.invalid','DEMO_HASH_NOT_FOR_LOGIN','HOAT_DONG','2026-10-01 08:00:00'),
(13,'Đỗ Gia Uy','0900000013','demo13@example.invalid','DEMO_HASH_NOT_FOR_LOGIN','HOAT_DONG','2026-10-01 08:00:00'),
(14,'Bùi Quốc Vinh','0900000014','demo14@example.invalid','DEMO_HASH_NOT_FOR_LOGIN','HOAT_DONG','2026-10-01 08:00:00'),
(15,'Nguyễn Khánh Yến','0900000015','demo15@example.invalid','DEMO_HASH_NOT_FOR_LOGIN','HOAT_DONG','2026-10-01 08:00:00');

INSERT INTO TAI_XE (Ma_Nguoi_Dung, Trang_Thai_HD, GPLX_Ho_Ten, So_GPLX, GPLX_Ngay_Sinh, CCCD_Ho_Ten, So_CCCD, CCCD_Ngay_Sinh) VALUES
(1,'HOAT_DONG','Nguyễn Minh An','DEMOGPLX0001','1995-05-15','Nguyễn Minh An','000000000001','1995-05-15'),
(2,'HOAT_DONG','Trần Hoàng Bình','DEMOGPLX0002','1995-05-15','Trần Hoàng Bình','000000000002','1995-05-15'),
(3,'HOAT_DONG','Lê Hải Châu','DEMOGPLX0003','1995-05-15','Lê Hải Châu','000000000003','1995-05-15'),
(4,'HOAT_DONG','Phạm Đức Dũng','DEMOGPLX0004','1995-05-15','Phạm Đức Dũng','000000000004','1995-05-15'),
(5,'HOAT_DONG','Võ Thanh Hà','DEMOGPLX0005','1995-05-15','Võ Thanh Hà','000000000005','1995-05-15');

INSERT INTO KHACH_HANG (Ma_Nguoi_Dung, Diem_Tich_Luy) VALUES
(6,20),
(7,40),
(8,60),
(9,80),
(10,100);

INSERT INTO BUU_CUC (Ma_Buu_Cuc, Ten_Buu_Cuc, Trang_Thai_Hoat_Dong, Dia_Chi, Ma_Buu_Cuc_Cap_Tren, Ma_Truong_Buu_Cuc) VALUES
(1,'Kho trung chuyển TP.HCM','HOAT_DONG','Đường mẫu 1, TP.HCM',NULL,NULL),
(2,'Bưu cục Thủ Đức','HOAT_DONG','Đường mẫu 2, TP.HCM',1,NULL),
(3,'Bưu cục Biên Hòa','HOAT_DONG','Đường mẫu 3, Đồng Nai',1,NULL),
(4,'Bưu cục Vũng Tàu','HOAT_DONG','Đường mẫu 4, Bà Rịa - Vũng Tàu',1,NULL),
(5,'Bưu cục Phan Thiết','HOAT_DONG','Đường mẫu 5, Bình Thuận',1,NULL);

INSERT INTO NHAN_VIEN (Ma_Nguoi_Dung, Chuc_vu, Luong, Vai_Tro, Ma_Buu_Cuc_Cong_Tac) VALUES
(11,'Trưởng bưu cục',12000000,'NHAN_VIEN_BUU_CUC',1),
(12,'Trưởng bưu cục',12500000,'NHAN_VIEN_BUU_CUC',2),
(13,'Trưởng bưu cục',13000000,'NHAN_VIEN_BUU_CUC',3),
(14,'Trưởng bưu cục',13500000,'NHAN_VIEN_BUU_CUC',4),
(15,'Trưởng bưu cục',14000000,'NHAN_VIEN_BUU_CUC',5);

UPDATE BUU_CUC SET Ma_Truong_Buu_Cuc=11 WHERE Ma_Buu_Cuc=1;
UPDATE BUU_CUC SET Ma_Truong_Buu_Cuc=12 WHERE Ma_Buu_Cuc=2;
UPDATE BUU_CUC SET Ma_Truong_Buu_Cuc=13 WHERE Ma_Buu_Cuc=3;
UPDATE BUU_CUC SET Ma_Truong_Buu_Cuc=14 WHERE Ma_Buu_Cuc=4;
UPDATE BUU_CUC SET Ma_Truong_Buu_Cuc=15 WHERE Ma_Buu_Cuc=5;
INSERT INTO PHUONG_TIEN (Bien_So_Xe, Loai_Phuong_Tien, Tai_Trong, Chieu_Dai, Chieu_Rong, Chieu_Cao, Ma_Tai_Xe_Dieu_Khien) VALUES
('51C-10001','XE_TAI',1500,3.00,1.70,1.80,1),
('60C-10002','XE_TAI',1500,3.00,1.70,1.80,2),
('72C-10003','XE_TAI',1500,3.00,1.70,1.80,3),
('86C-10004','XE_TAI',1500,3.00,1.70,1.80,4),
('51D-10005','XE_VAN',800,1.80,1.20,1.20,5),
('59A1-10006','XE_MAY',40,0.50,0.40,0.40,5);

INSERT INTO DICH_VU_VAN_CHUYEN (Ma_Dich_Vu, Ten_Dich_Vu, Bang_Gia) VALUES
(1,'Chuyển phát liên tỉnh tiêu chuẩn',50000),
(2,'Chuyển phát liên tỉnh nhanh',85000),
(3,'Giao nội thành tức thời',30000),
(4,'Giao nội thành nhiều điểm',45000),
(5,'Giao liên tỉnh hàng cồng kềnh',120000);

INSERT INTO VOUCHER (Ma_Voucher, Hinh_Thuc_Giam, Gia_Tri_Giam, Thoi_Gian_Bat_Dau, Thoi_Gian_Ket_Thuc, Gia_Tri_Don_Toi_Thieu, Gioi_Han_Luot_Dung) VALUES
('GIAM01','CO_DINH',5000,'2026-10-01 00:00:00','2026-12-31 23:59:59',30000,1),
('GIAM02','CO_DINH',10000,'2026-10-01 00:00:00','2026-12-31 23:59:59',30000,20),
('GIAM03','CO_DINH',15000,'2026-10-01 00:00:00','2026-12-31 23:59:59',30000,20),
('GIAM04','CO_DINH',20000,'2026-10-01 00:00:00','2026-12-31 23:59:59',30000,20),
('GIAM05','CO_DINH',25000,'2026-10-01 00:00:00','2026-12-31 23:59:59',30000,20);

INSERT INTO CHUYEN_XE (Ma_Chuyen, Trang_Thai_Chuyen, Thoi_Gian_Thuc_Te, Thoi_Gian_Du_Kien, Ma_Buu_Cuc_Xuat_Phat, Ma_Buu_Cuc_Den_Dich, Bien_So_Xe_Su_Dung, Ma_Tai_Xe_Phan_Cong) VALUES
(1,'DA_DEN','2026-11-02 08:10:00','2026-11-02 08:00:00',1,2,'51C-10001',1),
(2,'DA_DEN','2026-11-03 08:10:00','2026-11-03 08:00:00',2,3,'60C-10002',2),
(3,'DA_DEN','2026-11-04 08:10:00','2026-11-04 08:00:00',3,4,'72C-10003',3),
(4,'DA_DEN','2026-11-05 08:10:00','2026-11-05 08:00:00',4,5,'86C-10004',4),
(5,'DA_DEN','2026-11-06 08:10:00','2026-11-06 08:00:00',5,1,'51D-10005',5);

INSERT INTO CHUYEN_XE (Ma_Chuyen, Trang_Thai_Chuyen, Thoi_Gian_Thuc_Te, Thoi_Gian_Du_Kien, Ma_Buu_Cuc_Xuat_Phat, Ma_Buu_Cuc_Den_Dich, Bien_So_Xe_Su_Dung, Ma_Tai_Xe_Phan_Cong) VALUES
(6,'CHO_XUAT_PHAT',NULL,DATE_ADD(NOW(6), INTERVAL 1 DAY),1,2,'51C-10001',1),
(7,'CHO_XUAT_PHAT',NULL,DATE_ADD(NOW(6), INTERVAL 2 DAY),1,3,'60C-10002',2),
(8,'CHO_XUAT_PHAT',NULL,DATE_ADD(NOW(6), INTERVAL 3 DAY),1,4,'72C-10003',3),
(10,'DA_HUY',NULL,DATE_ADD(NOW(6), INTERVAL 4 DAY),1,5,'86C-10004',4);

INSERT INTO DON_HANG (Ma_Don_Hang, Trang_Thai_Hien_Tai, Thoi_Diem_Tao, Tien_Thu_Ho_COD, Tien_COD_Thuc_Thu, Tong_Cuoc_Phi, Ma_Tai_Xe_Giao, Ma_Khach_Hang, Ma_Dich_Vu_Thuoc, Ma_Phieu_Doi_Soat, Ma_Phien_Doi_Soat_KH) VALUES
(101,'NHAP','2026-11-01 07:00:00',200000,0,60000,1,6,1,NULL,NULL),
(102,'NHAP','2026-11-02 07:00:00',350000,0,90000,2,7,2,NULL,NULL),
(103,'NHAP','2026-11-03 07:00:00',500000,0,100000,3,8,1,NULL,NULL),
(104,'NHAP','2026-11-04 07:00:00',450000,0,75000,4,9,2,NULL,NULL),
(105,'NHAP','2026-11-05 07:00:00',600000,0,140000,5,10,5,NULL,NULL),
(106,'NHAP','2026-11-06 07:00:00',0,0,50000,1,6,4,NULL,NULL),
(107,'NHAP','2026-11-07 07:00:00',0,0,60000,1,6,3,NULL,NULL);

INSERT INTO DIEM_DUNG (DH_Ma_Don_Hang, So_Thu_Tu, Loai_Diem, Dia_Chi_Chi_Tiet, Toa_Do_Dia_Ly, Ten_Lien_He, SDT_Lien_He, Trang_Thai_Thuc_Hien) VALUES
(101,1,'LAY_HANG','Đường mẫu 1, TP.HCM',ST_GeomFromText('POINT(106.6600 10.7600)', 4326, 'axis-order=long-lat'),'Liên hệ mẫu 1-1','0910000101','CHO');

INSERT INTO DIEM_DUNG (DH_Ma_Don_Hang, So_Thu_Tu, Loai_Diem, Dia_Chi_Chi_Tiet, Toa_Do_Dia_Ly, Ten_Lien_He, SDT_Lien_He, Trang_Thai_Thuc_Hien) VALUES
(101,2,'GIAO_HANG','Đường mẫu 2, TP.HCM',ST_GeomFromText('POINT(106.6700 10.7600)', 4326, 'axis-order=long-lat'),'Liên hệ mẫu 1-2','0910000102','CHO');

INSERT INTO DIEM_DUNG (DH_Ma_Don_Hang, So_Thu_Tu, Loai_Diem, Dia_Chi_Chi_Tiet, Toa_Do_Dia_Ly, Ten_Lien_He, SDT_Lien_He, Trang_Thai_Thuc_Hien) VALUES
(102,1,'LAY_HANG','Đường mẫu 2, TP.HCM',ST_GeomFromText('POINT(106.6600 10.7700)', 4326, 'axis-order=long-lat'),'Liên hệ mẫu 2-1','0910000201','CHO');

INSERT INTO DIEM_DUNG (DH_Ma_Don_Hang, So_Thu_Tu, Loai_Diem, Dia_Chi_Chi_Tiet, Toa_Do_Dia_Ly, Ten_Lien_He, SDT_Lien_He, Trang_Thai_Thuc_Hien) VALUES
(102,2,'GIAO_HANG','Đường mẫu 3, Đồng Nai',ST_GeomFromText('POINT(106.6700 10.7700)', 4326, 'axis-order=long-lat'),'Liên hệ mẫu 2-2','0910000202','CHO');

INSERT INTO DIEM_DUNG (DH_Ma_Don_Hang, So_Thu_Tu, Loai_Diem, Dia_Chi_Chi_Tiet, Toa_Do_Dia_Ly, Ten_Lien_He, SDT_Lien_He, Trang_Thai_Thuc_Hien) VALUES
(103,1,'LAY_HANG','Đường mẫu 3, Đồng Nai',ST_GeomFromText('POINT(106.6600 10.7800)', 4326, 'axis-order=long-lat'),'Liên hệ mẫu 3-1','0910000301','CHO');

INSERT INTO DIEM_DUNG (DH_Ma_Don_Hang, So_Thu_Tu, Loai_Diem, Dia_Chi_Chi_Tiet, Toa_Do_Dia_Ly, Ten_Lien_He, SDT_Lien_He, Trang_Thai_Thuc_Hien) VALUES
(103,2,'GIAO_HANG','Đường mẫu 4, Bà Rịa - Vũng Tàu',ST_GeomFromText('POINT(106.6700 10.7800)', 4326, 'axis-order=long-lat'),'Liên hệ mẫu 3-2','0910000302','CHO');

INSERT INTO DIEM_DUNG (DH_Ma_Don_Hang, So_Thu_Tu, Loai_Diem, Dia_Chi_Chi_Tiet, Toa_Do_Dia_Ly, Ten_Lien_He, SDT_Lien_He, Trang_Thai_Thuc_Hien) VALUES
(104,1,'LAY_HANG','Đường mẫu 4, Bà Rịa - Vũng Tàu',ST_GeomFromText('POINT(106.6600 10.7900)', 4326, 'axis-order=long-lat'),'Liên hệ mẫu 4-1','0910000401','CHO');

INSERT INTO DIEM_DUNG (DH_Ma_Don_Hang, So_Thu_Tu, Loai_Diem, Dia_Chi_Chi_Tiet, Toa_Do_Dia_Ly, Ten_Lien_He, SDT_Lien_He, Trang_Thai_Thuc_Hien) VALUES
(104,2,'GIAO_HANG','Đường mẫu 5, Bình Thuận',ST_GeomFromText('POINT(106.6700 10.7900)', 4326, 'axis-order=long-lat'),'Liên hệ mẫu 4-2','0910000402','CHO');

INSERT INTO DIEM_DUNG (DH_Ma_Don_Hang, So_Thu_Tu, Loai_Diem, Dia_Chi_Chi_Tiet, Toa_Do_Dia_Ly, Ten_Lien_He, SDT_Lien_He, Trang_Thai_Thuc_Hien) VALUES
(105,1,'LAY_HANG','Đường mẫu 5, Bình Thuận',ST_GeomFromText('POINT(106.6600 10.8000)', 4326, 'axis-order=long-lat'),'Liên hệ mẫu 5-1','0910000501','CHO');

INSERT INTO DIEM_DUNG (DH_Ma_Don_Hang, So_Thu_Tu, Loai_Diem, Dia_Chi_Chi_Tiet, Toa_Do_Dia_Ly, Ten_Lien_He, SDT_Lien_He, Trang_Thai_Thuc_Hien) VALUES
(105,2,'GIAO_HANG','Đường mẫu 1, TP.HCM',ST_GeomFromText('POINT(106.6700 10.8000)', 4326, 'axis-order=long-lat'),'Liên hệ mẫu 5-2','0910000502','CHO');

INSERT INTO DIEM_DUNG (DH_Ma_Don_Hang, So_Thu_Tu, Loai_Diem, Dia_Chi_Chi_Tiet, Toa_Do_Dia_Ly, Ten_Lien_He, SDT_Lien_He, Trang_Thai_Thuc_Hien) VALUES
(106,1,'LAY_HANG','Đường mẫu 1, TP.HCM',ST_GeomFromText('POINT(106.6600 10.8100)', 4326, 'axis-order=long-lat'),'Liên hệ mẫu 6-1','0910000601','CHO');

INSERT INTO DIEM_DUNG (DH_Ma_Don_Hang, So_Thu_Tu, Loai_Diem, Dia_Chi_Chi_Tiet, Toa_Do_Dia_Ly, Ten_Lien_He, SDT_Lien_He, Trang_Thai_Thuc_Hien) VALUES
(106,2,'GIAO_HANG','Đường mẫu 2, TP.HCM',ST_GeomFromText('POINT(106.6700 10.8100)', 4326, 'axis-order=long-lat'),'Liên hệ mẫu 6-2','0910000602','CHO');

INSERT INTO DIEM_DUNG (DH_Ma_Don_Hang, So_Thu_Tu, Loai_Diem, Dia_Chi_Chi_Tiet, Toa_Do_Dia_Ly, Ten_Lien_He, SDT_Lien_He, Trang_Thai_Thuc_Hien) VALUES
(106,3,'GIAO_HANG','Đường mẫu 3, TP.HCM',ST_GeomFromText('POINT(106.6800 10.8100)', 4326, 'axis-order=long-lat'),'Liên hệ mẫu 6-3','0910000603','CHO');

INSERT INTO DIEM_DUNG (DH_Ma_Don_Hang, So_Thu_Tu, Loai_Diem, Dia_Chi_Chi_Tiet, Toa_Do_Dia_Ly, Ten_Lien_He, SDT_Lien_He, Trang_Thai_Thuc_Hien) VALUES
(107,1,'LAY_HANG','Đường mẫu 2, TP.HCM',ST_GeomFromText('POINT(106.6600 10.8200)', 4326, 'axis-order=long-lat'),'Liên hệ mẫu 7-1','0910000701','CHO');

INSERT INTO DIEM_DUNG (DH_Ma_Don_Hang, So_Thu_Tu, Loai_Diem, Dia_Chi_Chi_Tiet, Toa_Do_Dia_Ly, Ten_Lien_He, SDT_Lien_He, Trang_Thai_Thuc_Hien) VALUES
(107,2,'GIAO_HANG','Đường mẫu 3, Đồng Nai',ST_GeomFromText('POINT(106.6700 10.8200)', 4326, 'axis-order=long-lat'),'Liên hệ mẫu 7-2','0910000702','CHO');

INSERT INTO KIEN_HANG (Ma_Kien_Hang, Khoi_Luong, Kich_Thuoc_Quy_Doi, Loai_Mat_Hang, Ma_Don_Kien_Hang, So_Thu_Tu_Lay, So_Thu_Tu_Giao) VALUES
(201,2,0.005000,'Hàng đóng hộp',101,1,2),
(202,4,0.010000,'Hàng đóng hộp',102,1,2),
(203,6,0.015000,'Hàng đóng hộp',103,1,2),
(204,8,0.020000,'Hàng đóng hộp',104,1,2),
(205,10,0.025000,'Hàng đóng hộp',105,1,2),
(206,12,0.030000,'Hàng đóng hộp',106,1,2),
(207,14,0.035000,'Hàng đóng hộp',107,1,2),
(208,3,0.012000,'Sách',106,1,3);

INSERT INTO VAN_CHUYEN_TREN (Ma_Chuyen, Ma_Don_Hang, Thu_Tu_Chang) VALUES
(1,101,1),
(2,102,1),
(3,103,1),
(4,104,1),
(5,105,1);

INSERT INTO DON_HANG (Ma_Don_Hang, Trang_Thai_Hien_Tai, Thoi_Diem_Tao, Tien_Thu_Ho_COD, Tien_COD_Thuc_Thu, Tong_Cuoc_Phi, Ma_Tai_Xe_Giao, Ma_Khach_Hang, Ma_Dich_Vu_Thuoc, Ma_Phieu_Doi_Soat, Ma_Phien_Doi_Soat_KH) VALUES
(108,'NHAP',NOW(6),0,0,80000,NULL,7,1,NULL,NULL);
INSERT INTO DIEM_DUNG (DH_Ma_Don_Hang, So_Thu_Tu, Loai_Diem, Dia_Chi_Chi_Tiet, Toa_Do_Dia_Ly, Ten_Lien_He, SDT_Lien_He, Trang_Thai_Thuc_Hien) VALUES
(108,1,'LAY_HANG','Kho trung chuyển TP.HCM',ST_GeomFromText('POINT(106.66 10.76)', 4326, 'axis-order=long-lat'),'Liên hệ mẫu 8-1','0910000801','CHO'),
(108,2,'GIAO_HANG','Bưu cục Vũng Tàu',ST_GeomFromText('POINT(107.08 10.35)', 4326, 'axis-order=long-lat'),'Liên hệ mẫu 8-2','0910000802','CHO');
INSERT INTO KIEN_HANG (Ma_Kien_Hang, Khoi_Luong, Kich_Thuoc_Quy_Doi, Loai_Mat_Hang, Ma_Don_Kien_Hang, So_Thu_Tu_Lay, So_Thu_Tu_Giao) VALUES
(209,5,0.025000,'Hàng đóng hộp',108,1,2);
INSERT INTO VAN_CHUYEN_TREN (Ma_Chuyen, Ma_Don_Hang, Thu_Tu_Chang) VALUES
(8,108,1);
UPDATE DON_HANG SET Trang_Thai_Hien_Tai='CHO_TIEP_NHAN' WHERE Ma_Don_Hang=108;

INSERT INTO AP_DUNG (Ma_Voucher, Ma_Khach_Hang, Ma_Don_Hang, Gia_Tri_Giam_Thuc_Te) VALUES
('GIAM01',6,101,5000),
('GIAM02',7,102,10000),
('GIAM03',8,103,15000),
('GIAM04',9,104,20000),
('GIAM05',10,105,25000);

-- Mô phỏng quy trình giao 5 đơn hoàn tất, còn 106 là đơn đang giao.
UPDATE DON_HANG SET Trang_Thai_Hien_Tai='CHO_TIEP_NHAN' WHERE Ma_Don_Hang=101;
UPDATE DON_HANG SET Trang_Thai_Hien_Tai='DA_PHAN_CONG' WHERE Ma_Don_Hang=101;
UPDATE DIEM_DUNG SET Trang_Thai_Thuc_Hien='HOAN_THANH' WHERE DH_Ma_Don_Hang=101 AND So_Thu_Tu=1;
UPDATE DON_HANG SET Trang_Thai_Hien_Tai='DA_LAY_HANG' WHERE Ma_Don_Hang=101;
UPDATE DON_HANG SET Trang_Thai_Hien_Tai='DANG_TRUNG_CHUYEN' WHERE Ma_Don_Hang=101;
UPDATE DON_HANG SET Trang_Thai_Hien_Tai='DANG_GIAO' WHERE Ma_Don_Hang=101;
INSERT INTO BANG_CHUNG_GIAO_HANG (Ma_Bang_Chung, Hinh_Anh, Chu_Ky, Toa_Do_GPS, Thoi_Diem_Xac_Nhan, Ma_Don_Hang_EPOD, So_Thu_Tu_EPOD) VALUES
(301,'demo/epod_101_2.jpg',NULL,ST_GeomFromText('POINT(106.6700 10.7600)', 4326, 'axis-order=long-lat'),'2026-11-02 15:00:00',101,2);
UPDATE DIEM_DUNG SET Trang_Thai_Thuc_Hien='HOAN_THANH' WHERE DH_Ma_Don_Hang=101 AND So_Thu_Tu=2;
UPDATE DON_HANG SET Trang_Thai_Hien_Tai='HOAN_THANH',Tien_COD_Thuc_Thu=Tien_Thu_Ho_COD WHERE Ma_Don_Hang=101;
UPDATE DON_HANG SET Trang_Thai_Hien_Tai='CHO_TIEP_NHAN' WHERE Ma_Don_Hang=102;
UPDATE DON_HANG SET Trang_Thai_Hien_Tai='DA_PHAN_CONG' WHERE Ma_Don_Hang=102;
UPDATE DIEM_DUNG SET Trang_Thai_Thuc_Hien='HOAN_THANH' WHERE DH_Ma_Don_Hang=102 AND So_Thu_Tu=1;
UPDATE DON_HANG SET Trang_Thai_Hien_Tai='DA_LAY_HANG' WHERE Ma_Don_Hang=102;
UPDATE DON_HANG SET Trang_Thai_Hien_Tai='DANG_TRUNG_CHUYEN' WHERE Ma_Don_Hang=102;
UPDATE DON_HANG SET Trang_Thai_Hien_Tai='DANG_GIAO' WHERE Ma_Don_Hang=102;
INSERT INTO BANG_CHUNG_GIAO_HANG (Ma_Bang_Chung, Hinh_Anh, Chu_Ky, Toa_Do_GPS, Thoi_Diem_Xac_Nhan, Ma_Don_Hang_EPOD, So_Thu_Tu_EPOD) VALUES
(302,'demo/epod_102_2.jpg',NULL,ST_GeomFromText('POINT(106.6700 10.7700)', 4326, 'axis-order=long-lat'),'2026-11-03 15:00:00',102,2);
UPDATE DIEM_DUNG SET Trang_Thai_Thuc_Hien='HOAN_THANH' WHERE DH_Ma_Don_Hang=102 AND So_Thu_Tu=2;
UPDATE DON_HANG SET Trang_Thai_Hien_Tai='HOAN_THANH',Tien_COD_Thuc_Thu=Tien_Thu_Ho_COD WHERE Ma_Don_Hang=102;
UPDATE DON_HANG SET Trang_Thai_Hien_Tai='CHO_TIEP_NHAN' WHERE Ma_Don_Hang=103;
UPDATE DON_HANG SET Trang_Thai_Hien_Tai='DA_PHAN_CONG' WHERE Ma_Don_Hang=103;
UPDATE DIEM_DUNG SET Trang_Thai_Thuc_Hien='HOAN_THANH' WHERE DH_Ma_Don_Hang=103 AND So_Thu_Tu=1;
UPDATE DON_HANG SET Trang_Thai_Hien_Tai='DA_LAY_HANG' WHERE Ma_Don_Hang=103;
UPDATE DON_HANG SET Trang_Thai_Hien_Tai='DANG_TRUNG_CHUYEN' WHERE Ma_Don_Hang=103;
UPDATE DON_HANG SET Trang_Thai_Hien_Tai='DANG_GIAO' WHERE Ma_Don_Hang=103;
INSERT INTO BANG_CHUNG_GIAO_HANG (Ma_Bang_Chung, Hinh_Anh, Chu_Ky, Toa_Do_GPS, Thoi_Diem_Xac_Nhan, Ma_Don_Hang_EPOD, So_Thu_Tu_EPOD) VALUES
(303,'demo/epod_103_2.jpg',NULL,ST_GeomFromText('POINT(106.6700 10.7800)', 4326, 'axis-order=long-lat'),'2026-11-04 15:00:00',103,2);
UPDATE DIEM_DUNG SET Trang_Thai_Thuc_Hien='HOAN_THANH' WHERE DH_Ma_Don_Hang=103 AND So_Thu_Tu=2;
UPDATE DON_HANG SET Trang_Thai_Hien_Tai='HOAN_THANH',Tien_COD_Thuc_Thu=Tien_Thu_Ho_COD WHERE Ma_Don_Hang=103;
UPDATE DON_HANG SET Trang_Thai_Hien_Tai='CHO_TIEP_NHAN' WHERE Ma_Don_Hang=104;
UPDATE DON_HANG SET Trang_Thai_Hien_Tai='DA_PHAN_CONG' WHERE Ma_Don_Hang=104;
UPDATE DIEM_DUNG SET Trang_Thai_Thuc_Hien='HOAN_THANH' WHERE DH_Ma_Don_Hang=104 AND So_Thu_Tu=1;
UPDATE DON_HANG SET Trang_Thai_Hien_Tai='DA_LAY_HANG' WHERE Ma_Don_Hang=104;
UPDATE DON_HANG SET Trang_Thai_Hien_Tai='DANG_TRUNG_CHUYEN' WHERE Ma_Don_Hang=104;
UPDATE DON_HANG SET Trang_Thai_Hien_Tai='DANG_GIAO' WHERE Ma_Don_Hang=104;
INSERT INTO BANG_CHUNG_GIAO_HANG (Ma_Bang_Chung, Hinh_Anh, Chu_Ky, Toa_Do_GPS, Thoi_Diem_Xac_Nhan, Ma_Don_Hang_EPOD, So_Thu_Tu_EPOD) VALUES
(304,'demo/epod_104_2.jpg',NULL,ST_GeomFromText('POINT(106.6700 10.7900)', 4326, 'axis-order=long-lat'),'2026-11-05 15:00:00',104,2);
UPDATE DIEM_DUNG SET Trang_Thai_Thuc_Hien='HOAN_THANH' WHERE DH_Ma_Don_Hang=104 AND So_Thu_Tu=2;
UPDATE DON_HANG SET Trang_Thai_Hien_Tai='HOAN_THANH',Tien_COD_Thuc_Thu=Tien_Thu_Ho_COD WHERE Ma_Don_Hang=104;
UPDATE DON_HANG SET Trang_Thai_Hien_Tai='CHO_TIEP_NHAN' WHERE Ma_Don_Hang=105;
UPDATE DON_HANG SET Trang_Thai_Hien_Tai='DA_PHAN_CONG' WHERE Ma_Don_Hang=105;
UPDATE DIEM_DUNG SET Trang_Thai_Thuc_Hien='HOAN_THANH' WHERE DH_Ma_Don_Hang=105 AND So_Thu_Tu=1;
UPDATE DON_HANG SET Trang_Thai_Hien_Tai='DA_LAY_HANG' WHERE Ma_Don_Hang=105;
UPDATE DON_HANG SET Trang_Thai_Hien_Tai='DANG_TRUNG_CHUYEN' WHERE Ma_Don_Hang=105;
UPDATE DON_HANG SET Trang_Thai_Hien_Tai='DANG_GIAO' WHERE Ma_Don_Hang=105;
INSERT INTO BANG_CHUNG_GIAO_HANG (Ma_Bang_Chung, Hinh_Anh, Chu_Ky, Toa_Do_GPS, Thoi_Diem_Xac_Nhan, Ma_Don_Hang_EPOD, So_Thu_Tu_EPOD) VALUES
(305,'demo/epod_105_2.jpg',NULL,ST_GeomFromText('POINT(106.6700 10.8000)', 4326, 'axis-order=long-lat'),'2026-11-06 15:00:00',105,2);
UPDATE DIEM_DUNG SET Trang_Thai_Thuc_Hien='HOAN_THANH' WHERE DH_Ma_Don_Hang=105 AND So_Thu_Tu=2;
UPDATE DON_HANG SET Trang_Thai_Hien_Tai='HOAN_THANH',Tien_COD_Thuc_Thu=Tien_Thu_Ho_COD WHERE Ma_Don_Hang=105;
UPDATE DON_HANG SET Trang_Thai_Hien_Tai='CHO_TIEP_NHAN' WHERE Ma_Don_Hang=106;
UPDATE DON_HANG SET Trang_Thai_Hien_Tai='DA_PHAN_CONG' WHERE Ma_Don_Hang=106;
UPDATE DIEM_DUNG SET Trang_Thai_Thuc_Hien='HOAN_THANH' WHERE DH_Ma_Don_Hang=106 AND So_Thu_Tu=1;
UPDATE DON_HANG SET Trang_Thai_Hien_Tai='DA_LAY_HANG' WHERE Ma_Don_Hang=106;
UPDATE DON_HANG SET Trang_Thai_Hien_Tai='DANG_GIAO' WHERE Ma_Don_Hang=106;

INSERT INTO CHUYEN_XE (Ma_Chuyen, Trang_Thai_Chuyen, Thoi_Gian_Thuc_Te, Thoi_Gian_Du_Kien, Ma_Buu_Cuc_Xuat_Phat, Ma_Buu_Cuc_Den_Dich, Bien_So_Xe_Su_Dung, Ma_Tai_Xe_Phan_Cong) VALUES
(9,'DANG_CHAY',DATE_SUB(NOW(6), INTERVAL 30 MINUTE),DATE_SUB(NOW(6), INTERVAL 1 HOUR),1,3,'60C-10002',2);

INSERT INTO DANH_GIA (Ma_Danh_Gia, Noi_Dung_Binh_Luan, Thoi_Diem_Danh_Gia, So_Sao, Ma_Don_Hang, Ma_Khach_Hang_Viet) VALUES
(401,'Giao hàng đúng hẹn','2026-11-03 09:00:00',5,101,6),
(402,'Giao hàng đúng hẹn','2026-11-04 09:00:00',4,102,7),
(403,'Giao hàng đúng hẹn','2026-11-05 09:00:00',5,103,8),
(404,'Giao hàng đúng hẹn','2026-11-06 09:00:00',4,104,9),
(405,'Giao hàng đúng hẹn','2026-11-07 09:00:00',5,105,10);

INSERT INTO TAI_KHOAN_KE_TOAN (Ma_Tai_Khoan, Ten_Tai_Khoan, Loai_Tai_Khoan) VALUES
(1,'Tiền mặt bưu cục','TAI_SAN'),
(2,'COD tài xế đang giữ','TAI_SAN'),
(3,'COD phải trả khách hàng','NO_PHAI_TRA'),
(4,'Tiền gửi ngân hàng','TAI_SAN'),
(5,'Doanh thu vận chuyển','DOANH_THU');

INSERT INTO SO_CAI_GIAO_DICH (Ma_Giao_Dich, Thoi_Diem_Phat_Sinh, Trang_Thai_Xu_Ly, Loai_Nghiep_Vu, So_Tien) VALUES
(501,'2026-11-10 08:00:00','NHAP','BAN_GIAO_COD',200000),
(601,'2026-11-10 08:00:00','NHAP','DOI_SOAT_KH',145000),
(502,'2026-11-10 08:00:00','NHAP','BAN_GIAO_COD',350000),
(602,'2026-11-10 08:00:00','NHAP','DOI_SOAT_KH',270000),
(503,'2026-11-10 08:00:00','NHAP','BAN_GIAO_COD',500000),
(603,'2026-11-10 08:00:00','NHAP','DOI_SOAT_KH',415000),
(504,'2026-11-10 08:00:00','NHAP','BAN_GIAO_COD',450000),
(604,'2026-11-10 08:00:00','NHAP','DOI_SOAT_KH',395000),
(505,'2026-11-10 08:00:00','NHAP','BAN_GIAO_COD',600000),
(605,'2026-11-10 08:00:00','NHAP','DOI_SOAT_KH',485000);

INSERT INTO BUT_TOAN (Ma_Giao_Dich, So_Thu_Tu, Ma_Tai_Khoan, Loai_But_Toan, So_Tien) VALUES
(501,1,1,'NO',200000),
(501,2,2,'CO',200000),
(601,1,3,'NO',145000),
(601,2,4,'CO',145000),
(502,1,1,'NO',350000),
(502,2,2,'CO',350000),
(602,1,3,'NO',270000),
(602,2,4,'CO',270000),
(503,1,1,'NO',500000),
(503,2,2,'CO',500000),
(603,1,3,'NO',415000),
(603,2,4,'CO',415000),
(504,1,1,'NO',450000),
(504,2,2,'CO',450000),
(604,1,3,'NO',395000),
(604,2,4,'CO',395000),
(505,1,1,'NO',600000),
(505,2,2,'CO',600000),
(605,1,3,'NO',485000),
(605,2,4,'CO',485000);

INSERT INTO SO_CAI_GIAO_DICH (Ma_Giao_Dich, Thoi_Diem_Phat_Sinh, Trang_Thai_Xu_Ly, Loai_Nghiep_Vu, So_Tien) VALUES
(801,'2026-11-02 15:01:00','NHAP','THU_COD',200000),
(901,'2026-11-10 08:00:00','NHAP','THU_PHI',55000),
(802,'2026-11-03 15:01:00','NHAP','THU_COD',350000),
(902,'2026-11-10 08:00:00','NHAP','THU_PHI',80000),
(803,'2026-11-04 15:01:00','NHAP','THU_COD',500000),
(903,'2026-11-10 08:00:00','NHAP','THU_PHI',85000),
(804,'2026-11-05 15:01:00','NHAP','THU_COD',450000),
(904,'2026-11-10 08:00:00','NHAP','THU_PHI',55000),
(805,'2026-11-06 15:01:00','NHAP','THU_COD',600000),
(905,'2026-11-10 08:00:00','NHAP','THU_PHI',115000);
INSERT INTO BUT_TOAN (Ma_Giao_Dich, So_Thu_Tu, Ma_Tai_Khoan, Loai_But_Toan, So_Tien) VALUES
(801,1,2,'NO',200000),
(801,2,3,'CO',200000),
(901,1,3,'NO',55000),
(901,2,5,'CO',55000),
(802,1,2,'NO',350000),
(802,2,3,'CO',350000),
(902,1,3,'NO',80000),
(902,2,5,'CO',80000),
(803,1,2,'NO',500000),
(803,2,3,'CO',500000),
(903,1,3,'NO',85000),
(903,2,5,'CO',85000),
(804,1,2,'NO',450000),
(804,2,3,'CO',450000),
(904,1,3,'NO',55000),
(904,2,5,'CO',55000),
(805,1,2,'NO',600000),
(805,2,3,'CO',600000),
(905,1,3,'NO',115000),
(905,2,5,'CO',115000);

UPDATE SO_CAI_GIAO_DICH
SET Trang_Thai_Xu_Ly = 'DA_GHI_SO'
WHERE Ma_Giao_Dich IN (
	501,502,503,504,505,
    601,602,603,604,605,
    801,802,803,804,805,
    901,902,903,904,905
)
AND Trang_Thai_Xu_Ly = 'NHAP';

INSERT INTO PHIEU_DOI_SOAT (Ma_Phieu, Thoi_Diem_Lap, Trang_Thai_Xu_Ly, So_Tien_Thuc_Nhan, So_Tien_Can_Ban_Giao, Ma_Tai_Xe_Nop, Ma_NV_Tiep_Nhan, Ma_Giao_Dich) VALUES
(701,'2026-11-10 09:00:00','CHO_XU_LY',200000,200000,1,11,501),
(702,'2026-11-10 09:00:00','CHO_XU_LY',350000,350000,2,12,502),
(703,'2026-11-10 09:00:00','CHO_XU_LY',500000,500000,3,13,503),
(704,'2026-11-10 09:00:00','CHO_XU_LY',450000,450000,4,14,504),
(705,'2026-11-10 09:00:00','CHO_XU_LY',600000,600000,5,15,505);

INSERT INTO PHIEN_DOI_SOAT_KH (Ma_Phien, Thoi_Gian_Chuyen_Tien, Tong_Cuoc_Phi_Va_Phu_Phi, Trang_Thai_Chuyen_Khoan, Tai_Khoan_Ngan_Hang_Nhan, So_Tien_Thuc_Nhan, Tong_Tien_Cod, Ma_Khach_Hang_Nhan, Ma_Giao_Dich) VALUES
(801,NULL,55000,'CHO_CHUYEN','DEMO-BANK-001',145000,200000,6,601),
(802,NULL,80000,'CHO_CHUYEN','DEMO-BANK-002',270000,350000,7,602),
(803,NULL,85000,'CHO_CHUYEN','DEMO-BANK-003',415000,500000,8,603),
(804,NULL,55000,'CHO_CHUYEN','DEMO-BANK-004',395000,450000,9,604),
(805,NULL,115000,'CHO_CHUYEN','DEMO-BANK-005',485000,600000,10,605);

UPDATE DON_HANG SET Ma_Phieu_Doi_Soat=701, Ma_Phien_Doi_Soat_KH=801 WHERE Ma_Don_Hang=101;
UPDATE DON_HANG SET Ma_Phieu_Doi_Soat=702, Ma_Phien_Doi_Soat_KH=802 WHERE Ma_Don_Hang=102;
UPDATE DON_HANG SET Ma_Phieu_Doi_Soat=703, Ma_Phien_Doi_Soat_KH=803 WHERE Ma_Don_Hang=103;
UPDATE DON_HANG SET Ma_Phieu_Doi_Soat=704, Ma_Phien_Doi_Soat_KH=804 WHERE Ma_Don_Hang=104;
UPDATE DON_HANG SET Ma_Phieu_Doi_Soat=705, Ma_Phien_Doi_Soat_KH=805 WHERE Ma_Don_Hang=105;

UPDATE PHIEU_DOI_SOAT
SET Trang_Thai_Xu_Ly = 'DA_XAC_NHAN'
WHERE Ma_Phieu IN (701,702,703,704,705)
AND Trang_Thai_Xu_Ly = 'CHO_XU_LY';

UPDATE PHIEN_DOI_SOAT_KH
SET Trang_Thai_Chuyen_Khoan = 'THANH_CONG',
    Thoi_Gian_Chuyen_Tien = '2026-11-11 10:00:00'
WHERE Ma_Phien IN (801,802,803,804,805)
AND Trang_Thai_Chuyen_Khoan = 'CHO_CHUYEN';
	COMMIT;
END$$
DELIMITER ;
CALL sp_seedData();
DROP PROCEDURE sp_seedData;

-- Kiểm tra số lượng dòng mỗi bảng
SELECT 'NGUOI_DUNG' AS Ten_Bang, COUNT(*) AS So_Dong FROM NGUOI_DUNG
UNION ALL
SELECT 'KHACH_HANG' AS Ten_Bang, COUNT(*) AS So_Dong FROM KHACH_HANG
UNION ALL
SELECT 'TAI_XE' AS Ten_Bang, COUNT(*) AS So_Dong FROM TAI_XE
UNION ALL
SELECT 'BUU_CUC' AS Ten_Bang, COUNT(*) AS So_Dong FROM BUU_CUC
UNION ALL
SELECT 'NHAN_VIEN' AS Ten_Bang, COUNT(*) AS So_Dong FROM NHAN_VIEN
UNION ALL
SELECT 'PHUONG_TIEN' AS Ten_Bang, COUNT(*) AS So_Dong FROM PHUONG_TIEN
UNION ALL
SELECT 'CHUYEN_XE' AS Ten_Bang, COUNT(*) AS So_Dong FROM CHUYEN_XE
UNION ALL
SELECT 'DICH_VU_VAN_CHUYEN' AS Ten_Bang, COUNT(*) AS So_Dong FROM DICH_VU_VAN_CHUYEN
UNION ALL
SELECT 'VOUCHER' AS Ten_Bang, COUNT(*) AS So_Dong FROM VOUCHER
UNION ALL
SELECT 'SO_CAI_GIAO_DICH' AS Ten_Bang, COUNT(*) AS So_Dong FROM SO_CAI_GIAO_DICH
UNION ALL
SELECT 'TAI_KHOAN_KE_TOAN' AS Ten_Bang, COUNT(*) AS So_Dong FROM TAI_KHOAN_KE_TOAN
UNION ALL
SELECT 'BUT_TOAN' AS Ten_Bang, COUNT(*) AS So_Dong FROM BUT_TOAN
UNION ALL
SELECT 'PHIEU_DOI_SOAT' AS Ten_Bang, COUNT(*) AS So_Dong FROM PHIEU_DOI_SOAT
UNION ALL
SELECT 'PHIEN_DOI_SOAT_KH' AS Ten_Bang, COUNT(*) AS So_Dong FROM PHIEN_DOI_SOAT_KH
UNION ALL
SELECT 'DON_HANG' AS Ten_Bang, COUNT(*) AS So_Dong FROM DON_HANG
UNION ALL
SELECT 'VAN_CHUYEN_TREN' AS Ten_Bang, COUNT(*) AS So_Dong FROM VAN_CHUYEN_TREN
UNION ALL
SELECT 'AP_DUNG' AS Ten_Bang, COUNT(*) AS So_Dong FROM AP_DUNG
UNION ALL
SELECT 'LICH_SU_DON_HANG' AS Ten_Bang, COUNT(*) AS So_Dong FROM LICH_SU_DON_HANG
UNION ALL
SELECT 'DIEM_DUNG' AS Ten_Bang, COUNT(*) AS So_Dong FROM DIEM_DUNG
UNION ALL
SELECT 'BANG_CHUNG_GIAO_HANG' AS Ten_Bang, COUNT(*) AS So_Dong FROM BANG_CHUNG_GIAO_HANG
UNION ALL
SELECT 'KIEN_HANG' AS Ten_Bang, COUNT(*) AS So_Dong FROM KIEN_HANG
UNION ALL
SELECT 'DANH_GIA' AS Ten_Bang, COUNT(*) AS So_Dong FROM DANH_GIA;
