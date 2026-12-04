// Gọi API phía server. Mọi lỗi đều được ném ra dạng ApiError { code, message, field }.

export class ApiError extends Error {
  constructor({ code, message, field }) {
    super(message);
    this.code = code;
    this.field = field;
  }
}

export async function api(method, url, body) {
  let res;
  try {
    res = await fetch(url, {
      method,
      headers: body !== undefined ? { 'Content-Type': 'application/json' } : undefined,
      body: body !== undefined ? JSON.stringify(body) : undefined,
    });
  } catch {
    throw new ApiError({ code: 'NETWORK', message: 'Không gọi được server. Kiểm tra lệnh npm start còn đang chạy.' });
  }
  let json;
  try {
    json = await res.json();
  } catch {
    throw new ApiError({ code: res.status, message: `Server trả về dữ liệu không hợp lệ (HTTP ${res.status}).` });
  }
  if (!json.ok) throw new ApiError(json);
  return json;
}
