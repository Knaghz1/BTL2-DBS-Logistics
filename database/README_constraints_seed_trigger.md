# BTL2 – Logistics Database (MySQL)

Integration guide for semantic constraints (1.1), sample data (1.2), and the ePOD triggers and tests (2.2.1), based on the current 22-table schema in `BTL2_1_1_MySQL.sql`.

## 1. Installation

- MySQL 8.0.16+ (8.4 LTS recommended), InnoDB, `utf8mb4`.
- Use a fresh, empty `LOGISTICS_DB` in MySQL Workbench or the mysql CLI. Keep foreign-key and CHECK enforcement enabled and use strict SQL mode.
- Run the files in the following order, outside an existing transaction. Resolve any errors before continuing.

| Order | File | Purpose |
|---:|---|---|
| 1 | `BTL2_1_1_MySQL.sql` | Schema, PK, FK, UNIQUE, CHECK and indexes. |
| 2 | `BTL2_1_1_constraints.sql` | Helper procedures and business-rule triggers. |
| 3 | `BTL2_2_2_1_epod_trigger.sql` | Three RB4-specific triggers. |
| 4 | `BTL2_1_2_examples.sql` | Sample data and row-count queries. |
| 5 | `BTL2_2_2_1_epod_trigger_test.sql` | Six ePOD test cases (see Section 4). |

## 2. Semantic constraints (1.1)

Use DDL (CHECK, FK, UNIQUE) wherever possible and triggers for cross-table validation or state transitions. RB denotes the business-rule number in BTL1, not the SQL execution order. The comments in `BTL2_1_1_constraints.sql` identify all 13 rules and cross-reference those implemented elsewhere.

In the following table, Schema means `BTL2_1_1_MySQL.sql`, Constraints means `BTL2_1_1_constraints.sql`, and ePOD means `BTL2_2_2_1_epod_trigger.sql`.

| RB | Business rule | Implementation location |
|---|---|---|
| RB1 | Order state transitions and history | Constraints: `bi_don_hang`, `ai_don_hang`, `bu_don_hang`, `au_don_hang`, `bu_lich_su`, `bd_lich_su`. |
| RB2 | Vehicle weight and volume limits | Constraints: `sp_KiemTraTaiChuyen` and its AFTER triggers on assignments, packages, trips and vehicles. |
| RB3 | Stop sequence and execution order | Schema: `CK_DD_LoaiThuTu`. Constraints: `bu_don_hang`, `bi_diem_dung_sequence`, `bu_diem_dung_sequence`, `bd_diem_dung_sequence`. |
| RB4 | Electronic proof of delivery | Schema: mandatory evidence fields, `So_Thu_Tu_EPOD > 1`, `FK_POD_DD`; Constraints: shared RB3 stop rules; ePOD: `bu_diem_dung_epod`, `bu_epod`, `bd_epod`. |
| RB5 | Driver identity and eligibility | Schema: `CK_TX_KichHoat` checks matching licence/ID names and birth dates for active drivers. Constraints: `sp_KiemTraTaiXe`, `bi_tai_xe`, `bu_tai_xe`, `bu_nguoi_dung` check age and account name. |
| RB6 | Acyclic branch hierarchy | Schema: self-FK, `CK_BC_KhongTuThamChieu`. Constraints: `sp_KiemTraChuTrinhBuuCuc`, `bi_buu_cuc`, `bu_buu_cuc`. |
| RB7 | Branch manager must work at the same branch | Schema: composite FK `FK_BC_Truong` references `UQ_NV_CongTac`; the single `Ma_Truong_Buu_Cuc` field permits at most one manager per branch. No separate trigger. |
| RB8 | Transfer trip endpoints and timing | Schema: `CK_CX_KhacBuuCuc`, `CK_CX_ThucTe`. No separate trigger in Constraints. The existing Section 2.1 routine `sp_CapNhatChuyenXe` also checks arrival confirmation time against actual departure. |
| RB9 | Conflicting transport assignments | Schema: functional UNIQUE indexes `UX_CX_TaiXe_DangChay`, `UX_CX_Xe_DangChay`. Constraints: `sp_KiemTraLichChuyen`, `sp_KiemTraLichDon`, `bi_chuyen_xe`, `bu_chuyen_xe`, `bi_don_hang_lich`, `bu_don_hang_lich`. |
| RB10 | Actual COD must not exceed requested COD | Schema: `CK_DH_COD`. Constraints: `bu_don_hang_cod` prevents changes to requested COD once the old order state is no longer `NHAP`. |
| RB11 | COD reconciliation | Schema: `CK_PDS_XacNhan`, `CK_PHIEN_ThanhCong`, `FK_DH_Phieu`, `FK_DH_Phien`. Constraints: trigger groups `*_phieu_doi_soat`, `*_phien_doi_soat`, `*_don_hang_cod`, `*_ap_dung_chot` validate totals, posted transactions and finalized data. |
| RB12 | Voucher eligibility and discounts | Schema: `CK_VC_HieuLuc`, `CK_VC_PhanTram`. Constraints: `sp_KiemTraVoucher`, `bi_ap_dung`, `bu_ap_dung`, `bu_voucher`, `bu_don_hang_voucher` check validity, minimum fee, usage limit and discount amounts. |
| RB13 | Double-entry accounting | Schema: `SO_CAI_GIAO_DICH`, `TAI_KHOAN_KE_TOAN`, `BUT_TOAN` with PK/FK/CHECK. Constraints: `*_so_cai`, `*_but_toan` require debit = credit = transaction amount when posting and protect posted data. |

