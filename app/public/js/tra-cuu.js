// Màn hình 3.2 - Tra cứu chuyến xe: tìm kiếm, lọc, sắp xếp qua sp_TraCuuChuyenXe
// và dùng lại form thêm/sửa/xoá từ chuyen-xe-form.js.
import { api } from './api.js';
import {
  renderHeader, badge, escapeHtml, formatDateTime, formatNumber, errorText,
  TRANG_THAI_LABEL, LOAI_XE_LABEL,
} from './ui.js';
import { moFormChuyenXe, xoaChuyenXe, caiDat, datKiemTraGiaoDien } from './chuyen-xe-form.js';

renderHeader();

const form = document.querySelector('#form-tra-cuu');
const inputTuKhoa = document.querySelector('#f-tuKhoa');
const selTrangThai = document.querySelector('#f-trangThai');
const selBuuCucDi = document.querySelector('#f-buuCucXuatPhat');
const selBuuCucDen = document.querySelector('#f-buuCucDen');
const hopLoi = document.querySelector('#tra-cuu-error');

const tbody = document.querySelector('#bang-tra-cuu tbody');
const headers = [...document.querySelectorAll('#bang-tra-cuu th.sortable')];
const tomTat = document.querySelector('#tom-tat');
const selSapXep = document.querySelector('#sap-xep');
const oKiemTra = document.querySelector('#kiem-tra-giao-dien');

const TRANG_THAI_TX_LABEL = {
  HOAT_DONG: 'Hoạt động',
  CHO_DUYET: 'Chờ duyệt',
  NGUNG_HOAT_DONG: 'Ngừng hoạt động',
};

let danhSach = [];
let sortKey = 'Thoi_Gian_Du_Kien';
let sortDir = 'desc';
let maNoiBatHienTai = null;
let requestSeq = 0;
let debounceTimer = null;

// Đồng bộ công tắc kiểm tra giao diện với màn hình 3.1.
oKiemTra.checked = caiDat.kiemTraGiaoDien;
oKiemTra.addEventListener('change', () => {
  datKiemTraGiaoDien(oKiemTra.checked);
  veBang();
});

// Nút "+ Thêm chuyến xe" dùng lại form 3.1.
document.querySelector('#btn-them').addEventListener('click', () => {
  moFormChuyenXe({ onSaved: (kq) => taiLai(kq.Ma_Chuyen) });
});

// Khởi tạo danh sách chọn trạng thái.
selTrangThai.innerHTML = '<option value="">-- Tất cả trạng thái --</option>' + Object.entries(TRANG_THAI_LABEL)
  .map(([k, v]) => `<option value="${k}">${escapeHtml(v)}</option>`)
  .join('');

// Nạp danh mục bưu cục cho hai ô lọc tuyến.
async function taiDanhMucBuuCuc() {
  try {
    const { data } = await api('GET', '/api/danh-muc/buu-cuc');
    const options = '<option value="">-- Tất cả bưu cục --</option>' + data.map((bc) => {
      const ngung = bc.Trang_Thai_Hoat_Dong !== 'HOAT_DONG';
      return `<option value="${bc.Ma_Buu_Cuc}">${bc.Ma_Buu_Cuc} – ${escapeHtml(bc.Ten_Buu_Cuc)}${ngung ? ' (ngừng)' : ''}</option>`;
    }).join('');
    selBuuCucDi.innerHTML = options;
    selBuuCucDen.innerHTML = options;
  } catch (err) {
    hienLoi(err);
  }
}

function hienLoi(err) {
  if (!err) {
    hopLoi.hidden = true;
    hopLoi.innerHTML = '';
    return;
  }
  const code = err.code && err.code !== 'INPUT' ? `<span class="code">Lỗi ${escapeHtml(err.code)}</span>` : '';
  hopLoi.innerHTML = `${code}${escapeHtml(err.message)}`;
  hopLoi.hidden = false;
}

function taoQueryString() {
  const qs = new URLSearchParams();
  const tuKhoa = inputTuKhoa.value.trim();
  if (tuKhoa) qs.set('tuKhoa', tuKhoa);
  if (selTrangThai.value) qs.set('trangThai', selTrangThai.value);
  if (selBuuCucDi.value) qs.set('buuCucXuatPhat', selBuuCucDi.value);
  if (selBuuCucDen.value) qs.set('buuCucDen', selBuuCucDen.value);
  return qs.toString();
}

