import multer from 'multer';

import env from '../config/env.js';
import { isDuplicateKeyError } from '../shared/db/duplicate-key.js';
import { ApiError } from '../shared/http/api-error.js';

export const notFoundHandler = (req, res) => {
  res.status(404).json({ message: 'API không tồn tại' });
};

/** Giá trị không vừa cột: quá dài, vượt khoảng số, sai ENUM, sai kiểu, trống, vi phạm CHECK hay trỏ tới bản ghi không có. */
const INVALID_VALUE_ERRNOS = new Set([1406, 1264, 1265, 1366, 1048, 3819, 1452]);

/** Xoá một bản ghi mà bảng khác còn trỏ tới (`ON DELETE RESTRICT`). */
const STILL_REFERENCED = 1451;

const GENERIC_MESSAGE = 'Đã có lỗi xảy ra ở máy chủ';

/** Dịch lỗi kỹ thuật sang lỗi HTTP có message đọc được. */
const translate = (err) => {
  if (ApiError.isApiError(err)) {
    return {
      status: err.status,
      message: err.message,
      code: err.code,
      details: err.details,
    };
  }

  if (isDuplicateKeyError(err)) {
    return { status: 409, message: 'Dữ liệu đã tồn tại.', code: 'DUPLICATE_KEY' };
  }

  if (err?.errno === STILL_REFERENCED) {
    return { status: 409, message: 'Dữ liệu này đang được dùng ở nơi khác nên không xoá được.', code: 'STILL_REFERENCED' };
  }

  // Schema zod đã chặn gần hết; đây là chốt cuối khi giá trị vẫn không vừa cột.
  if (INVALID_VALUE_ERRNOS.has(err?.errno)) {
    return { status: 400, message: 'Dữ liệu không hợp lệ.', code: 'VALIDATION_ERROR' };
  }

  if (err instanceof multer.MulterError) {
    return {
      status: 400,
      message:
        err.code === 'LIMIT_FILE_SIZE'
          ? 'Tệp vượt quá dung lượng cho phép.'
          : 'Tệp tải lên không hợp lệ.',
      code: err.code,
    };
  }

  return {
    status: err?.status ?? 500,
    message: GENERIC_MESSAGE,
    code: undefined,
    details: undefined,
  };
};

export const errorHandler = (err, req, res, next) => {
  const { status, message, code, details } = translate(err);

  if (status >= 500) {
    console.error(err.stack ?? err);
  }

  const response = { message };
  if (code) response.code = code;
  if (details) response.details = details;
  if (env.nodeEnv !== 'production') response.error = err.message;

  res.status(status).json(response);
};
