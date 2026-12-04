// Form Thêm / Sửa chuyến xe và thao tác Xoá (màn hình 3.1).
// Dùng lại được ở màn hình 3.2:
//   import { moFormChuyenXe, xoaChuyenXe } from './chuyen-xe-form.js';
//   moFormChuyenXe({ onSaved })                 → mở form thêm mới
//   moFormChuyenXe({ maChuyen: 6, onSaved })    → mở form sửa chuyến 6
//   xoaChuyenXe(6, { onDeleted })               → hỏi xác nhận rồi xoá
import { api } from './api.js';
import {
  toast, confirmDialog, escapeHtml, errorText, badge, formatDateTime, toInputDateTime,
  nowInputDateTime, formatNumber, TRANG_THAI_LABEL, LOAI_XE_LABEL,
} from './ui.js';

// ---------- Cài đặt: bật/tắt kiểm tra phía giao diện ----------
// Khi TẮT, giao diện gửi thẳng dữ liệu xuống thủ tục để minh hoạ lỗi do CSDL trả về.
export const caiDat = { kiemTraGiaoDien: true };
try {
  caiDat.kiemTraGiaoDien = localStorage.getItem('kiemTraGiaoDien') !== 'false';
} catch { /* trình duyệt chặn localStorage: dùng mặc định */ }

export function datKiemTraGiaoDien(batKiemTra) {
  caiDat.kiemTraGiaoDien = Boolean(batKiemTra);
  try { localStorage.setItem('kiemTraGiaoDien', String(caiDat.kiemTraGiaoDien)); } catch { /* bỏ qua */ }
}

// Mã lỗi của thủ tục 2.1 → ô nhập cần tô đỏ.
const FIELD_BY_CODE = {
  52001: 'maChuyen', 52002: 'maChuyen', 52101: 'maChuyen', 52201: 'maChuyen',
  52003: 'thoiGianDuKien',
  52004: 'buuCucXuatPhat', 52007: 'buuCucXuatPhat', 52009: 'buuCucXuatPhat',
  52005: 'buuCucDen', 52006: 'buuCucDen', 52008: 'buuCucDen', 52010: 'buuCucDen', 52107: 'buuCucDen',
  52011: 'taiXe', 52012: 'taiXe', 52111: 'taiXe', 52113: 'taiXe',
  52013: 'bienSo', 52014: 'bienSo', 52015: 'bienSo', 52109: 'bienSo', 52110: 'bienSo', 52112: 'bienSo',
  52102: 'trangThai', 52103: 'trangThai', 52104: 'trangThai', 52108: 'trangThai', 52114: 'trangThai',
};

const PLAN_FIELDS = ['thoiGianDuKien', 'buuCucXuatPhat', 'buuCucDen', 'taiXe', 'bienSo'];
const MAX_INT = 2147483647;

async function taiDanhMuc() {
  const [buuCuc, taiXe, phuongTien] = await Promise.all([
    api('GET', '/api/danh-muc/buu-cuc'),
    api('GET', '/api/danh-muc/tai-xe'),
    api('GET', '/api/danh-muc/phuong-tien'),
  ]);
  return { buuCuc: buuCuc.data, taiXe: taiXe.data, phuongTien: phuongTien.data };
}

/**
 * Mở form thêm (không truyền maChuyen) hoặc sửa (truyền maChuyen).
 * onSaved(ketQua) được gọi sau khi lưu thành công; ketQua = { Ma_Chuyen, Trang_Thai_Chuyen, Thong_Bao }.
 */
