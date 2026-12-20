import 'browser_user_agent_stub.dart' if (dart.library.js_interop) 'browser_user_agent_web.dart';

/// Trình duyệt nhúng trong Zalo, Messenger, Facebook…: link mở từ tin nhắn chạy ở
/// đây, và Google từ chối đăng nhập trong loại trình duyệt này.
bool get isInAppBrowser => isInAppUserAgent(browserUserAgent);

/// `; wv)` là dấu của mọi WebView Android, kể cả ứng dụng không có tên trong danh sách.
bool isInAppUserAgent(String userAgent) =>
    RegExp(r'Zalo|FBAN|FBAV|FB_IAB|Messenger|Instagram|TikTok|musical_ly|\bLine/|; wv\)').hasMatch(userAgent);
