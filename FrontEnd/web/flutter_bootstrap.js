{{flutter_js}}
{{flutter_build_config}}

// Không truyền serviceWorkerSettings: service worker mặc định của Flutter trả bản
// đã lưu trước rồi mới hỏi mạng, nên sau mỗi lần cập nhật người dùng phải tải lại
// hai lần mới thấy bản mới. Mixi dùng sw.js (đăng ký trong index.html).
_flutter.loader.load();