export async function moFormChuyenXe({ maChuyen = null, onSaved } = {}) {
  const laSua = maChuyen !== null && maChuyen !== undefined && maChuyen !== '';
  const dlg = document.createElement('dialog');
  dlg.innerHTML = `<div class="dialog-body">Đang tải dữ liệu…</div>`;
  document.body.append(dlg);
  dlg.addEventListener('close', () => dlg.remove());
  dlg.showModal();

  let dm; let goc = null; let maGoiY = '';
  try {
    dm = await taiDanhMuc();
    if (laSua) goc = (await api('GET', `/api/chuyen-xe/${encodeURIComponent(maChuyen)}`)).data;
    else maGoiY = (await api('GET', '/api/chuyen-xe/ma-goi-y')).data.Ma_Goi_Y;
  } catch (err) {
    dlg.close();
    toast(errorText(err), 'error');
    return;
  }

  const kiemTra = caiDat.kiemTraGiaoDien;
  const trangThaiGoc = goc ? goc.Trang_Thai_Chuyen : null;
  const daKetThuc = trangThaiGoc === 'DA_DEN' || trangThaiGoc === 'DA_HUY';
  const coDonHang = goc ? Number(goc.So_Don_Hang) > 0 : false;

  // ---------- Dựng HTML ----------
  const optBuuCuc = (selected) => `<option value="">-- Chọn bưu cục --</option>` + dm.buuCuc.map((b) => {
    const ngung = b.Trang_Thai_Hoat_Dong !== 'HOAT_DONG';
    const tat = kiemTra && ngung && String(b.Ma_Buu_Cuc) !== String(selected);
    return `<option value="${b.Ma_Buu_Cuc}" ${String(b.Ma_Buu_Cuc) === String(selected) ? 'selected' : ''} ${tat ? 'disabled' : ''}>
      ${b.Ma_Buu_Cuc} – ${escapeHtml(b.Ten_Buu_Cuc)}${ngung ? ' (ngừng hoạt động)' : ''}</option>`;
  }).join('');

  const optTaiXe = (selected) => `<option value="">-- Chọn tài xế --</option>` + dm.taiXe.map((t) => {
    const ngung = t.Trang_Thai_HD !== 'HOAT_DONG';
    const tat = kiemTra && ngung && String(t.Ma_Tai_Xe) !== String(selected);
    return `<option value="${t.Ma_Tai_Xe}" ${String(t.Ma_Tai_Xe) === String(selected) ? 'selected' : ''} ${tat ? 'disabled' : ''}>
      ${t.Ma_Tai_Xe} – ${escapeHtml(t.Ho_Ten)}${ngung ? ' (chưa hoạt động)' : ''}</option>`;
  }).join('');

  function optTrangThai() {
    if (!laSua) return '';
    let ds;
    if (!kiemTra) ds = Object.keys(TRANG_THAI_LABEL);
    else if (trangThaiGoc === 'CHO_XUAT_PHAT') ds = ['CHO_XUAT_PHAT', 'DANG_CHAY', 'DA_HUY'];
    else if (trangThaiGoc === 'DANG_CHAY') ds = ['DANG_CHAY', 'DA_DEN'];
    else ds = [trangThaiGoc];
    const nhan = {
      CHO_XUAT_PHAT: 'Chờ xuất phát',
      DANG_CHAY: trangThaiGoc === 'CHO_XUAT_PHAT' ? 'Bắt đầu chạy (ghi nhận giờ xuất phát thực tế)' : 'Đang chạy',
      DA_DEN: 'Xác nhận đã đến đích',
      DA_HUY: 'Huỷ chuyến',
    };
    return ds.map((s) => {
      const tat = kiemTra && s === 'DA_HUY' && coDonHang;
      const ten = s === trangThaiGoc ? `${TRANG_THAI_LABEL[s]} (giữ nguyên)` : nhan[s];
      return `<option value="${s}" ${s === trangThaiGoc ? 'selected' : ''} ${tat ? 'disabled' : ''}>
        ${ten}${tat ? ' – phải điều phối lại đơn hàng trước' : ''}</option>`;
    }).join('');
  }

  const field = (name, label, control, { hint = '', full = false, req = true } = {}) => `
    <div class="field ${full ? 'full' : ''}" data-field="${name}">
      <label for="f-${name}">${label}${req ? ' <span class="req">*</span>' : ''}</label>
      ${control}
      ${hint ? `<div class="hint">${hint}</div>` : ''}
      <div class="err"></div>
    </div>`;

  dlg.innerHTML = `
    <form novalidate>
      <div class="dialog-head">
        <h2>${laSua ? `Sửa chuyến xe #${escapeHtml(goc.Ma_Chuyen)}` : 'Thêm chuyến xe'}</h2>
        <button type="button" class="icon-btn" data-close aria-label="Đóng">×</button>
      </div>
      <div class="dialog-body">
        <div class="alert error" id="form-error" hidden></div>
        ${laSua ? `<div class="info-line">
          <span>Trạng thái hiện tại: ${badge(trangThaiGoc)}</span>
          <span>Xuất phát thực tế: <b>${goc.Thoi_Gian_Thuc_Te ? formatDateTime(goc.Thoi_Gian_Thuc_Te) : 'chưa xuất phát'}</b></span>
          <span>Đơn hàng đã gán: <b>${goc.So_Don_Hang}</b></span></div>` : ''}
        ${laSua && daKetThuc && kiemTra ? `<div class="alert info">Chuyến xe đã ${trangThaiGoc === 'DA_DEN' ? 'đến đích' : 'bị huỷ'} nên chỉ xem, không sửa được.</div>` : ''}
        ${laSua && trangThaiGoc === 'DANG_CHAY' && kiemTra ? `<div class="alert info">Chuyến đang chạy: chỉ có thể xác nhận đã đến đích, không đổi kế hoạch.</div>` : ''}
        <div class="form-grid">
          ${field('maChuyen', 'Mã chuyến xe', `<input id="f-maChuyen" name="maChuyen" inputmode="numeric"
              value="${laSua ? escapeHtml(goc.Ma_Chuyen) : escapeHtml(maGoiY)}" ${laSua ? 'readonly' : ''}>`,
              { hint: laSua ? 'Mã chuyến không đổi được.' : 'Số nguyên dương, không trùng chuyến đã có (đã gợi ý mã kế tiếp).' })}
          ${field('thoiGianDuKien', 'Thời gian xuất phát dự kiến', `<input id="f-thoiGianDuKien" name="thoiGianDuKien" type="datetime-local"
              value="${laSua ? toInputDateTime(goc.Thoi_Gian_Du_Kien) : ''}">`, { hint: 'Không được ở quá khứ.' })}
          ${field('buuCucXuatPhat', 'Bưu cục xuất phát', `<select id="f-buuCucXuatPhat" name="buuCucXuatPhat">${optBuuCuc(goc?.Ma_Buu_Cuc_Xuat_Phat)}</select>`,
              { hint: coDonHang && kiemTra ? 'Chuyến đã gán đơn hàng nên không đổi tuyến được.' : '' })}
          ${field('buuCucDen', 'Bưu cục đích', `<select id="f-buuCucDen" name="buuCucDen">${optBuuCuc(goc?.Ma_Buu_Cuc_Den_Dich)}</select>`,
              { hint: 'Phải khác bưu cục xuất phát.' })}
          ${field('taiXe', 'Tài xế phân công', `<select id="f-taiXe" name="taiXe">${optTaiXe(goc?.Ma_Tai_Xe_Phan_Cong)}</select>`)}
          ${field('bienSo', 'Phương tiện (biển số)', `<select id="f-bienSo" name="bienSo"></select>`,
              { hint: kiemTra ? 'Chỉ hiện xe do tài xế đã chọn điều khiển.' : 'Đang hiện tất cả xe (đã tắt kiểm tra phía giao diện).' })}
          ${laSua ? field('trangThai', 'Trạng thái / thao tác', `<select id="f-trangThai" name="trangThai">${optTrangThai()}</select>`, { full: true }) : ''}
        </div>
      </div>
      <div class="dialog-foot">
        <button type="button" class="btn" data-close>Đóng</button>
        <button type="submit" class="btn btn-primary" id="btn-luu">${laSua ? 'Lưu thay đổi' : 'Thêm chuyến xe'}</button>
      </div>
    </form>`;

  const form = dlg.querySelector('form');
  const el = (name) => form.elements[name];
  const btnLuu = dlg.querySelector('#btn-luu');
  dlg.querySelectorAll('[data-close]').forEach((b) => b.addEventListener('click', () => dlg.close()));

  // Danh sách xe phụ thuộc tài xế đang chọn.
  function veDanhSachXe(giuGiaTri) {
    const taiXe = el('taiXe').value;
    const ds = kiemTra ? dm.phuongTien.filter((x) => String(x.Ma_Tai_Xe_Dieu_Khien) === taiXe) : dm.phuongTien;
    const placeholder = kiemTra && !taiXe ? '-- Chọn tài xế trước --' : '-- Chọn phương tiện --';
    el('bienSo').innerHTML = `<option value="">${placeholder}</option>` + ds.map((x) => `
      <option value="${escapeHtml(x.Bien_So_Xe)}" ${x.Bien_So_Xe === giuGiaTri ? 'selected' : ''}>
        ${escapeHtml(x.Bien_So_Xe)} · ${LOAI_XE_LABEL[x.Loai_Phuong_Tien] || escapeHtml(x.Loai_Phuong_Tien)} · ${formatNumber(x.Tai_Trong)} kg${kiemTra ? '' : ` · TX ${x.Ma_Tai_Xe_Dieu_Khien}`}
      </option>`).join('');
    if (kiemTra && !el('bienSo').value && ds.length === 1) el('bienSo').value = ds[0].Bien_So_Xe;
  }
  veDanhSachXe(goc?.Bien_So_Xe_Su_Dung);
  el('taiXe').addEventListener('change', () => veDanhSachXe(null));

  // Bật/tắt ô nhập theo trạng thái (chỉ khi đang bật kiểm tra phía giao diện).
  const giaTriGoc = goc ? {
    thoiGianDuKien: toInputDateTime(goc.Thoi_Gian_Du_Kien),
    buuCucXuatPhat: String(goc.Ma_Buu_Cuc_Xuat_Phat),
    buuCucDen: String(goc.Ma_Buu_Cuc_Den_Dich),
    taiXe: String(goc.Ma_Tai_Xe_Phan_Cong),
    bienSo: goc.Bien_So_Xe_Su_Dung,
  } : null;

  function capNhatKhoa() {
    if (!laSua || !kiemTra) return;
    const dich = el('trangThai').value;
    const khoaKeHoach = daKetThuc || trangThaiGoc === 'DANG_CHAY' || dich === 'DA_HUY';
    if (khoaKeHoach) {
      // Không được đổi kế hoạch khi đang chạy / huỷ chuyến → trả về giá trị gốc rồi khoá.
      PLAN_FIELDS.filter((f) => f !== 'bienSo').forEach((f) => { el(f).value = giaTriGoc[f]; });
      veDanhSachXe(giaTriGoc.bienSo);
    }
    PLAN_FIELDS.forEach((f) => { el(f).disabled = khoaKeHoach; });
    if (coDonHang) { el('buuCucXuatPhat').disabled = true; el('buuCucDen').disabled = true; }
    el('trangThai').disabled = daKetThuc;
    btnLuu.hidden = daKetThuc;
  }
  if (laSua) el('trangThai').addEventListener('change', capNhatKhoa);
  capNhatKhoa();
  if (!laSua) el('thoiGianDuKien').min = nowInputDateTime();

  // ---------- Hiển thị lỗi ----------
  const hopLoi = dlg.querySelector('#form-error');
  function xoaLoi() {
    hopLoi.hidden = true;
    form.querySelectorAll('.field').forEach((f) => { f.classList.remove('invalid'); f.querySelector('.err').textContent = ''; });
  }
  function loiTruong(name, msg) {
    const f = form.querySelector(`.field[data-field="${name}"]`);
    if (!f) return;
    f.classList.add('invalid');
    f.querySelector('.err').textContent = msg;
  }
  function loiChung(html) {
    hopLoi.innerHTML = html;
    hopLoi.hidden = false;
    hopLoi.scrollIntoView({ block: 'nearest' });
  }

  // ---------- Kiểm tra phía giao diện ----------
  function kiemTraDuLieu(v, thayDoi) {
    const loi = {};
    const now = nowInputDateTime();
    if (!laSua) {
      if (!v.maChuyen) loi.maChuyen = 'Vui lòng nhập mã chuyến xe.';
      else if (!/^\d+$/.test(v.maChuyen) || Number(v.maChuyen) <= 0 || Number(v.maChuyen) > MAX_INT) {
        loi.maChuyen = 'Mã chuyến xe phải là số nguyên dương (tối đa 2.147.483.647).';
      }
    }
    const kiemTraKeHoach = !laSua || (trangThaiGoc === 'CHO_XUAT_PHAT' && v.trangThai !== 'DA_HUY');
    if (!v.thoiGianDuKien) loi.thoiGianDuKien = 'Vui lòng chọn thời gian xuất phát dự kiến.';
    else if (kiemTraKeHoach && (!laSua || 'thoiGianDuKien' in thayDoi) && v.thoiGianDuKien <= now) {
      loi.thoiGianDuKien = 'Thời gian xuất phát dự kiến phải ở tương lai.';
    }
    if (!v.buuCucXuatPhat) loi.buuCucXuatPhat = 'Vui lòng chọn bưu cục xuất phát.';
    if (!v.buuCucDen) loi.buuCucDen = 'Vui lòng chọn bưu cục đích.';
    else if (v.buuCucDen === v.buuCucXuatPhat) loi.buuCucDen = 'Bưu cục đích phải khác bưu cục xuất phát.';
    if (!v.taiXe) loi.taiXe = 'Vui lòng chọn tài xế.';
    if (!v.bienSo) loi.bienSo = 'Vui lòng chọn phương tiện.';
    return loi;
  }

  // ---------- Gửi ----------
  form.addEventListener('submit', async (e) => {
    e.preventDefault();
    xoaLoi();
    const v = {};
    ['maChuyen', ...PLAN_FIELDS, 'trangThai'].forEach((n) => { if (el(n)) v[n] = el(n).value.trim(); });

    // Khi sửa: chỉ gửi trường đã đổi, trường không gửi = NULL = thủ tục giữ nguyên.
    const thayDoi = {};
    if (laSua) {
      PLAN_FIELDS.forEach((n) => { if (v[n] !== giaTriGoc[n]) thayDoi[n] = v[n]; });
      if (v.trangThai !== trangThaiGoc) thayDoi.trangThai = v.trangThai;
    }

    if (kiemTra) {
      const loi = kiemTraDuLieu(v, thayDoi);
      if (Object.keys(loi).length) {
        Object.entries(loi).forEach(([n, msg]) => loiTruong(n, msg));
        loiChung('Dữ liệu chưa hợp lệ, vui lòng kiểm tra các ô được tô đỏ.');
        return;
      }
      if (laSua && Object.keys(thayDoi).length === 0) {
        loiChung('Bạn chưa thay đổi thông tin nào.');
        return;
      }
    }

    const coThayDoiKeHoach = PLAN_FIELDS.some((n) => n in thayDoi);
    if (laSua && kiemTra && thayDoi.trangThai && !coThayDoiKeHoach) {
      const xacNhan = await confirmDialog({
        title: 'Xác nhận đổi trạng thái',
        html: `Chuyển chuyến xe <b>#${escapeHtml(goc.Ma_Chuyen)}</b> từ ${badge(trangThaiGoc)} sang ${badge(thayDoi.trangThai)}?
          ${thayDoi.trangThai === 'DA_HUY' ? '<br><br>Chuyến đã huỷ sẽ không sửa lại được.' : ''}`,
        okText: 'Xác nhận',
        danger: thayDoi.trangThai === 'DA_HUY',
      });
      if (!xacNhan) return;
    }

    const body = laSua ? thayDoi : {
      maChuyen: v.maChuyen, thoiGianDuKien: v.thoiGianDuKien, buuCucXuatPhat: v.buuCucXuatPhat,
      buuCucDen: v.buuCucDen, bienSo: v.bienSo, taiXe: v.taiXe,
    };
    btnLuu.disabled = true;
    const nhanCu = btnLuu.textContent;
    btnLuu.textContent = 'Đang lưu…';
    try {
      const res = laSua
        ? await api('PUT', `/api/chuyen-xe/${encodeURIComponent(goc.Ma_Chuyen)}`, body)
        : await api('POST', '/api/chuyen-xe', body);
      dlg.close();
      toast(`${res.message} (chuyến #${res.data.Ma_Chuyen})`);
      if (onSaved) onSaved(res.data);
    } catch (err) {
      const truong = err.field || FIELD_BY_CODE[err.code];
      if (truong) loiTruong(truong, err.message);
      loiChung(`${err.code && err.code !== 'INPUT' ? `<span class="code">Lỗi ${escapeHtml(err.code)}</span>` : ''}${escapeHtml(err.message)}`);
    } finally {
      btnLuu.disabled = false;
      btnLuu.textContent = nhanCu;
    }
  });

  (laSua ? el('thoiGianDuKien') : el('maChuyen')).focus();
}

