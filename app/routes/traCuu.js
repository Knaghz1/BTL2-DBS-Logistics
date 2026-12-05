// 3.2 - Tra cứu chuyến xe qua thủ tục sp_TraCuuChuyenXe (2.3).
const express = require('express');
const { callProcedure } = require('../db');
const { InputError, asyncRoute } = require('../errors');

const router = express.Router();

const TRANG_THAI = ['CHO_XUAT_PHAT', 'DANG_CHAY', 'DA_DEN', 'DA_HUY'];
const MAX_INT = 2147483647;

function isBlank(v) {
  return v === undefined || v === null || (typeof v === 'string' && v.trim() === '');
}

function optInt(value, field, label) {
  if (isBlank(value)) return null;
  const s = String(value).trim();
  if (!/^\d+$/.test(s) || Number(s) <= 0 || Number(s) > MAX_INT) {
    throw new InputError(`${label} phải là số nguyên dương.`, field);
  }
  return Number(s);
}

function optText(value, field, label, maxLen) {
  if (isBlank(value)) return null;
  const s = String(value).trim();
  if (s.length > maxLen) {
    throw new InputError(`${label} tối đa ${maxLen} ký tự.`, field);
  }
  return s;
}

// GET /api/chuyen-xe/tra-cuu?trangThai=...&buuCucXuatPhat=...&buuCucDen=...&tuKhoa=...
router.get('/', asyncRoute(async (req, res) => {
  const q = req.query || {};

  let trangThai = optText(q.trangThai, 'trangThai', 'Trạng thái', 20);
  if (trangThai !== null) {
    trangThai = trangThai.toUpperCase();
    if (!TRANG_THAI.includes(trangThai)) {
      throw new InputError(`Trạng thái phải là một trong: ${TRANG_THAI.join(', ')}.`, 'trangThai');
    }
  }

  const buuCucXuatPhat = optInt(q.buuCucXuatPhat, 'buuCucXuatPhat', 'Bưu cục xuất phát');
  const buuCucDen = optInt(q.buuCucDen, 'buuCucDen', 'Bưu cục đích');
  const tuKhoa = optText(q.tuKhoa, 'tuKhoa', 'Từ khoá', 100);

  const rows = await callProcedure('sp_TraCuuChuyenXe', [
    trangThai,
    buuCucXuatPhat,
    buuCucDen,
    tuKhoa,
  ]);

  res.json({ ok: true, data: rows });
}));

module.exports = router;
