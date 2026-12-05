// Màn hình 3.3 - Thống kê tải trọng chuyến xe (sp_ThongKeTaiTrongChuyenXe)
// và tổng tiền COD chưa đối soát của khách hàng (fn_TinhTongTienCODChuaDoiSoatKH).
import { api } from './api.js';
import { renderHeader, badge, escapeHtml, formatDateTime, formatNumber, errorText } from './ui.js';

renderHeader();

const formLoc = document.querySelector('#form-loc');
const hopLoi = document.querySelector('#filter-error');
const tbodyThongKe = document.querySelector('#bang-thong-ke tbody');
const tomTatTaiTrong = document.querySelector('#tom-tat-tai-trong');
const tbodyCod = document.querySelector('#bang-cod tbody');
const tomTatCod = document.querySelector('#tom-tat-cod');

const elTuDate = document.querySelector('#f-tuNgayDate');
const elTuTime = document.querySelector('#f-tuNgayTime');
const elDenDate = document.querySelector('#f-denNgayDate');
const elDenTime = document.querySelector('#f-denNgayTime');

// Tự định dạng 24h (00:00 - 23:59) khi gõ số
[elTuTime, elDenTime].forEach((input) => {
    input.addEventListener('input', () => {
        const digits = input.value.replace(/\D/g, '').slice(0, 4);
        input.value = digits.length > 2 ? `${digits.slice(0, 2)}:${digits.slice(2)}` : digits;
    });
});

function ghepNgayGio24h(dateVal, timeVal, defaultTime, label) {
    if (!dateVal && !timeVal.trim()) return '';
    if (!dateVal) throw new Error(`Vui lòng chọn ngày cho "${label}".`);
    const t = timeVal.trim() || defaultTime;
    if (!/^([01]\d|2[0-3]):[0-5]\d$/.test(t)) {
        throw new Error(`Giờ của "${label}" phải theo định dạng 24h từ 00:00 đến 23:59.`);
    }
    return `${dateVal} ${t}`;
}

function buildQuery() {
    const params = new URLSearchParams();
    const trangThai = document.querySelector('#f-trangThai').value.trim();
    const soDon = document.querySelector('#f-soDonToiThieu').value.trim();
    const tyLe = document.querySelector('#f-tyLeTaiToiThieu').value.trim();

    const tuNgay = ghepNgayGio24h(elTuDate.value, elTuTime.value, '00:00', 'Dự kiến từ ngày');
    const denNgay = ghepNgayGio24h(elDenDate.value, elDenTime.value, '23:59', 'Dự kiến đến ngày');

    if (trangThai) params.set('trangThai', trangThai);
    if (tuNgay) params.set('tuNgay', tuNgay);
    if (denNgay) params.set('denNgay', denNgay);
    if (soDon !== '') params.set('soDonToiThieu', soDon);
    if (tyLe !== '') params.set('tyLeTaiToiThieu', tyLe);

    const qs = params.toString();
    return qs ? `?${qs}` : '';
}

function renderTyLeBadge(pct) {
    const val = Number(pct || 0);
    let cls = 'CHO_XUAT_PHAT';
    if (val >= 80) cls = 'DA_HUY';
    else if (val >= 40) cls = 'DANG_CHAY';
    else if (val > 0) cls = 'DA_DEN';
    return `<span class="badge ${cls}">${val.toFixed(2)}%</span>`;
}