async function taiLai(maNoiBat = null) {
  const seq = ++requestSeq;
  maNoiBatHienTai = maNoiBat;
  hienLoi(null);
  try {
    const qs = taoQueryString();
    const url = qs ? `/api/chuyen-xe/tra-cuu?${qs}` : '/api/chuyen-xe/tra-cuu';
    const res = await api('GET', url);
    if (seq !== requestSeq) return;
    danhSach = res.data || [];
    veBang();
  } catch (err) {
    if (seq !== requestSeq) return;
    hienLoi(err);
    danhSach = [];
    tbody.innerHTML = `<tr><td colspan="8" class="empty">${escapeHtml(errorText(err))}</td></tr>`;
    tomTat.innerHTML = '';
  }
}

// ---------- Sắp xếp ----------
function giaTriSapXep(cx, key) {
  switch (key) {
    case 'Ma_Chuyen':
    case 'Tai_Trong_Toi_Da_Kg':
      return Number(cx[key]);
    case 'tuyen':
      return `${cx.Ten_Buu_Cuc_Xuat_Phat} → ${cx.Ten_Buu_Cuc_Den_Dich}`;
    case 'Trang_Thai_Chuyen': {
      const order = { CHO_XUAT_PHAT: 1, DANG_CHAY: 2, DA_DEN: 3, DA_HUY: 4 };
      return order[cx.Trang_Thai_Chuyen] ?? 99;
    }
    default:
      return cx[key];
  }
}

function danhSachDaSapXep() {
  const dir = sortDir === 'asc' ? 1 : -1;
  return [...danhSach].sort((a, b) => {
    const va = giaTriSapXep(a, sortKey);
    const vb = giaTriSapXep(b, sortKey);
    const aNull = va === null || va === undefined || va === '';
    const bNull = vb === null || vb === undefined || vb === '';
    if (aNull && bNull) return Number(b.Ma_Chuyen) - Number(a.Ma_Chuyen);
    if (aNull) return 1;
    if (bNull) return -1;

    let cmp = 0;
    if (typeof va === 'number' && typeof vb === 'number') cmp = va - vb;
    else cmp = String(va).localeCompare(String(vb), 'vi', { numeric: true, sensitivity: 'base' });
    if (cmp !== 0) return cmp * dir;
    return (Number(a.Ma_Chuyen) - Number(b.Ma_Chuyen)) * dir;
  });
}

function capNhatTrangThaiSapXepUI() {
  const value = `${sortKey}:${sortDir}`;
  if ([...selSapXep.options].some((o) => o.value === value)) {
    selSapXep.value = value;
  }
  headers.forEach((th) => {
    const isCurrent = th.dataset.sort === sortKey;
    th.classList.toggle('active', isCurrent);
    th.setAttribute('aria-sort', isCurrent ? (sortDir === 'asc' ? 'ascending' : 'descending') : 'none');
    const icon = th.querySelector('.sort-icon');
    if (icon) icon.textContent = isCurrent ? (sortDir === 'asc' ? '▲' : '▼') : '⇅';
  });
}

// ---------- Hiển thị bảng ----------
function lyDoKhongSua(cx) {
  if (cx.Trang_Thai_Chuyen === 'DA_DEN') return 'Chuyến đã đến đích, không sửa được.';
  if (cx.Trang_Thai_Chuyen === 'DA_HUY') return 'Chuyến đã huỷ, không sửa được.';
  return '';
}

function lyDoKhongXoa(cx) {
  if (cx.Trang_Thai_Chuyen !== 'CHO_XUAT_PHAT') {
    return 'Chỉ xoá được chuyến đang chờ xuất phát; chuyến khác cần giữ lại để đối chiếu lịch sử.';
  }
  return '';
}

