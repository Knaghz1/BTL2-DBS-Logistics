// Chuyển mọi lỗi thành định dạng chung { ok: false, code, message } cho cả 3 màn hình.

class InputError extends Error {
  // Lỗi dữ liệu đầu vào phát hiện ở server, trước khi gọi CSDL.
  constructor(message, field) {
    super(message);
    this.field = field;
  }
}

// Lỗi MySQL "hệ thống" thường gặp → thông báo dễ hiểu (vẫn kèm mã gốc).
const MYSQL_MESSAGES = {
  1048: 'Thiếu giá trị bắt buộc.',
  1062: 'Dữ liệu bị trùng khoá chính hoặc giá trị duy nhất.',
  1264: 'Giá trị số vượt quá phạm vi cho phép.',
  1292: 'Giá trị ngày giờ không hợp lệ.',
  1366: 'Giá trị không đúng kiểu dữ liệu.',
  1451: 'Không thể xoá vì dữ liệu đang được bảng khác tham chiếu.',
  1452: 'Giá trị tham chiếu (khoá ngoại) không tồn tại.',
  3819: 'Dữ liệu vi phạm ràng buộc CHECK.',
};

const CONNECTION_CODES = new Set([
  'ECONNREFUSED', 'ENOTFOUND', 'ETIMEDOUT', 'PROTOCOL_CONNECTION_LOST',
  'ER_ACCESS_DENIED_ERROR', 'ER_BAD_DB_ERROR',
]);

function toApiError(err) {
  if (err instanceof InputError) {
    return { status: 400, body: { ok: false, code: 'INPUT', field: err.field, message: err.message } };
  }
  if (err && CONNECTION_CODES.has(err.code)) {
    return {
      status: 503,
      body: {
        ok: false,
        code: err.errno || err.code,
        message: `Không kết nối được CSDL (${err.code}). Kiểm tra MySQL đã chạy và thông tin trong file .env.`,
      },
    };
  }
  if (err && err.sqlState === '45000') {
    // Lỗi nghiệp vụ do thủ tục/trigger SIGNAL: giữ nguyên mã và thông báo tiếng Việt.
    return { status: 400, body: { ok: false, code: err.errno, message: err.sqlMessage } };
  }
  if (err && err.errno && MYSQL_MESSAGES[err.errno]) {
    return {
      status: 400,
      body: { ok: false, code: err.errno, message: `${MYSQL_MESSAGES[err.errno]} (${err.sqlMessage})` },
    };
  }
  console.error(err);
  return {
    status: 500,
    body: { ok: false, code: (err && (err.errno || err.code)) || 'SERVER', message: (err && (err.sqlMessage || err.message)) || 'Lỗi không xác định.' },
  };
}

// Bọc route async để lỗi tự chuyển tới middleware xử lý lỗi.
const asyncRoute = (fn) => (req, res, next) => Promise.resolve(fn(req, res, next)).catch(next);

module.exports = { InputError, toApiError, asyncRoute };
