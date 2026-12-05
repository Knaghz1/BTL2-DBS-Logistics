// 3.3 - Thống kê tải trọng chuyến xe (gọi sp_ThongKeTaiTrongChuyenXe - câu 2.3)
// và thống kê COD chờ đối soát khách hàng (gọi fn_TinhTongTienCODChuaDoiSoatKH - câu 2.4).
const express = require('express');
const { pool, callProcedure } = require('../db');
const { InputError, asyncRoute } = require('../errors');

const router = express.Router();

const TRANG_THAI = ['CHO_XUAT_PHAT', 'DANG_CHAY', 'DA_DEN', 'DA_HUY'];

function isBlank(v) {
    return v === undefined || v === null || (typeof v === 'string' && v.trim() === '');
}

function optIntNonNeg(value, field, label) {
    if (isBlank(value)) return null;
    const s = String(value).trim();
    if (!/^\d+$/.test(s) || Number(s) > 2147483647) {
        throw new InputError(`${label} phải là số nguyên không âm.`, field);
    }
    return Number(s);
}

function optPercent(value, field, label) {
    if (isBlank(value)) return null;
    const s = String(value).trim();
    const n = Number(s);
    if (!Number.isFinite(n) || n < 0 || n > 100) {
        throw new InputError(`${label} phải nằm trong khoảng từ 0 đến 100.`, field);
    }
    return n;
}

function optDateTime(value, field, label) {
    if (isBlank(value)) return null;
    const m = String(value).trim().match(/^(\d{4})-(\d{2})-(\d{2})[T ](\d{2}):(\d{2})(?::(\d{2}))?$/);
    if (!m) throw new InputError(`${label} không đúng định dạng ngày giờ.`, field);
    const [, y, mo, d, h, mi, s = '00'] = m;
    const dt = new Date(Number(y), Number(mo) - 1, Number(d), Number(h), Number(mi), Number(s));
    if (dt.getFullYear() !== Number(y) || dt.getMonth() !== Number(mo) - 1 || dt.getDate() !== Number(d)
        || Number(h) > 23 || Number(mi) > 59 || Number(s) > 59) {
        throw new InputError(`${label} không phải ngày giờ có thật.`, field);
    }
    return `${y}-${mo}-${d} ${h}:${mi}:${s}`;
}

// GET /api/thong-ke/tai-trong → CALL sp_ThongKeTaiTrongChuyenXe(?, ?, ?, ?, ?)
router.get('/tai-trong', asyncRoute(async (req, res) => {
    const q = req.query || {};
    let trangThai = isBlank(q.trangThai) ? null : String(q.trangThai).trim().toUpperCase();
    if (trangThai !== null && !TRANG_THAI.includes(trangThai)) {
        throw new InputError(`Trạng thái phải là một trong: ${TRANG_THAI.join(', ')}.`, 'trangThai');
    }

    const tuNgay = optDateTime(q.tuNgay, 'tuNgay', 'Từ ngày');
    const denNgay = optDateTime(q.denNgay, 'denNgay', 'Đến ngày');
    if (tuNgay && denNgay && tuNgay > denNgay) {
        throw new InputError('Thời điểm "Từ ngày" không được lớn hơn "Đến ngày".', 'tuNgay');
    }

    const soDonToiThieu = optIntNonNeg(q.soDonToiThieu, 'soDonToiThieu', 'Số đơn tối thiểu');
    const tyLeTaiToiThieu = optPercent(q.tyLeTaiToiThieu, 'tyLeTaiToiThieu', 'Tỷ lệ tải tối thiểu');

    const rows = await callProcedure('sp_ThongKeTaiTrongChuyenXe', [
        trangThai,
        tuNgay,
        denNgay,
        soDonToiThieu,
        tyLeTaiToiThieu,
    ]);
    res.json({ ok: true, data: rows });
}));

// GET /api/thong-ke/cod-khach-hang → Minh họa hàm fn_TinhTongTienCODChuaDoiSoatKH (câu 2.4)
router.get('/cod-khach-hang', asyncRoute(async (req, res) => {
    const [rows] = await pool.query(`
    SELECT
      kh.Ma_Nguoi_Dung AS Ma_Khach_Hang,
      nd.Ho_Ten AS Ten_Khach_Hang,
      nd.So_Dien_Thoai,
      kh.Diem_Tich_Luy,
      fn_TinhTongTienCODChuaDoiSoatKH(kh.Ma_Nguoi_Dung) AS Tien_COD_Cho_Doi_Soat
    FROM KHACH_HANG AS kh
    JOIN NGUOI_DUNG AS nd ON nd.Ma_Nguoi_Dung = kh.Ma_Nguoi_Dung
    ORDER BY Tien_COD_Cho_Doi_Soat DESC, kh.Ma_Nguoi_Dung ASC
  `);
    res.json({ ok: true, data: rows });
}));

module.exports = router;