function veBang() {
  capNhatTrangThaiSapXepUI();

  const dem = {};
  danhSach.forEach((cx) => { dem[cx.Trang_Thai_Chuyen] = (dem[cx.Trang_Thai_Chuyen] || 0) + 1; });
  tomTat.innerHTML = `<span class="chip">Tìm thấy: <b>${danhSach.length}</b> chuyến</span>` + Object.keys(TRANG_THAI_LABEL)
    .map((s) => `<span class="chip">${TRANG_THAI_LABEL[s]}: <b>${dem[s] || 0}</b></span>`).join('');

  const rows = danhSachDaSapXep();
  if (rows.length === 0) {
    const coLoc = Boolean(taoQueryString());
    tbody.innerHTML = `<tr><td colspan="8" class="empty">${
      coLoc ? 'Không có chuyến xe nào phù hợp với điều kiện lọc.' : 'Chưa có chuyến xe nào. Bấm "+ Thêm chuyến xe" để tạo mới.'
    }</td></tr>`;
    return;
  }

  const kiemTra = caiDat.kiemTraGiaoDien;
  const maNoiBat = maNoiBatHienTai;
  maNoiBatHienTai = null;

  tbody.innerHTML = rows.map((cx) => {
    const khongSua = kiemTra ? lyDoKhongSua(cx) : '';
    const khongXoa = kiemTra ? lyDoKhongXoa(cx) : '';
    const loaiXe = LOAI_XE_LABEL[cx.Loai_Phuong_Tien] || cx.Loai_Phuong_Tien;
    const taiXeNgung = cx.Trang_Thai_Tai_Xe && cx.Trang_Thai_Tai_Xe !== 'HOAT_DONG'
      ? ` · ${TRANG_THAI_TX_LABEL[cx.Trang_Thai_Tai_Xe] || cx.Trang_Thai_Tai_Xe}`
      : '';
    return `
    <tr data-ma="${cx.Ma_Chuyen}" class="${String(cx.Ma_Chuyen) === String(maNoiBat) ? 'highlight' : ''}">
      <td class="num"><b>${cx.Ma_Chuyen}</b></td>
      <td class="route">
        ${escapeHtml(cx.Ten_Buu_Cuc_Xuat_Phat)} → ${escapeHtml(cx.Ten_Buu_Cuc_Den_Dich)}
        <div class="sub">BC #${cx.Ma_Buu_Cuc_Xuat_Phat} → #${cx.Ma_Buu_Cuc_Den_Dich}</div>
      </td>
      <td>${formatDateTime(cx.Thoi_Gian_Du_Kien)}</td>
      <td>${cx.Thoi_Gian_Thuc_Te ? formatDateTime(cx.Thoi_Gian_Thuc_Te) : '<span class="sub">—</span>'}</td>
      <td>
        <b>${escapeHtml(cx.Bien_So_Xe_Su_Dung)}</b>
        <div class="sub">${escapeHtml(loaiXe)} · ${formatNumber(cx.Tai_Trong_Toi_Da_Kg)} kg · ${formatNumber(cx.The_Tich_Toi_Da_M3)} m³</div>
      </td>
      <td>
        ${escapeHtml(cx.Ten_Tai_Xe)} <span class="sub">#${cx.Ma_Tai_Xe_Phan_Cong}</span>
        <div class="sub">${escapeHtml(cx.SDT_Tai_Xe)}${escapeHtml(taiXeNgung)}</div>
      </td>
      <td>${badge(cx.Trang_Thai_Chuyen)}</td>
      <td>
        <div class="row-actions">
          <button class="btn btn-sm" data-sua="${cx.Ma_Chuyen}" ${khongSua ? 'disabled' : ''} title="${escapeHtml(khongSua || 'Sửa kế hoạch hoặc đổi trạng thái')}">Sửa</button>
          <button class="btn btn-sm btn-ghost-danger" data-xoa="${cx.Ma_Chuyen}" ${khongXoa ? 'disabled' : ''} title="${escapeHtml(khongXoa || 'Xoá chuyến xe')}">Xoá</button>
        </div>
      </td>
    </tr>`;
  }).join('');
}

// ---------- Sự kiện bộ lọc, sắp xếp và thao tác dòng ----------
form.addEventListener('submit', (e) => {
  e.preventDefault();
  clearTimeout(debounceTimer);
  taiLai();
});

[selTrangThai, selBuuCucDi, selBuuCucDen].forEach((sel) => {
  sel.addEventListener('change', () => {
    clearTimeout(debounceTimer);
    taiLai();
  });
});

inputTuKhoa.addEventListener('input', () => {
  clearTimeout(debounceTimer);
  debounceTimer = setTimeout(() => taiLai(), 300);
});

document.querySelector('#btn-dat-lai').addEventListener('click', () => {
  clearTimeout(debounceTimer);
  form.reset();
  taiLai();
});

headers.forEach((th) => {
  th.addEventListener('click', () => {
    const key = th.dataset.sort;
    if (sortKey === key) sortDir = sortDir === 'asc' ? 'desc' : 'asc';
    else {
      sortKey = key;
      sortDir = (key === 'Thoi_Gian_Du_Kien' || key === 'Thoi_Gian_Thuc_Te') ? 'desc' : 'asc';
    }
    veBang();
  });
});

selSapXep.addEventListener('change', () => {
  const [key, dir] = selSapXep.value.split(':');
  sortKey = key;
  sortDir = dir;
  veBang();
});

tbody.addEventListener('click', (e) => {
  const sua = e.target.closest('[data-sua]');
  const xoa = e.target.closest('[data-xoa]');
  if (sua) {
    moFormChuyenXe({ maChuyen: sua.dataset.sua, onSaved: (kq) => taiLai(kq.Ma_Chuyen) });
  }
  if (xoa) {
    const cx = danhSach.find((d) => String(d.Ma_Chuyen) === xoa.dataset.xoa);
    xoaChuyenXe(cx || xoa.dataset.xoa, { onDeleted: () => taiLai() });
  }
});

// Nạp dữ liệu ban đầu.
await taiDanhMucBuuCuc();
await taiLai();
