// Danh mục dùng cho các ô chọn (combobox). Dùng chung cho 3.1 và 3.2.
const express = require('express');
const { pool } = require('../db');
const { asyncRoute } = require('../errors');

const router = express.Router();

// GET /api/danh-muc/buu-cuc
router.get('/buu-cuc', asyncRoute(async (req, res) => {
  const [rows] = await pool.query(
    `SELECT Ma_Buu_Cuc, Ten_Buu_Cuc, Dia_Chi, Trang_Thai_Hoat_Dong
     FROM BUU_CUC ORDER BY Ma_Buu_Cuc`);
  res.json({ ok: true, data: rows });
}));

// GET /api/danh-muc/tai-xe
router.get('/tai-xe', asyncRoute(async (req, res) => {
  const [rows] = await pool.query(
    `SELECT tx.Ma_Nguoi_Dung AS Ma_Tai_Xe, nd.Ho_Ten, tx.Trang_Thai_HD
     FROM TAI_XE AS tx JOIN NGUOI_DUNG AS nd ON nd.Ma_Nguoi_Dung = tx.Ma_Nguoi_Dung
     ORDER BY tx.Ma_Nguoi_Dung`);
  res.json({ ok: true, data: rows });
}));

// GET /api/danh-muc/phuong-tien  (mỗi xe gắn với đúng một tài xế điều khiển)
router.get('/phuong-tien', asyncRoute(async (req, res) => {
  const [rows] = await pool.query(
    `SELECT Bien_So_Xe, Loai_Phuong_Tien, Tai_Trong, Ma_Tai_Xe_Dieu_Khien
     FROM PHUONG_TIEN ORDER BY Bien_So_Xe`);
  res.json({ ok: true, data: rows });
}));

module.exports = router;
