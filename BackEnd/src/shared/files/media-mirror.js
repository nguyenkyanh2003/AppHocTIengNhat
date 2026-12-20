import { ApiError } from '../http/api-error.js';

const HUB = 'https://huggingface.co';
/** Link ký sẵn sống lâu hơn mức này, nên link lấy từ cache luôn còn hạn đủ để phát hết một đoạn. */
const LINK_TTL_MS = 10 * 60 * 1000;
const MAX_LINKS = 2000;
const LOOKUP_TIMEOUT_MS = 10_000;

/** `uploads/a/b.mp4` → đường dẫn đã mã hoá, hoặc `null` khi đường dẫn trèo ra ngoài kho. */
const encodePath = (raw) => {
  let decoded;
  try {
    decoded = decodeURIComponent(raw);
  } catch {
    return null;
  }
  const parts = decoded.split('/').filter(Boolean);
  if (parts.length === 0 || parts.some((part) => part === '.' || part === '..' || /[\\\0]/.test(part))) return null;
  return parts.map(encodeURIComponent).join('/');
};

/**
 * Video và âm thanh nằm ở một kho dataset Hugging Face **riêng tư**, dùng khi
 * máy chủ không có ổ đĩa lâu dài (Render Free).
 *
 * Server giữ token, hỏi Hugging Face link ký sẵn có hạn rồi chuyển hướng trình
 * phát tới đó. Nhờ vậy kho không phải mở công khai, token không rời server, và
 * vài GB video không đi qua băng thông của máy chủ.
 */
export const createMediaMirror = ({ repo, token, fetchImpl = fetch, now = Date.now } = {}) => {
  const links = new Map();
  const pending = new Map();

  const lookup = async (file) => {
    const response = await fetchImpl(`${HUB}/datasets/${repo}/resolve/main/${file}`, {
      method: 'HEAD',
      redirect: 'manual',
      headers: { Authorization: `Bearer ${token}` },
      signal: AbortSignal.timeout(LOOKUP_TIMEOUT_MS),
    });
    if (response.status === 404) return null;

    const url = response.headers.get('location');
    // Chỉ tệp LFS mới có link ký sẵn; mọi phản hồi khác (token sai, hết hạn mức) là lỗi cấu hình.
    if (!url?.startsWith('https://') || url.startsWith(`${HUB}/`)) {
      throw new Error(`Kho media trả ${response.status}, không có link tải cho ${file}`);
    }

    if (links.size >= MAX_LINKS) links.delete(links.keys().next().value);
    links.set(file, { url, expiresAt: now() + LINK_TTL_MS });
    return url;
  };

  // Trình phát có thể hỏi HEAD và nhiều đoạn của cùng tệp trước khi link đầu tiên về.
  const linkOf = (file) => {
    const cached = links.get(file);
    if (cached && cached.expiresAt > now()) return cached.url;
    if (cached) links.delete(file);
    if (!pending.has(file)) {
      pending.set(file, lookup(file).finally(() => pending.delete(file)));
    }
    return pending.get(file);
  };

  /** Middleware đặt **sau** `express.static`: tệp có trên đĩa thì không bao giờ tới đây. */
  return (folder) => async (req, res, next) => {
    if (req.method !== 'GET' && req.method !== 'HEAD') return next();
    const file = encodePath(`${folder}${req.path}`);
    if (!file) return next();

    let url;
    try {
      url = await linkOf(file);
    } catch (error) {
      console.error('❌ Kho media:', error.message);
      return next(new ApiError(502, 'Chưa tải được tệp âm thanh hoặc video. Thử lại sau.'));
    }
    if (!url) return next();
    res.setHeader('Cache-Control', 'private, max-age=300');
    return res.redirect(302, url);
  };
};
