// 3.1 - Thêm / sửa / xoá chuyến xe.
// Thêm, sửa, xoá BẮT BUỘC đi qua 3 thủ tục của câu 2.1; route này không viết INSERT/UPDATE/DELETE.
const express = require('express');
const { pool, callProcedure } = require('../db');
const { InputError, asyncRoute } = require('../errors');

const router = express.Router();

const TRANG_THAI = ['CHO_XUAT_PHAT', 'DANG_CHAY', 'DA_DEN', 'DA_HUY'];

// ---------- Kiểm tra kiểu dữ liệu ở server (luật nghiệp vụ do thủ tục kiểm tra) ----------
function isBlank(v) {
  return v === undefined || v === null || (typeof v === 'string' && v.trim() === '');
}

// Số nguyên dương; trả về null nếu bỏ trống (để thủ tục tự báo lỗi "không được để trống").
function optInt(value, field, label) {
  if (isBlank(value)) return null;
  const s = String(value).trim();
  if (!/^\d+$/.test(s) || Number(s) <= 0 || Number(s) > 2147483647) {
    throw new InputError(`${label} phải là số nguyên dương.`, field);
  }
  return Number(s);
}

// Nhận 'YYYY-MM-DDTHH:MM' (input datetime-local) hoặc 'YYYY-MM-DD HH:MM[:SS]'.
// Giữ nguyên giờ địa phương, không đổi múi giờ.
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

function optText(value, field, label, maxLen) {
  if (isBlank(value)) return null;
  const s = String(value).trim();
  if (s.length > maxLen) throw new InputError(`${label} tối đa ${maxLen} ký tự.`, field);
  return s;
}

function parseMaChuyen(req) {
  const ma = optInt(req.params.ma, 'maChuyen', 'Mã chuyến xe');
  if (ma === null) throw new InputError('Thiếu mã chuyến xe.', 'maChuyen');
  return ma;
}

// ---------- Đọc dữ liệu (chỉ để hiển thị / nạp form) ----------
const SELECT_CHUYEN = `
  SELECT cx.Ma_Chuyen, cx.Trang_Thai_Chuyen, cx.Thoi_Gian_Du_Kien, cx.Thoi_Gian_Thuc_Te,
         cx.Ma_Buu_Cuc_Xuat_Phat, bd.Ten_Buu_Cuc AS Ten_Buu_Cuc_Xuat_Phat,
         cx.Ma_Buu_Cuc_Den_Dich, bc.Ten_Buu_Cuc AS Ten_Buu_Cuc_Den_Dich,
         cx.Bien_So_Xe_Su_Dung, cx.Ma_Tai_Xe_Phan_Cong, nd.Ho_Ten AS Ten_Tai_Xe,
         (SELECT COUNT(*) FROM VAN_CHUYEN_TREN v WHERE v.Ma_Chuyen = cx.Ma_Chuyen) AS So_Don_Hang
  FROM CHUYEN_XE AS cx
  JOIN BUU_CUC AS bd ON bd.Ma_Buu_Cuc = cx.Ma_Buu_Cuc_Xuat_Phat
  JOIN BUU_CUC AS bc ON bc.Ma_Buu_Cuc = cx.Ma_Buu_Cuc_Den_Dich
  JOIN NGUOI_DUNG AS nd ON nd.Ma_Nguoi_Dung = cx.Ma_Tai_Xe_Phan_Cong`;

// GET /api/chuyen-xe  - danh sách ngắn để chọn sửa/xoá trên màn hình 3.1
// (màn hình danh sách đầy đủ có tìm kiếm là 3.2, dùng sp_TraCuuChuyenXe).
router.get('/', asyncRoute(async (req, res) => {
  const [rows] = await pool.query(`${SELECT_CHUYEN} ORDER BY cx.Ma_Chuyen`);
  res.json({ ok: true, data: rows });
}));

// GET /api/chuyen-xe/ma-goi-y - gợi ý mã chuyến mới cho form thêm
router.get('/ma-goi-y', asyncRoute(async (req, res) => {
  const [rows] = await pool.query('SELECT COALESCE(MAX(Ma_Chuyen), 0) + 1 AS Ma_Goi_Y FROM CHUYEN_XE');
  res.json({ ok: true, data: rows[0] });
}));

// GET /api/chuyen-xe/:ma - một chuyến (nạp lên form sửa)
router.get('/:ma(\\d+)', asyncRoute(async (req, res) => {
  const ma = parseMaChuyen(req);
  const [rows] = await pool.query(`${SELECT_CHUYEN} WHERE cx.Ma_Chuyen = ?`, [ma]);
  if (rows.length === 0) {
    return res.status(404).json({ ok: false, code: 404, message: `Không tìm thấy chuyến xe ${ma}.` });
  }
  res.json({ ok: true, data: rows[0] });
}));

// ---------- Ghi dữ liệu: chỉ qua thủ tục 2.1 ----------

// POST /api/chuyen-xe  → sp_ThemChuyenXe
router.post('/', asyncRoute(async (req, res) => {
  const b = req.body || {};
  const params = [
    optInt(b.maChuyen, 'maChuyen', 'Mã chuyến xe'),
    optDateTime(b.thoiGianDuKien, 'thoiGianDuKien', 'Thời gian xuất phát dự kiến'),
    optInt(b.buuCucXuatPhat, 'buuCucXuatPhat', 'Bưu cục xuất phát'),
    optInt(b.buuCucDen, 'buuCucDen', 'Bưu cục đích'),
    optText(b.bienSo, 'bienSo', 'Biển số xe', 20),
    optInt(b.taiXe, 'taiXe', 'Tài xế'),
  ];
  const rows = await callProcedure('sp_ThemChuyenXe', params);
  res.status(201).json({ ok: true, data: rows[0], message: rows[0] && rows[0].Thong_Bao });
}));

// PUT /api/chuyen-xe/:ma  → sp_CapNhatChuyenXe (7 tham số; trường không gửi = NULL = giữ nguyên)
router.put('/:ma(\\d+)', asyncRoute(async (req, res) => {
  const ma = parseMaChuyen(req);
  const b = req.body || {};
  let trangThai = optText(b.trangThai, 'trangThai', 'Trạng thái', 20);
  if (trangThai !== null) {
    trangThai = trangThai.toUpperCase();
    if (!TRANG_THAI.includes(trangThai)) {
      throw new InputError(`Trạng thái phải là một trong: ${TRANG_THAI.join(', ')}.`, 'trangThai');
    }
  }
  const params = [
    ma,
    optDateTime(b.thoiGianDuKien, 'thoiGianDuKien', 'Thời gian xuất phát dự kiến'),
    optInt(b.buuCucXuatPhat, 'buuCucXuatPhat', 'Bưu cục xuất phát'),
    optInt(b.buuCucDen, 'buuCucDen', 'Bưu cục đích'),
    optText(b.bienSo, 'bienSo', 'Biển số xe', 20),
    optInt(b.taiXe, 'taiXe', 'Tài xế'),
    trangThai,
  ];
  const rows = await callProcedure('sp_CapNhatChuyenXe', params);
  res.json({ ok: true, data: rows[0], message: rows[0] && rows[0].Thong_Bao });
}));

// DELETE /api/chuyen-xe/:ma  → sp_XoaChuyenXe
router.delete('/:ma(\\d+)', asyncRoute(async (req, res) => {
  const ma = parseMaChuyen(req);
  const rows = await callProcedure('sp_XoaChuyenXe', [ma]);
  res.json({ ok: true, data: rows[0], message: rows[0] && rows[0].Thong_Bao });
}));

module.exports = router;
