// Có mạng thì luôn lấy bản mới nhất; mất mạng thì mở bằng bản đã lưu.
const CACHE = 'mixi-shell';

// Lưu sẵn từ lần mở đầu: những tệp này tải xong trước khi worker kịp nhận trang.
const SHELL = [
  './',
  'flutter_bootstrap.js',
  'main.dart.js',
  'manifest.json',
  'assets/AssetManifest.bin.json',
  'assets/FontManifest.json',
];

// Chỉ phần vỏ ứng dụng. API, media và tệp APK đi thẳng ra mạng.
const isShell = ({ pathname }) =>
  pathname === '/' ||
  pathname === '/index.html' ||
  /^\/[^/]+\.(js|json|png)$/.test(pathname) ||
  /^\/(assets|icons|canvaskit)\//.test(pathname);

self.addEventListener('install', (event) => {
  self.skipWaiting();
  event.waitUntil(caches.open(CACHE).then((cache) => cache.addAll(SHELL)));
});

self.addEventListener('activate', (event) => {
  event.waitUntil((async () => {
    const names = await caches.keys();
    await Promise.all(names.filter((name) => name !== CACHE).map((name) => caches.delete(name)));
    await self.clients.claim();
  })());
});

self.addEventListener('fetch', (event) => {
  const { request } = event;
  const url = new URL(request.url);
  if (request.method !== 'GET' || url.origin !== self.location.origin || !isShell(url)) return;
  event.respondWith(networkFirst(event));
});

// Máy chủ miễn phí đang thức dậy có thể trả trang chờ của nhà cung cấp thay cho
// trang của app, kèm mã 200. Không nhận và không lưu trang đó.
async function isWaitingPage(response) {
  if (!(response.headers.get('content-type') ?? '').includes('text/html')) return false;
  return !(await response.clone().text()).includes('flutter_bootstrap.js');
}

async function networkFirst(event) {
  const { request } = event;
  const cache = await caches.open(CACHE);
  const saved = () => cache.match(request, { ignoreSearch: true });
  try {
    const response = await fetch(request);
    // Máy chủ đang khởi động lại trả 5xx: bản đã lưu vẫn dùng được.
    if (response.status >= 500 || (await isWaitingPage(response))) return (await saved()) ?? response;
    if (response.status === 200) {
      const copy = response.clone();
      event.waitUntil(cache.put(request, copy).catch(() => {}));
    }
    return response;
  } catch (error) {
    const response = await saved();
    if (response) return response;
    throw error;
  }
}