/**
 * Hỏi xác nhận rồi xoá chuyến xe qua sp_XoaChuyenXe.
 * chuyen: mã chuyến hoặc object dòng dữ liệu (để hiện tóm tắt trong hộp xác nhận).
 * Trả về true nếu đã xoá.
 */
export async function xoaChuyenXe(chuyen, { onDeleted } = {}) {
  const ma = typeof chuyen === 'object' ? chuyen.Ma_Chuyen : chuyen;
  const tomTat = typeof chuyen === 'object'
    ? `<br><br>${escapeHtml(chuyen.Ten_Buu_Cuc_Xuat_Phat)} → ${escapeHtml(chuyen.Ten_Buu_Cuc_Den_Dich)}<br>
       Dự kiến ${formatDateTime(chuyen.Thoi_Gian_Du_Kien)} · ${escapeHtml(chuyen.Bien_So_Xe_Su_Dung)} · ${badge(chuyen.Trang_Thai_Chuyen)}`
    : '';
  const ok = await confirmDialog({
    title: 'Xoá chuyến xe',
    html: `Bạn chắc chắn muốn xoá chuyến xe <b>#${escapeHtml(ma)}</b>?${tomTat}<br><br>Thao tác này không hoàn tác được.`,
    okText: 'Xoá chuyến xe',
    danger: true,
  });
  if (!ok) return false;
  try {
    const res = await api('DELETE', `/api/chuyen-xe/${encodeURIComponent(ma)}`);
    toast(`${res.message} (chuyến #${ma})`);
    if (onDeleted) onDeleted(ma);
    return true;
  } catch (err) {
    toast(errorText(err), 'error');
    return false;
  }
}
