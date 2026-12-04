// Màn hình 3.1 - Quản lý chuyến xe: thêm / sửa / xoá qua thủ tục 2.1.
import { api } from './api.js';
import { renderHeader, badge, escapeHtml, formatDateTime, errorText, TRANG_THAI_LABEL } from './ui.js';
import { moFormChuyenXe, xoaChuyenXe, caiDat, datKiemTraGiaoDien } from './chuyen-xe-form.js';

renderHeader();

const tbody = document.querySelector('#bang-chuyen-xe tbody');
const tomTat = document.querySelector('#tom-tat');
const oKiemTra = document.querySelector('#kiem-tra-giao-dien');
let danhSach = [];

oKiemTra.checked = caiDat.kiemTraGiaoDien;
oKiemTra.addEventListener('change', () => {
  datKiemTraGiaoDien(oKiemTra.checked);
  veBang();
});

document.querySelector('#btn-them').addEventListener('click', () => moFormChuyenXe({ onSaved: (kq) => taiLai(kq.Ma_Chuyen) }));

async function taiLai(maNoiBat) {
  try {
    danhSach = (await api('GET', '/api/chuyen-xe')).data;
    veBang(maNoiBat);
  } catch (err) {
    tbody.innerHTML = `<tr><td colspan="9" class="empty">${escapeHtml(errorText(err))}</td></tr>`;
    tomTat.innerHTML = '';
  }
}

// Lý do không cho sửa / xoá (chỉ áp dụng khi bật kiểm tra phía giao diện).
function lyDoKhongSua(cx) {
  if (cx.Trang_Thai_Chuyen === 'DA_DEN') return 'Chuyến đã đến đích, không sửa được.';
  if (cx.Trang_Thai_Chuyen === 'DA_HUY') return 'Chuyến đã huỷ, không sửa được.';
  return '';
}
function lyDoKhongXoa(cx) {
  if (cx.Trang_Thai_Chuyen !== 'CHO_XUAT_PHAT') return 'Chỉ xoá được chuyến đang chờ xuất phát; chuyến khác cần giữ lại để đối chiếu lịch sử.';
  if (Number(cx.So_Don_Hang) > 0) return 'Chuyến đã được gán đơn hàng, không xoá được.';
  return '';
}

function veBang(maNoiBat) {
  const dem = {};
  danhSach.forEach((cx) => { dem[cx.Trang_Thai_Chuyen] = (dem[cx.Trang_Thai_Chuyen] || 0) + 1; });
  tomTat.innerHTML = `<span class="chip">Tổng: <b>${danhSach.length}</b></span>` + Object.keys(TRANG_THAI_LABEL)
    .map((s) => `<span class="chip">${TRANG_THAI_LABEL[s]}: <b>${dem[s] || 0}</b></span>`).join('');

  if (danhSach.length === 0) {
    tbody.innerHTML = '<tr><td colspan="9" class="empty">Chưa có chuyến xe nào. Bấm "Thêm chuyến xe" để tạo mới.</td></tr>';
    return;
  }
  const kiemTra = caiDat.kiemTraGiaoDien;
  tbody.innerHTML = danhSach.map((cx) => {
    const khongSua = kiemTra ? lyDoKhongSua(cx) : '';
    const khongXoa = kiemTra ? lyDoKhongXoa(cx) : '';
    return `
    <tr data-ma="${cx.Ma_Chuyen}" class="${String(cx.Ma_Chuyen) === String(maNoiBat) ? 'highlight' : ''}">
      <td class="num"><b>${cx.Ma_Chuyen}</b></td>
      <td class="route">${escapeHtml(cx.Ten_Buu_Cuc_Xuat_Phat)} → ${escapeHtml(cx.Ten_Buu_Cuc_Den_Dich)}</td>
      <td>${formatDateTime(cx.Thoi_Gian_Du_Kien)}</td>
      <td>${cx.Thoi_Gian_Thuc_Te ? formatDateTime(cx.Thoi_Gian_Thuc_Te) : '<span class="sub">—</span>'}</td>
      <td>${escapeHtml(cx.Bien_So_Xe_Su_Dung)}</td>
      <td>${escapeHtml(cx.Ten_Tai_Xe)} <span class="sub">#${cx.Ma_Tai_Xe_Phan_Cong}</span></td>
      <td class="num">${cx.So_Don_Hang}</td>
      <td>${badge(cx.Trang_Thai_Chuyen)}</td>
      <td class="actions">
        <button class="btn btn-sm" data-sua="${cx.Ma_Chuyen}" ${khongSua ? 'disabled' : ''} title="${escapeHtml(khongSua || 'Sửa kế hoạch hoặc đổi trạng thái')}">Sửa</button>
        <button class="btn btn-sm btn-ghost-danger" data-xoa="${cx.Ma_Chuyen}" ${khongXoa ? 'disabled' : ''} title="${escapeHtml(khongXoa || 'Xoá chuyến xe')}">Xoá</button>
      </td>
    </tr>`;
  }).join('');
}

tbody.addEventListener('click', (e) => {
  const sua = e.target.closest('[data-sua]');
  const xoa = e.target.closest('[data-xoa]');
  if (sua) moFormChuyenXe({ maChuyen: sua.dataset.sua, onSaved: (kq) => taiLai(kq.Ma_Chuyen) });
  if (xoa) {
    const cx = danhSach.find((d) => String(d.Ma_Chuyen) === xoa.dataset.xoa);
    xoaChuyenXe(cx, { onDeleted: () => taiLai() });
  }
});

// Mở thẳng form từ đường dẫn: chuyen-xe.html?them=1 hoặc chuyen-xe.html?sua=6
const params = new URLSearchParams(location.search);
await taiLai();
if (params.has('them')) moFormChuyenXe({ onSaved: (kq) => taiLai(kq.Ma_Chuyen) });
else if (params.get('sua')) moFormChuyenXe({ maChuyen: params.get('sua'), onSaved: (kq) => taiLai(kq.Ma_Chuyen) });
