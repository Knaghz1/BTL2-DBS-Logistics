// Tiện ích giao diện dùng chung: thanh menu, thông báo, hộp xác nhận, định dạng dữ liệu.
import { api } from './api.js';

const MENU = [
  { href: 'chuyen-xe.html', label: '3.1 Quản lý chuyến xe' },
  { href: 'tra-cuu.html', label: '3.2 Tra cứu chuyến xe' },
  { href: 'thong-ke.html', label: '3.3 Thống kê tải trọng' },
];

/** Vẽ thanh tiêu đề + menu và hiển thị trạng thái kết nối CSDL. */
export function renderHeader() {
  const current = location.pathname.split('/').pop() || 'chuyen-xe.html';
  const header = document.createElement('header');
  header.className = 'app-header';
  header.innerHTML = `
    <div class="brand">Logistics · BTL2 Hệ CSDL</div>
    <nav>${MENU.map((m) => `<a href="${m.href}" class="${m.href === current ? 'active' : ''}">${m.label}</a>`).join('')}</nav>
    <div class="db-status" id="db-status"><span class="dot"></span><span>Đang kết nối CSDL…</span></div>`;
  document.body.prepend(header);

  const status = header.querySelector('#db-status');
  api('GET', '/api/health')
    .then(({ data }) => {
      status.classList.add('ok');
      status.lastElementChild.textContent = `${data.db} · MySQL ${data.version.split('-')[0]}`;
    })
    .catch((err) => {
      status.classList.add('error');
      status.lastElementChild.textContent = 'Chưa kết nối CSDL';
      status.title = err.message;
    });
}

/** Thông báo nổi ở góc màn hình. type: 'success' | 'error' */
export function toast(message, type = 'success') {
  let area = document.querySelector('.toast-area');
  if (!area) {
    area = document.createElement('div');
    area.className = 'toast-area';
    document.body.append(area);
  }
  const el = document.createElement('div');
  el.className = `toast ${type}`;
  el.textContent = message;
  area.append(el);
  setTimeout(() => el.remove(), type === 'error' ? 7000 : 4000);
}

/** Hộp xác nhận. Trả về Promise<boolean>. */
export function confirmDialog({ title, html, okText = 'Đồng ý', danger = false }) {
  return new Promise((resolve) => {
    const dlg = document.createElement('dialog');
    dlg.className = 'confirm';
    dlg.innerHTML = `
      <div class="dialog-head"><h2>${escapeHtml(title)}</h2></div>
      <div class="dialog-body">${html}</div>
      <div class="dialog-foot">
        <button class="btn" value="cancel">Huỷ bỏ</button>
        <button class="btn ${danger ? 'btn-danger' : 'btn-primary'}" value="ok">${escapeHtml(okText)}</button>
      </div>`;
    document.body.append(dlg);
    const close = (result) => { dlg.close(); dlg.remove(); resolve(result); };
    dlg.querySelector('[value=ok]').addEventListener('click', () => close(true));
    dlg.querySelector('[value=cancel]').addEventListener('click', () => close(false));
    dlg.addEventListener('cancel', (e) => { e.preventDefault(); close(false); });
    dlg.showModal();
    dlg.querySelector('[value=cancel]').focus();
  });
}

export function escapeHtml(value) {
  return String(value ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
}

/** Nội dung lỗi dạng "Lỗi 52006: ..." */
export function errorText(err) {
  const code = err.code && err.code !== 'INPUT' ? `Lỗi ${err.code}: ` : '';
  return `${code}${err.message}`;
}

export const TRANG_THAI_LABEL = {
  CHO_XUAT_PHAT: 'Chờ xuất phát',
  DANG_CHAY: 'Đang chạy',
  DA_DEN: 'Đã đến',
  DA_HUY: 'Đã huỷ',
};

export function badge(trangThai) {
  return `<span class="badge ${escapeHtml(trangThai)}">${escapeHtml(TRANG_THAI_LABEL[trangThai] || trangThai)}</span>`;
}

/** 'YYYY-MM-DD HH:MM:SS[.ffffff]' → 'dd/mm/yyyy hh:mm' */
export function formatDateTime(value) {
  if (!value) return '';
  const m = String(value).match(/^(\d{4})-(\d{2})-(\d{2})[ T](\d{2}):(\d{2})/);
  return m ? `${m[3]}/${m[2]}/${m[1]} ${m[4]}:${m[5]}` : String(value);
}

/** 'YYYY-MM-DD HH:MM:SS' → giá trị cho <input type="datetime-local"> ('YYYY-MM-DDTHH:MM') */
export function toInputDateTime(value) {
  if (!value) return '';
  const m = String(value).match(/^(\d{4}-\d{2}-\d{2})[ T](\d{2}:\d{2})/);
  return m ? `${m[1]}T${m[2]}` : '';
}

/** Thời điểm hiện tại theo giờ máy, dạng 'YYYY-MM-DDTHH:MM' */
export function nowInputDateTime() {
  const d = new Date();
  const p = (n) => String(n).padStart(2, '0');
  return `${d.getFullYear()}-${p(d.getMonth() + 1)}-${p(d.getDate())}T${p(d.getHours())}:${p(d.getMinutes())}`;
}

export function formatNumber(value) {
  return Number(value).toLocaleString('vi-VN');
}

export const LOAI_XE_LABEL = { XE_TAI: 'Xe tải', XE_VAN: 'Xe van', XE_MAY: 'Xe máy' };
