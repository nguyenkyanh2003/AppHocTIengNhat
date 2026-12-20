import '../shell/app_navigation.dart';

/// Trang cha của [location], cho nút quay lên khi trang được mở thẳng (link,
/// thông báo, F5) và không có gì để pop. `null` nghĩa là trang gốc: không dựng
/// nút.
///
/// - Tab của thanh điều hướng (`/home`, `/study`...) là gốc.
/// - Trang lồng (`/kanji/123/write`) về trang gần nhất phía trên có route thật
///   (`/kanji/123`), bỏ qua đoạn không phải trang (`/vocabulary/sets`).
/// - Trang cấp một (`/kanji`, `/goals`) về hub hoặc tab chứa nó, như thanh điều
///   hướng tô sáng.
/// - Luồng đăng nhập: quên mật khẩu, đăng ký về trang đăng nhập.
///
/// [routes] là các khuôn đường dẫn đã khai báo (`AppRouter.contract`).
String? parentRouteOf(
  String location, {
  required Set<String> routes,
  required List<AppDestination> destinations,
}) {
  if (const {'/register', '/register/google', '/forgot-password', '/reset-password'}.contains(location)) return '/login';
  if (const {'/login', '/splash', '/forbidden'}.contains(location)) return null;
  if (destinations.any((destination) => destination.path == location)) return null;

  final segments = Uri.parse(location).pathSegments.where((segment) => segment.isNotEmpty).toList();
  if (!_isDeclared(segments, routes)) return null;

  for (var length = segments.length - 1; length >= 1; length--) {
    final ancestor = segments.sublist(0, length);
    if (_isDeclared(ancestor, routes)) return '/${ancestor.join('/')}';
  }

  final index = AppNavigation.indexOfLocation(destinations, location);
  return index >= 0 ? destinations[index].path : '/home';
}

/// [segments] khớp một khuôn trong [routes]. `:id` khớp mọi đoạn, trừ đoạn là
/// chữ cố định của route anh em: `/vocabulary/sets` không phải từ vựng mã "sets"
/// vì "sets" là chữ cố định của `/vocabulary/sets/:setId`.
bool _isDeclared(List<String> segments, Set<String> routes) {
  final patterns = [
    for (final route in routes) route.split('/').where((segment) => segment.isNotEmpty).toList(),
  ];

  bool prefixMatches(List<String> pattern, int length) {
    for (var i = 0; i < length; i++) {
      if (!pattern[i].startsWith(':') && pattern[i] != segments[i]) return false;
    }
    return true;
  }

  bool isLiteralAt(int index) => patterns.any(
        (pattern) => pattern.length > index && pattern[index] == segments[index] && prefixMatches(pattern, index),
      );

  return patterns.any((pattern) {
    if (pattern.length != segments.length) return false;
    for (var i = 0; i < pattern.length; i++) {
      final ok = pattern[i].startsWith(':') ? !isLiteralAt(i) : pattern[i] == segments[i];
      if (!ok) return false;
    }
    return true;
  });
}
