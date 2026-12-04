-- BTL2 - 1.1: Relational schema (MySQL 8.0.16+ / 8.4 LTS)
-- Run on a NEW, empty schema. No DROP TABLE, sample data, procedures or triggers.
-- 22 tables. Preserve the existing logical columns and keys from the supplied T-SQL.
-- MySQL InnoDB requires explicit table-level FOREIGN KEY declarations.
-- Use a strict SQL mode and keep FOREIGN_KEY_CHECKS enabled.
-- Note: functional indexes use hidden virtual columns internally; no user-visible
-- columns are added. Date/time precision is microseconds (6 digits).

CREATE DATABASE IF NOT EXISTS LOGISTICS_DB
    CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE LOGISTICS_DB;
SET NAMES utf8mb4;

CREATE TABLE NGUOI_DUNG (
    Ma_Nguoi_Dung int NOT NULL PRIMARY KEY,
    Ho_Ten varchar(150) NOT NULL CHECK (CHAR_LENGTH(TRIM(Ho_Ten)) > 0),
    So_Dien_Thoai varchar(15) NOT NULL UNIQUE CHECK (CHAR_LENGTH(So_Dien_Thoai) BETWEEN 10 AND 15 AND So_Dien_Thoai NOT REGEXP '[^0-9]'),
    Email varchar(254) NOT NULL UNIQUE CHECK (Email LIKE '%_@_%._%' AND Email NOT LIKE '% %' AND Email NOT LIKE '%@%@%'),
    Mat_Khau varchar(255) NOT NULL CHECK (CHAR_LENGTH(TRIM(Mat_Khau)) > 0), -- khong luu pass goc
    Trang_Thai_TK varchar(20) NOT NULL DEFAULT 'CHO_KICH_HOAT' CHECK (Trang_Thai_TK IN ('CHO_KICH_HOAT','HOAT_DONG','BI_KHOA','VO_HIEU')),
    Thoi_Diem_Tao datetime(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
CREATE TABLE KHACH_HANG (
    Ma_Nguoi_Dung int NOT NULL PRIMARY KEY,
    Diem_Tich_Luy int NOT NULL DEFAULT 0 CHECK (Diem_Tich_Luy >= 0),
    FOREIGN KEY (Ma_Nguoi_Dung) REFERENCES NGUOI_DUNG(Ma_Nguoi_Dung)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
CREATE TABLE TAI_XE (
    Ma_Nguoi_Dung int NOT NULL PRIMARY KEY,
    Trang_Thai_HD varchar(20) NOT NULL DEFAULT 'CHO_DUYET' CHECK (Trang_Thai_HD IN ('CHO_DUYET','HOAT_DONG','NGUNG_HOAT_DONG')),
    GPLX_Ho_Ten varchar(150) NOT NULL CHECK (CHAR_LENGTH(TRIM(GPLX_Ho_Ten)) > 0),
    So_GPLX varchar(20) NOT NULL UNIQUE CHECK (CHAR_LENGTH(TRIM(So_GPLX)) > 0),
    GPLX_Ngay_Sinh date NOT NULL,
    CCCD_Ho_Ten varchar(150) NOT NULL CHECK (CHAR_LENGTH(TRIM(CCCD_Ho_Ten)) > 0),
    So_CCCD char(12) NOT NULL UNIQUE CHECK (CHAR_LENGTH(So_CCCD) = 12 AND So_CCCD NOT REGEXP '[^0-9]'),
    CCCD_Ngay_Sinh date NOT NULL,
    -- RB5: so sanh ho ten va ngay sinh khi kich hoat.
    -- Kiem tra tuoi >= 18 theo ngay hien tai: chuyen sang trigger (MySQL CHECK khong cho CURDATE()).
    CONSTRAINT CK_TX_KichHoat CHECK (Trang_Thai_HD <> 'HOAT_DONG' OR (
        GPLX_Ho_Ten COLLATE utf8mb4_bin = CCCD_Ho_Ten COLLATE utf8mb4_bin
        AND GPLX_Ngay_Sinh = CCCD_Ngay_Sinh)),
    FOREIGN KEY (Ma_Nguoi_Dung) REFERENCES NGUOI_DUNG(Ma_Nguoi_Dung)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
CREATE TABLE BUU_CUC (
    Ma_Buu_Cuc int NOT NULL PRIMARY KEY,
    Ten_Buu_Cuc varchar(150) NOT NULL CHECK (CHAR_LENGTH(TRIM(Ten_Buu_Cuc)) > 0),
    Trang_Thai_Hoat_Dong varchar(20) NOT NULL DEFAULT 'HOAT_DONG' CHECK (Trang_Thai_Hoat_Dong IN ('HOAT_DONG','NGUNG_HOAT_DONG')),
    Dia_Chi varchar(300) NOT NULL CHECK (CHAR_LENGTH(TRIM(Dia_Chi)) > 0),
    Ma_Buu_Cuc_Cap_Tren int NULL,
    Ma_Truong_Buu_Cuc int NULL,
    CONSTRAINT CK_BC_KhongTuThamChieu CHECK (Ma_Buu_Cuc_Cap_Tren IS NULL OR Ma_Buu_Cuc_Cap_Tren <> Ma_Buu_Cuc),
    FOREIGN KEY (Ma_Buu_Cuc_Cap_Tren) REFERENCES BUU_CUC(Ma_Buu_Cuc)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
CREATE TABLE NHAN_VIEN (
    Ma_Nguoi_Dung int NOT NULL PRIMARY KEY,
    Chuc_vu varchar(100) NOT NULL CHECK (CHAR_LENGTH(TRIM(Chuc_vu)) > 0),
    Luong decimal(19,2) NOT NULL CHECK (Luong >= 0),
    Vai_Tro varchar(20) NOT NULL CHECK (Vai_Tro IN ('NHAN_VIEN_BUU_CUC','QUAN_TRI_VIEN')),
    Ma_Buu_Cuc_Cong_Tac int NULL,
    CONSTRAINT CK_NV_BuuCuc CHECK (Vai_Tro <> 'NHAN_VIEN_BUU_CUC' OR Ma_Buu_Cuc_Cong_Tac IS NOT NULL),
    CONSTRAINT UQ_NV_CongTac UNIQUE (Ma_Nguoi_Dung,Ma_Buu_Cuc_Cong_Tac),
    FOREIGN KEY (Ma_Nguoi_Dung) REFERENCES NGUOI_DUNG(Ma_Nguoi_Dung),
    FOREIGN KEY (Ma_Buu_Cuc_Cong_Tac) REFERENCES BUU_CUC(Ma_Buu_Cuc)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
-- nvm dam bao truong buu cuc lam viec o buu cuc do
ALTER TABLE BUU_CUC ADD CONSTRAINT FK_BC_Truong FOREIGN KEY (Ma_Truong_Buu_Cuc,Ma_Buu_Cuc)
    REFERENCES NHAN_VIEN(Ma_Nguoi_Dung,Ma_Buu_Cuc_Cong_Tac);
CREATE TABLE PHUONG_TIEN (
    Bien_So_Xe varchar(20) NOT NULL PRIMARY KEY CHECK (CHAR_LENGTH(TRIM(Bien_So_Xe)) > 0),
    Loai_Phuong_Tien varchar(100) NOT NULL CHECK (CHAR_LENGTH(TRIM(Loai_Phuong_Tien)) > 0),
    Tai_Trong decimal(12,3) NOT NULL CHECK (Tai_Trong > 0),
    Chieu_Dai decimal(10,3) NOT NULL CHECK (Chieu_Dai > 0),
    Chieu_Rong decimal(10,3) NOT NULL CHECK (Chieu_Rong > 0),
    Chieu_Cao decimal(10,3) NOT NULL CHECK (Chieu_Cao > 0),
    Ma_Tai_Xe_Dieu_Khien int NOT NULL,
    FOREIGN KEY (Ma_Tai_Xe_Dieu_Khien) REFERENCES TAI_XE(Ma_Nguoi_Dung)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
CREATE TABLE CHUYEN_XE (
    Ma_Chuyen int NOT NULL PRIMARY KEY,
    Trang_Thai_Chuyen varchar(20) NOT NULL DEFAULT 'CHO_XUAT_PHAT' CHECK (Trang_Thai_Chuyen IN ('CHO_XUAT_PHAT','DANG_CHAY','DA_DEN','DA_HUY')),
    Thoi_Gian_Thuc_Te datetime(6) NULL,
    Thoi_Gian_Du_Kien datetime(6) NOT NULL, 
    Ma_Buu_Cuc_Xuat_Phat int NOT NULL,
    Ma_Buu_Cuc_Den_Dich int NOT NULL,
    Bien_So_Xe_Su_Dung varchar(20) NOT NULL,
    Ma_Tai_Xe_Phan_Cong int NOT NULL,
    CONSTRAINT CK_CX_KhacBuuCuc CHECK (Ma_Buu_Cuc_Xuat_Phat <> Ma_Buu_Cuc_Den_Dich), -- RB8 (một phần)
    CONSTRAINT CK_CX_ThucTe CHECK (Trang_Thai_Chuyen NOT IN ('DANG_CHAY','DA_DEN') OR Thoi_Gian_Thuc_Te IS NOT NULL),
    FOREIGN KEY (Ma_Buu_Cuc_Xuat_Phat) REFERENCES BUU_CUC(Ma_Buu_Cuc),
    FOREIGN KEY (Ma_Buu_Cuc_Den_Dich) REFERENCES BUU_CUC(Ma_Buu_Cuc),
    FOREIGN KEY (Bien_So_Xe_Su_Dung) REFERENCES PHUONG_TIEN(Bien_So_Xe),
    FOREIGN KEY (Ma_Tai_Xe_Phan_Cong) REFERENCES TAI_XE(Ma_Nguoi_Dung)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE UNIQUE INDEX UX_CX_TaiXe_DangChay ON CHUYEN_XE
    ((CASE WHEN Trang_Thai_Chuyen = 'DANG_CHAY' THEN Ma_Tai_Xe_Phan_Cong ELSE NULL END));
CREATE UNIQUE INDEX UX_CX_Xe_DangChay ON CHUYEN_XE
    ((CASE WHEN Trang_Thai_Chuyen = 'DANG_CHAY' THEN Bien_So_Xe_Su_Dung ELSE NULL END));
CREATE TABLE DICH_VU_VAN_CHUYEN (
    Ma_Dich_Vu int NOT NULL PRIMARY KEY,
    Ten_Dich_Vu varchar(100) NOT NULL UNIQUE CHECK (CHAR_LENGTH(TRIM(Ten_Dich_Vu)) > 0),
    Bang_Gia decimal(19,2) NOT NULL CHECK (Bang_Gia >= 0) -- mức giá đơn giản
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
CREATE TABLE VOUCHER (
    Ma_Voucher varchar(30) NOT NULL PRIMARY KEY,
    Hinh_Thuc_Giam varchar(15) NOT NULL CHECK (Hinh_Thuc_Giam IN ('PHAN_TRAM','CO_DINH')),
    Gia_Tri_Giam decimal(19,2) NOT NULL CHECK (Gia_Tri_Giam > 0),
    Thoi_Gian_Bat_Dau datetime(6) NOT NULL,
    Thoi_Gian_Ket_Thuc datetime(6) NOT NULL,
    Gia_Tri_Don_Toi_Thieu decimal(19,2) NOT NULL DEFAULT 0 CHECK (Gia_Tri_Don_Toi_Thieu >= 0),
    Gioi_Han_Luot_Dung int NOT NULL CHECK (Gioi_Han_Luot_Dung > 0),
    CONSTRAINT CK_VC_HieuLuc CHECK (Thoi_Gian_Bat_Dau < Thoi_Gian_Ket_Thuc),
    CONSTRAINT CK_VC_PhanTram CHECK (Hinh_Thuc_Giam <> 'PHAN_TRAM' OR Gia_Tri_Giam <= 100)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
CREATE TABLE SO_CAI_GIAO_DICH (
    Ma_Giao_Dich int NOT NULL PRIMARY KEY,
    Thoi_Diem_Phat_Sinh datetime(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    Trang_Thai_Xu_Ly varchar(20) NOT NULL DEFAULT 'NHAP' CHECK (Trang_Thai_Xu_Ly IN ('NHAP','DA_GHI_SO','DA_HUY')),
    Loai_Nghiep_Vu varchar(30) NOT NULL CHECK (Loai_Nghiep_Vu IN ('THU_COD','BAN_GIAO_COD','DOI_SOAT_KH','THU_PHI','DIEU_CHINH')),
    So_Tien decimal(19,2) NOT NULL CHECK (So_Tien > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
-- hai bang moi cho so cai kep
CREATE TABLE TAI_KHOAN_KE_TOAN (
    Ma_Tai_Khoan int NOT NULL PRIMARY KEY,
    Ten_Tai_Khoan varchar(150) NOT NULL UNIQUE CHECK (CHAR_LENGTH(TRIM(Ten_Tai_Khoan)) > 0),
    Loai_Tai_Khoan varchar(20) NOT NULL CHECK (Loai_Tai_Khoan IN ('TAI_SAN','NO_PHAI_TRA','VON_CHU_SO_HUU','DOANH_THU','CHI_PHI'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
CREATE TABLE BUT_TOAN (
    Ma_Giao_Dich int NOT NULL,
    So_Thu_Tu int NOT NULL CHECK (So_Thu_Tu > 0),
    Ma_Tai_Khoan int NOT NULL,
    Loai_But_Toan varchar(2) NOT NULL CHECK (Loai_But_Toan IN ('NO','CO')),
    So_Tien decimal(19,2) NOT NULL CHECK (So_Tien > 0),
    CONSTRAINT PK_BT PRIMARY KEY (Ma_Giao_Dich,So_Thu_Tu),
    FOREIGN KEY (Ma_Giao_Dich) REFERENCES SO_CAI_GIAO_DICH(Ma_Giao_Dich),
    FOREIGN KEY (Ma_Tai_Khoan) REFERENCES TAI_KHOAN_KE_TOAN(Ma_Tai_Khoan)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
CREATE TABLE PHIEU_DOI_SOAT (
    Ma_Phieu int NOT NULL PRIMARY KEY,
    Thoi_Diem_Lap datetime(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    Trang_Thai_Xu_Ly varchar(20) NOT NULL DEFAULT 'CHO_XU_LY' CHECK (Trang_Thai_Xu_Ly IN ('CHO_XU_LY','CHENH_LECH','DA_XAC_NHAN','DA_HUY')),
    So_Tien_Thuc_Nhan decimal(19,2) NOT NULL DEFAULT 0 CHECK (So_Tien_Thuc_Nhan >= 0),
    So_Tien_Can_Ban_Giao decimal(19,2) NOT NULL DEFAULT 0 CHECK (So_Tien_Can_Ban_Giao >= 0),
    Ma_Tai_Xe_Nop int NOT NULL,
    Ma_NV_Tiep_Nhan int NOT NULL,
    Ma_Giao_Dich int NULL,
    CONSTRAINT UQ_PDS_TaiXe UNIQUE (Ma_Phieu,Ma_Tai_Xe_Nop),
    CONSTRAINT CK_PDS_XacNhan CHECK (Trang_Thai_Xu_Ly <> 'DA_XAC_NHAN' OR (So_Tien_Thuc_Nhan = So_Tien_Can_Ban_Giao AND Ma_Giao_Dich IS NOT NULL)),
    FOREIGN KEY (Ma_Tai_Xe_Nop) REFERENCES TAI_XE(Ma_Nguoi_Dung),
    FOREIGN KEY (Ma_NV_Tiep_Nhan) REFERENCES NHAN_VIEN(Ma_Nguoi_Dung),
    FOREIGN KEY (Ma_Giao_Dich) REFERENCES SO_CAI_GIAO_DICH(Ma_Giao_Dich)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
CREATE TABLE PHIEN_DOI_SOAT_KH (
    Ma_Phien int NOT NULL PRIMARY KEY,
    Thoi_Gian_Chuyen_Tien datetime(6) NULL,
    Tong_Cuoc_Phi_Va_Phu_Phi decimal(19,2) NOT NULL DEFAULT 0 CHECK (Tong_Cuoc_Phi_Va_Phu_Phi >= 0),
    Trang_Thai_Chuyen_Khoan varchar(20) NOT NULL DEFAULT 'CHO_CHUYEN' CHECK (Trang_Thai_Chuyen_Khoan IN ('CHO_CHUYEN','THAT_BAI','THANH_CONG','DA_HUY')),
    Tai_Khoan_Ngan_Hang_Nhan varchar(34) NOT NULL CHECK (CHAR_LENGTH(TRIM(Tai_Khoan_Ngan_Hang_Nhan)) > 0),
    So_Tien_Thuc_Nhan decimal(19,2) NOT NULL DEFAULT 0 CHECK (So_Tien_Thuc_Nhan >= 0),
    Tong_Tien_Cod decimal(19,2) NOT NULL DEFAULT 0 CHECK (Tong_Tien_Cod >= 0),
    Ma_Khach_Hang_Nhan int NOT NULL,
    Ma_Giao_Dich int NULL,
    CONSTRAINT UQ_PHIEN_KH UNIQUE (Ma_Phien,Ma_Khach_Hang_Nhan),
    CONSTRAINT CK_PHIEN_ThanhCong CHECK (Trang_Thai_Chuyen_Khoan <> 'THANH_CONG' OR (So_Tien_Thuc_Nhan = Tong_Tien_Cod - Tong_Cuoc_Phi_Va_Phu_Phi AND (So_Tien_Thuc_Nhan = 0 OR (Thoi_Gian_Chuyen_Tien IS NOT NULL AND Ma_Giao_Dich IS NOT NULL)))),
    FOREIGN KEY (Ma_Khach_Hang_Nhan) REFERENCES KHACH_HANG(Ma_Nguoi_Dung),
    FOREIGN KEY (Ma_Giao_Dich) REFERENCES SO_CAI_GIAO_DICH(Ma_Giao_Dich)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
CREATE TABLE DON_HANG (
    Ma_Don_Hang int NOT NULL PRIMARY KEY,
    Trang_Thai_Hien_Tai varchar(25) NOT NULL DEFAULT 'NHAP' CHECK (Trang_Thai_Hien_Tai IN ('NHAP','CHO_TIEP_NHAN','DA_PHAN_CONG','DA_LAY_HANG','DANG_TRUNG_CHUYEN','DANG_GIAO','GIAO_THAT_BAI','CHO_GIAO_LAI','DANG_CHUYEN_HOAN','DA_CHUYEN_HOAN','HOAN_THANH','DA_HUY')),
    Thoi_Diem_Tao datetime(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    Tien_Thu_Ho_COD decimal(19,2) NOT NULL DEFAULT 0 CHECK (Tien_Thu_Ho_COD >= 0), -- COD yêu cầu
    Tien_COD_Thuc_Thu decimal(19,2) NOT NULL DEFAULT 0, -- TRƯỜNG MỚI
    Tong_Cuoc_Phi decimal(19,2) NOT NULL CHECK (Tong_Cuoc_Phi >= 0),
    Ma_Tai_Xe_Giao int NULL,
    Ma_Khach_Hang int NOT NULL,
    Ma_Dich_Vu_Thuoc int NOT NULL,
    Ma_Phieu_Doi_Soat int NULL,
    Ma_Phien_Doi_Soat_KH int NULL,
    CONSTRAINT CK_DH_COD CHECK (Tien_COD_Thuc_Thu BETWEEN 0 AND Tien_Thu_Ho_COD), -- RB10
    CONSTRAINT CK_DH_PhieuTaiXe CHECK (Ma_Phieu_Doi_Soat IS NULL OR Ma_Tai_Xe_Giao IS NOT NULL),
    CONSTRAINT FK_DH_Phieu FOREIGN KEY (Ma_Phieu_Doi_Soat,Ma_Tai_Xe_Giao) REFERENCES PHIEU_DOI_SOAT(Ma_Phieu,Ma_Tai_Xe_Nop),
    CONSTRAINT FK_DH_Phien FOREIGN KEY (Ma_Phien_Doi_Soat_KH,Ma_Khach_Hang) REFERENCES PHIEN_DOI_SOAT_KH(Ma_Phien,Ma_Khach_Hang_Nhan),
    CONSTRAINT UQ_DH_KH UNIQUE (Ma_Don_Hang,Ma_Khach_Hang),
    FOREIGN KEY (Ma_Tai_Xe_Giao) REFERENCES TAI_XE(Ma_Nguoi_Dung),
    FOREIGN KEY (Ma_Khach_Hang) REFERENCES KHACH_HANG(Ma_Nguoi_Dung),
    FOREIGN KEY (Ma_Dich_Vu_Thuoc) REFERENCES DICH_VU_VAN_CHUYEN(Ma_Dich_Vu)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
CREATE TABLE VAN_CHUYEN_TREN (
    Ma_Chuyen int NOT NULL,
    Ma_Don_Hang int NOT NULL,
    Thu_Tu_Chang int NOT NULL CHECK (Thu_Tu_Chang > 0),
    CONSTRAINT PK_VCT PRIMARY KEY (Ma_Chuyen,Ma_Don_Hang),
    CONSTRAINT UQ_VCT_Chang UNIQUE (Ma_Don_Hang,Thu_Tu_Chang),
    FOREIGN KEY (Ma_Chuyen) REFERENCES CHUYEN_XE(Ma_Chuyen),
    FOREIGN KEY (Ma_Don_Hang) REFERENCES DON_HANG(Ma_Don_Hang)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
CREATE TABLE AP_DUNG (
    Ma_Voucher varchar(30) NOT NULL,
    Ma_Khach_Hang int NOT NULL,
    Ma_Don_Hang int NOT NULL,
    Gia_Tri_Giam_Thuc_Te decimal(19,2) NOT NULL CHECK (Gia_Tri_Giam_Thuc_Te >= 0),
    -- Dùng đủ 3 mã để khách có thể sử dụng lại voucher cho một đơn khác.
    CONSTRAINT PK_AD PRIMARY KEY (Ma_Voucher,Ma_Khach_Hang,Ma_Don_Hang),
    CONSTRAINT FK_AD_DH FOREIGN KEY (Ma_Don_Hang,Ma_Khach_Hang) REFERENCES DON_HANG(Ma_Don_Hang,Ma_Khach_Hang),
    FOREIGN KEY (Ma_Voucher) REFERENCES VOUCHER(Ma_Voucher),
    FOREIGN KEY (Ma_Khach_Hang) REFERENCES KHACH_HANG(Ma_Nguoi_Dung)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
CREATE TABLE LICH_SU_DON_HANG (
    DH_Ma_Don_Hang int NOT NULL,
    Thoi_Diem_Cap_Nhat datetime(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    Noi_Dung_Cap_Nhat varchar(500) NOT NULL,
    Trang_Thai varchar(25) NOT NULL CHECK (Trang_Thai IN ('NHAP','CHO_TIEP_NHAN','DA_PHAN_CONG','DA_LAY_HANG','DANG_TRUNG_CHUYEN','DANG_GIAO','GIAO_THAT_BAI','CHO_GIAO_LAI','DANG_CHUYEN_HOAN','DA_CHUYEN_HOAN','HOAN_THANH','DA_HUY')),
    Su_Kien_Van_Chuyen varchar(100) NOT NULL,
    CONSTRAINT PK_LSDH PRIMARY KEY (DH_Ma_Don_Hang,Thoi_Diem_Cap_Nhat),
    FOREIGN KEY (DH_Ma_Don_Hang) REFERENCES DON_HANG(Ma_Don_Hang)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
CREATE TABLE DIEM_DUNG (
    DH_Ma_Don_Hang int NOT NULL,
    So_Thu_Tu int NOT NULL CHECK (So_Thu_Tu >= 1),
    Loai_Diem varchar(10) NOT NULL CHECK (Loai_Diem IN ('LAY_HANG','GIAO_HANG')),
    Dia_Chi_Chi_Tiet varchar(300) NOT NULL CHECK (CHAR_LENGTH(TRIM(Dia_Chi_Chi_Tiet)) > 0),
    Toa_Do_Dia_Ly POINT NULL SRID 4326,
    Ten_Lien_He varchar(150) NOT NULL CHECK (CHAR_LENGTH(TRIM(Ten_Lien_He)) > 0),
    SDT_Lien_He varchar(15) NOT NULL CHECK (CHAR_LENGTH(SDT_Lien_He) BETWEEN 10 AND 15 AND SDT_Lien_He NOT REGEXP '[^0-9]'),
    Trang_Thai_Thuc_Hien varchar(20) NOT NULL DEFAULT 'CHO' CHECK (Trang_Thai_Thuc_Hien IN ('CHO','DANG_THUC_HIEN','HOAN_THANH','THAT_BAI','DA_HUY')),
    CONSTRAINT PK_DD PRIMARY KEY (DH_Ma_Don_Hang,So_Thu_Tu),
    CONSTRAINT CK_DD_LoaiThuTu CHECK ((So_Thu_Tu = 1 AND Loai_Diem = 'LAY_HANG') OR (So_Thu_Tu > 1 AND Loai_Diem = 'GIAO_HANG')),
    FOREIGN KEY (DH_Ma_Don_Hang) REFERENCES DON_HANG(Ma_Don_Hang)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
CREATE TABLE BANG_CHUNG_GIAO_HANG (
    Ma_Bang_Chung int NOT NULL PRIMARY KEY,
    Hinh_Anh varchar(500) NOT NULL CHECK (CHAR_LENGTH(TRIM(Hinh_Anh)) > 0), -- duong dan anh
    Chu_Ky varchar(500) NULL,
    Toa_Do_GPS POINT NOT NULL SRID 4326,
    Thoi_Diem_Xac_Nhan datetime(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    Ma_Don_Hang_EPOD int NOT NULL,
    So_Thu_Tu_EPOD int NOT NULL CHECK (So_Thu_Tu_EPOD > 1), -- diem 1 la lay hang
    CONSTRAINT FK_POD_DD FOREIGN KEY (Ma_Don_Hang_EPOD,So_Thu_Tu_EPOD) REFERENCES DIEM_DUNG(DH_Ma_Don_Hang,So_Thu_Tu)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
CREATE TABLE KIEN_HANG (
    Ma_Kien_Hang int NOT NULL PRIMARY KEY,
    Khoi_Luong decimal(12,3) NOT NULL CHECK (Khoi_Luong > 0), -- kg
    Kich_Thuoc_Quy_Doi decimal(19,6) NOT NULL CHECK (Kich_Thuoc_Quy_Doi > 0), 
    Loai_Mat_Hang varchar(100) NOT NULL CHECK (CHAR_LENGTH(TRIM(Loai_Mat_Hang)) > 0),
    Ma_Don_Kien_Hang int NOT NULL,
    So_Thu_Tu_Lay int NOT NULL CHECK (So_Thu_Tu_Lay = 1),
    So_Thu_Tu_Giao int NOT NULL CHECK (So_Thu_Tu_Giao > 1),
    CONSTRAINT FK_KH_Lay FOREIGN KEY (Ma_Don_Kien_Hang,So_Thu_Tu_Lay) REFERENCES DIEM_DUNG(DH_Ma_Don_Hang,So_Thu_Tu),
    CONSTRAINT FK_KH_Giao FOREIGN KEY (Ma_Don_Kien_Hang,So_Thu_Tu_Giao) REFERENCES DIEM_DUNG(DH_Ma_Don_Hang,So_Thu_Tu),
    FOREIGN KEY (Ma_Don_Kien_Hang) REFERENCES DON_HANG(Ma_Don_Hang)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
CREATE TABLE DANH_GIA (
    Ma_Danh_Gia int NOT NULL PRIMARY KEY,
    Noi_Dung_Binh_Luan varchar(1000) NULL,
    Thoi_Diem_Danh_Gia datetime(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    So_Sao tinyint NOT NULL CHECK (So_Sao BETWEEN 1 AND 5),
    Ma_Don_Hang int NOT NULL,
    Ma_Khach_Hang_Viet int NOT NULL,
    CONSTRAINT FK_DG_DH FOREIGN KEY (Ma_Don_Hang,Ma_Khach_Hang_Viet) REFERENCES DON_HANG(Ma_Don_Hang,Ma_Khach_Hang),
    FOREIGN KEY (Ma_Khach_Hang_Viet) REFERENCES KHACH_HANG(Ma_Nguoi_Dung)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
