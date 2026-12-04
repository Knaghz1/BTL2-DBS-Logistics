# BTL2 — Section 2.1: Transfer Trip Management (MySQL)

**Database:** MySQL 8.0.16 or later; MySQL 8.4 LTS recommended.  
**Source:** `BTL2_2_1_CHUYEN_XE_MySQL.sql`  
**Prerequisite:** `BTL2_1_1_MySQL.sql` (the existing 22-table schema).

## 1. Purpose and scope

The script implements the three CRUD stored procedures required by Section 2.1. All writes target `CHUYEN_XE` only. It reads `BUU_CUC`, `TAI_XE`, `PHUONG_TIEN`, `VAN_CHUYEN_TREN`, `KIEN_HANG`, and `DON_HANG` to validate business rules. No tables, columns, indexes, triggers, or sample records are added or changed by installation. The original T-SQL business error codes and validation rules are retained.

## 2. Installation

1. Run the Section 1.1 MySQL schema script in MySQL Workbench.
2. Open and run the entire procedure script on the same server. The script selects `LOGISTICS_DB`. If you renamed that database, change the `USE` statement accordingly.
3. The script uses `DELIMITER $$` to define routines and resets the delimiter to `;`. It drops and recreates only the three named routines; existing table data remains intact. Run installation outside an open transaction because routine DDL can implicitly commit.
4. Verify that all three procedures exist:

```sql
SELECT ROUTINE_NAME
FROM information_schema.ROUTINES
WHERE ROUTINE_SCHEMA = 'LOGISTICS_DB'
  AND ROUTINE_TYPE = 'PROCEDURE'
  AND ROUTINE_NAME IN ('sp_ThemChuyenXe', 'sp_CapNhatChuyenXe', 'sp_XoaChuyenXe');
```

Expected: three rows. Use a client that supports `DELIMITER` (such as MySQL Workbench or the mysql command-line client).

## 3. INSERT — `sp_ThemChuyenXe`

Creates a new trip in `CHO_XUAT_PHAT` (awaiting departure), with a NULL actual departure time. All six arguments are required and positional.

| Parameter | Type | Description |
|---|---|---|
| `p_Ma_Chuyen` | INT | Unique trip ID |
| `p_Thoi_Gian_Du_Kien` | DATETIME(6) | Planned departure |
| `p_Ma_Buu_Cuc_Xuat_Phat` | INT | Origin branch |
| `p_Ma_Buu_Cuc_Den_Dich` | INT | Destination branch |
| `p_Bien_So_Xe_Su_Dung` | VARCHAR(8000) | Vehicle registration, trimmed and checked against the 20-character column limit |
| `p_Ma_Tai_Xe_Phan_Cong` | INT | Assigned driver |

Validation rejects missing or duplicate trip IDs, missing or past planned times, missing or identical branches, inactive or nonexistent branches and drivers, invalid vehicle registration length, nonexistent vehicles, and vehicle-driver mismatches. A planned trip does not reserve a full time interval, because the schema has no planned end time.

```sql
-- Replace the illustrative IDs and vehicle registration with valid existing data.
CALL sp_ThemChuyenXe(9001, DATE_ADD(NOW(6), INTERVAL 1 DAY),
                    1, 2, '51C-12345', 10);
```

Returns a row containing `Ma_Chuyen`, `Trang_Thai_Chuyen`, and `Thong_Bao`.

## 4. UPDATE — `sp_CapNhatChuyenXe`

Uses the same first six parameters as INSERT, plus `p_Trang_Thai_Chuyen VARCHAR(8000)` as the seventh parameter. **MySQL requires all seven arguments; pass NULL explicitly to retain the current value of an optional field.** The trip ID is mandatory and cannot be changed. This is a partial-update convention, not a SQL NULL assignment to the column.

| Current status | Permitted actions |
|---|---|
| CHO_XUAT_PHAT | Edit plan, start trip, or cancel unused plan |
| DANG_CHAY | Confirm arrival; no plan changes |
| DA_DEN | No update |
| DA_HUY | No update |

The procedure rejects invalid transitions and no-op edits. It does not permit changing a route or canceling a trip with assigned orders. For an awaiting or departing trip, it validates the effective branch, driver and vehicle assignments, and checks total package weight and volume against vehicle capacity. The load is the sum of all packages of the orders linked to that trip. The vehicle volume is length × width × height. It allows an unchanged planned departure in the past (e.g., when a trip is late), but rejects a newly entered past planned departure.

When a trip starts, the procedure rejects another active trip using the same driver or vehicle and checks unfinished direct-delivery assignments. It records the actual departure using `SYSDATE(6)`. When arrival is confirmed, it verifies that the current time is strictly later than actual departure. The actual departure is preserved. Arrival and cancellation do not revalidate an inactive branch or driver because they close an existing activity rather than assign new work.

```sql
-- Reschedule only.
CALL sp_CapNhatChuyenXe(9001, DATE_ADD(NOW(6), INTERVAL 2 DAY),
                       NULL, NULL, NULL, NULL, NULL);
-- Start a trip (run only when the driver and vehicle are available).
CALL sp_CapNhatChuyenXe(9001, NULL, NULL, NULL, NULL, NULL, 'DANG_CHAY');
-- Confirm arrival in a separate call after departure.
CALL sp_CapNhatChuyenXe(9001, NULL, NULL, NULL, NULL, NULL, 'DA_DEN');
```