async function taiThongKeTaiTrong() {
    hopLoi.hidden = true;
    try {
        const query = buildQuery();
        const res = await api('GET', `/api/thong-ke/tai-trong${query}`);
        const ds = res.data;

        const tongDon = ds.reduce((acc, r) => acc + Number(r.So_Don_Hang || 0), 0);
        const tongKien = ds.reduce((acc, r) => acc + Number(r.So_Kien_Hang || 0), 0);
        const tongKg = ds.reduce((acc, r) => acc + Number(r.Tong_Khoi_Luong_Kg || 0), 0);

        tomTatTaiTrong.innerHTML = `
      <span class="chip">Số chuyến thoả điều kiện: <b>${ds.length}</b></span>
      <span class="chip">Tổng đơn hàng: <b>${formatNumber(tongDon)}</b></span>
      <span class="chip">Tổng kiện hàng: <b>${formatNumber(tongKien)}</b></span>
      <span class="chip">Tổng khối lượng: <b>${formatNumber(tongKg)} kg</b></span>
    `;

        if (ds.length === 0) {
            tbodyThongKe.innerHTML = '<tr><td colspan="12" class="empty">Không có chuyến xe nào khớp điều kiện lọc.</td></tr>';
            return;
        }

        tbodyThongKe.innerHTML = ds.map((r) => `
      <tr>
        <td class="num"><b>${r.Ma_Chuyen}</b></td>
        <td class="route">${escapeHtml(r.Buu_Cuc_Xuat_Phat)} → ${escapeHtml(r.Buu_Cuc_Den_Dich)}</td>
        <td>${formatDateTime(r.Thoi_Gian_Du_Kien)}</td>
        <td>${escapeHtml(r.Bien_So_Xe)}</td>
        <td>${escapeHtml(r.Ten_Tai_Xe)}</td>
        <td>${badge(r.Trang_Thai_Chuyen)}</td>
        <td class="num">${formatNumber(r.So_Don_Hang)}</td>
        <td class="num">${formatNumber(r.So_Kien_Hang)}</td>
        <td class="num">${formatNumber(r.Tong_Khoi_Luong_Kg)}</td>
        <td class="num">${formatNumber(r.Tai_Trong_Xe_Kg)}</td>
        <td class="num">${Number(r.Tong_The_Tich_M3).toFixed(3)}</td>
        <td class="num">${renderTyLeBadge(r.Ty_Le_Su_Dung_Tai_Trong_Pct)}</td>
      </tr>
    `).join('');
    } catch (err) {
        hopLoi.textContent = err.code ? errorText(err) : err.message;
        hopLoi.hidden = false;
    }
}

async function taiThongKeCod() {
    try {
        const res = await api('GET', '/api/thong-ke/cod-khach-hang');
        const ds = res.data;
        const tongCod = ds.reduce((acc, r) => acc + Number(r.Tien_COD_Cho_Doi_Soat || 0), 0);

        tomTatCod.innerHTML = `
      <span class="chip">Tổng khách hàng: <b>${ds.length}</b></span>
      <span class="chip">Tổng COD chờ đối soát: <b>${formatNumber(tongCod)} đ</b></span>
    `;

        if (ds.length === 0) {
            tbodyCod.innerHTML = '<tr><td colspan="5" class="empty">Chưa có dữ liệu khách hàng.</td></tr>';
            return;
        }

        tbodyCod.innerHTML = ds.map((kh) => `
      <tr>
        <td class="num"><b>${kh.Ma_Khach_Hang}</b></td>
        <td>${escapeHtml(kh.Ten_Khach_Hang)}</td>
        <td>${escapeHtml(kh.So_Dien_Thoai)}</td>
        <td class="num">${formatNumber(kh.Diem_Tich_Luy)}</td>
        <td class="num"><b>${formatNumber(kh.Tien_COD_Cho_Doi_Soat)} đ</b></td>
      </tr>
    `).join('');
    } catch (err) {
        tbodyCod.innerHTML = `<tr><td colspan="5" class="empty">${escapeHtml(errorText(err))}</td></tr>`;
        tomTatCod.innerHTML = '';
    }
}

formLoc.addEventListener('submit', (e) => {
    e.preventDefault();
    taiThongKeTaiTrong();
});

document.querySelector('#btn-dat-lai').addEventListener('click', () => {
    formLoc.reset();
    taiThongKeTaiTrong();
});

await Promise.all([taiThongKeTaiTrong(), taiThongKeCod()]);