In addition, `sp_KiemTraVaiTro` and subtype triggers enforce disjoint specialization across `TAI_XE`, `KHACH_HANG`, and `NHAN_VIEN`.

Implementation limitations are listed separately in Section 5.

## 3. Sample data (1.2)

`sp_seedData` loads data in a transaction, rolls back on SQL errors and is dropped after a successful call. The script ends with `COUNT(*)` queries for all 22 tables. Expected counts are derived from the script, not from a live database.

| Table | Rows |
|---|---|
| NGUOI_DUNG | 15 |
| KHACH_HANG | 5 |
| TAI_XE | 5 |
| BUU_CUC | 5 |
| NHAN_VIEN | 5 |
| PHUONG_TIEN | 6 |
| CHUYEN_XE | 10 | 
| DICH_VU_VAN_CHUYEN | 5 |
| VOUCHER | 5 |
| SO_CAI_GIAO_DICH | 20 |
| TAI_KHOAN_KE_TOAN | 5 |
| BUT_TOAN | 40 |
| PHIEU_DOI_SOAT | 5 |
| PHIEN_DOI_SOAT_KH | 5 |
| DON_HANG | 8 |
| VAN_CHUYEN_TREN | 6 |
| AP_DUNG | 5 |
| LICH_SU_DON_HANG | 43 |
| DIEM_DUNG | 17 |
| BANG_CHUNG_GIAO_HANG | 5 |
| KIEN_HANG | 9 |
| DANH_GIA | 5 |

Expected total: 234 rows, at least five per table. Order history is generated automatically by triggers.

- Orders 101–105: completed, with ePOD, vouchers and COD reconciliation.
- Order 106: multi-stop delivery in progress; pickup completed and two delivery stops pending. Order 107: `NHAP`. Order 108: `CHO_TIEP_NHAN`, linked to trip 8.
- Trips 1–5: arrived, 6–8: awaiting departure, 9: running, 10: cancelled.
- Ledger: five accounts, 20 posted transactions and 40 entries covering COD collection, handover, net transport-fee recognition and customer payouts.
- Units: kg, m, m³, VND. Coordinates use `POINT` SRID 4326 (`axis-order=long-lat`). Personal data and image paths are fictional placeholders.

## 4. ePOD triggers and tests (2.2.1 – RB4)

A `GIAO_HANG` stop may become `HOAN_THANH` only when evidence exists for that stop. DDL requires a nonempty image path, GPS `POINT` SRID 4326, a non-null confirmation timestamp and a composite FK to the corresponding delivery stop (`So_Thu_Tu_EPOD > 1`).

| Potential violating DML | Protection |
|---|---|
| INSERT an already completed delivery stop | `bi_diem_dung_sequence` (RB3). |
| UPDATE a delivery stop to completed without evidence | `bu_diem_dung_epod`. |
| UPDATE evidence of a completed stop, including changing its reference | `bu_epod`. |
| DELETE evidence of a completed stop | `bd_epod`. |
| INSERT/UPDATE evidence linked to an invalid stop or missing mandatory data | CHECK, FK, NOT NULL, POINT/SRID. |
| UPDATE a stop's key or reverse its completed status | `bu_diem_dung_sequence` (RB3). |

The three RB4-specific triggers are in `BTL2_2_2_1_epod_trigger.sql`. Checks already enforced by DDL or RB3 are not duplicated.

### Test cases

Run `BTL2_2_2_1_epod_trigger_test.sql` after seeding, before modifying the demo dataset. The test routine uses `SAVEPOINT`, `GET DIAGNOSTICS` and `ROLLBACK` to isolate cases and restore data. Output columns: `Test_Case`, `Result`, `Error_Code` `Error_Message`.

| ID | Operation | Expected error code |
|---|---|---:|
| T01 | Complete delivery stop 106/2 without ePOD | 1644 |
| T02 | Delete finalized evidence 301 | 1644 |
| T03 | Modify finalized evidence 301 | 1644 |
| T04 | Link evidence to pickup stop 106/1 | 3819 |
| T05 | Insert delivery stop 107/3 as `HOAN_THANH` | 1644 |
| T06 | Insert valid ePOD and complete stop 106/2 | 0 |

## 5. Limitations

The following describes the current implementation only.

| RB | Limitation |
|---|---|
| RB2 | Load checks assume all packages of each order travel on each assigned trip, partial loads are not modeled. |
| RB3 | No separate authorized route-adjustment workflow after confirmation. |
| RB5 | Licence expiry and independent verification are not stored. |
| RB6 | Branches and transfer hubs are not distinguished by type. |
| RB8 | A separate actual arrival timestamp is not stored, so departure-to-arrival timing cannot be verified independently from persisted data. |
| RB9 | Active assignment conflicts are checked, not full planned/actual interval overlaps, direct assignments are treated as independent tasks. |
| RB11 | Separate reconciliation adjustments and negative net payouts are not modeled. |
| RB13 | Posted entries are protected and balanced, but `DIEU_CHINH` transactions have no reference to their original transaction. |

- Order-history transition times reflect seed execution time. Sample password values are not usable for login.
- The simplified ledger does not model opening balances or cash-to-bank movements.
- ePOD validates stored data, not the authenticity of photographs or actual delivery locations.
- The triggers target single-session academic demos, concurrent writes have not been fully verified.