Returns a row containing `Ma_Chuyen`, `Trang_Thai_Chuyen`, and `Thong_Bao`.

## 5. DELETE — `sp_XoaChuyenXe`

Takes one input, `p_Ma_Chuyen INT`. It removes an unused plan created by mistake, not historical transport records. Deletion is allowed only if the trip exists, has status `CHO_XUAT_PHAT`, has no actual departure timestamp, and has no associated rows in `VAN_CHUYEN_TREN`. It never deletes linked orders or packages. A canceled or completed trip is retained for audit history.

```sql
-- Create a separate, unused trip before demonstrating deletion.
CALL sp_ThemChuyenXe(9002, DATE_ADD(NOW(6), INTERVAL 1 DAY),
                    1, 2, '51C-12345', 10);
CALL sp_XoaChuyenXe(9002);
```

Returns a row containing `Ma_Chuyen` and `Thong_Bao`.

## 6. Errors, transactions and concurrency

Every business validation uses `SIGNAL SQLSTATE '45000'` with a custom `MYSQL_ERRNO` and a specific Vietnamese `MESSAGE_TEXT`. The procedures preserve the original 32 distinct application error codes (52001–52015, 52101–52114, and 52201–52203). The client can use the numeric code or display the message. Native database exceptions are propagated using `RESIGNAL`.

Each call owns a transaction. Call it outside an existing transaction. `SET TRANSACTION ISOLATION LEVEL REPEATABLE READ` is executed before `START TRANSACTION` to reject an already active transaction (MySQL error 1568). The exception handler rolls back only when the routine has started its own transaction. Successful operations commit before returning the confirmation row. The locking reads use `FOR UPDATE`; no-row lookups are handled by a `NOT FOUND` handler, with initially NULL local variables checked afterward. The schema's existing foreign keys and functional unique indexes remain the final database-level safeguards. Deadlocks or lock timeouts are possible with concurrent operations; clients should handle these errors and may retry after rollback.

These procedures do not replace semantic triggers needed to enforce constraints across all direct DML paths. For instance, changes to packages or direct-delivery assignments after a trip starts require additional protection outside Section 2.1.

## 7. Demonstration and test plan

Run tests individually after creating reference data (Section 1.2). Example IDs and vehicle registrations are placeholders, not existing records. The expected outcomes below are a test plan, not actual execution results.

| Test | Expected result |
|---|---|
| Insert valid planned trip | Success, CHO_XUAT_PHAT, NULL actual departure |
| Repeat insert with same ID | 52002 |
| Insert with past departure | 52003 |
| Insert with identical origin and destination | 52006 |
| Insert with nonexistent origin | 52007 |
| Insert with inactive driver | 52012 |
| Insert with vehicle assigned to another driver | 52015 |
| Update nonexistent trip | 52101 |
| Awaiting trip directly to DA_DEN | 52104 |
| All optional update arguments NULL | 52105 |
| Modify plan of running trip | 52106 |
| Change route of trip with assigned orders | 52107 |
| Cancel trip with assigned orders | 52108 |
| Start/update overloaded trip | 52109 or 52110 |
| Start trip sharing an active driver/vehicle | 52111 or 52112 (first matching validation) |
| Start trip with unfinished direct-delivery assignment | 52113 |
| Confirm arrival with a valid earlier departure | Success, DA_DEN |
| Delete unused waiting trip | Success |
| Delete running or completed trip | 52202 |
| Delete waiting trip with assigned orders | 52203 |
| Call inside an active transaction | Native error 1568; caller's transaction is not committed or rolled back by the routine |

For example, with valid reference data:

```sql
CALL sp_ThemChuyenXe(9010, DATE_ADD(NOW(6), INTERVAL 1 DAY),
                    1, 1, '51C-12345', 10); -- expected 52006
CALL sp_CapNhatChuyenXe(9001, NULL, NULL, NULL, NULL, NULL, 'INVALID');
-- expected 52103 if trip 9001 exists in a nonterminal state
```

## 8. Migration decisions and limitations

- The schema is unchanged. `DATETIME(6)` replaces `DATETIME2(7)` and `CALL` replaces `EXEC`. Named/default T-SQL parameters are replaced with positional MySQL arguments.
- `THROW`, `TRY...CATCH`, and SQL Server locking hints are replaced with `SIGNAL`, `DECLARE ... HANDLER`, `RESIGNAL`, and locking reads. `SYSDATE(6)` follows the server/session time configuration; use a consistent session time zone in the application.
- The original ownership rule (vehicle must belong to the assigned driver) and restrictions on canceling/rerouting/deleting trips are retained as project-level policies.
- The schema has no separate arrival time or planned end time. Full interval-overlap validation and storing actual arrival are not possible without additional schema attributes; these were intentionally not added.
- The SQL was statically compared with the uploaded original and the MySQL Section 1.1 schema. No MySQL server is available in the authoring environment, so compilation, execution, and concurrency tests remain to be performed.

MySQL reference: [SET TRANSACTION](https://dev.mysql.com/doc/refman/8.0/en/set-transaction.html), [Locking Reads](https://dev.mysql.com/doc/refman/8.0/en/innodb-locking-reads.html), [SELECT INTO](https://dev.mysql.com/doc/refman/8.0/en/select-into.html).
