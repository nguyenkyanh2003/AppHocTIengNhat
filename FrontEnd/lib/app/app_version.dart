/// Phiên bản hiện ở màn Về ứng dụng.
///
/// Bản build lấy số phiên bản từ `version:` trong pubspec.yaml; hai số ở đây
/// phải khớp với dòng đó, và `test/app_version_test.dart` giữ chúng khớp nhau.
/// Nâng phiên bản là sửa cả hai chỗ trong cùng một commit.
const appVersion = '1.0.0';
const appBuildNumber = 1;

/// Dạng hiển thị: `1.0.0 (bản 1)`.
const appVersionLabel = '$appVersion (bản $appBuildNumber)';
