import 'package:flutter/material.dart';

import '../../features/auth/widgets/logout_tile.dart';
import '../../features/srs/widgets/srs_due_badge.dart';
import '../localization/app_localizations.dart';
import '../theme/app_tokens.dart';

/// Một mục dẫn tới màn hình cụ thể bên trong một nhóm.
@immutable
class AppNavEntry {
  const AppNavEntry({
    required this.path,
    required this.label,
    required this.icon,
    required this.color,
    this.subtitle,
    this.trailing,
    this.group,
    this.featured = false,
  });

  final String path;
  final String label;
  final String? subtitle;
  final IconData icon;
  final Color color;

  /// Tiêu đề nhóm chứa mục này trên trang hub.
  ///
  /// Mười ô phẳng cùng cỡ buộc người học phải đọc hết mới tìm ra mục mình cần;
  /// giới hạn bộ nhớ làm việc là bốn mục một nhóm. `null` nghĩa là mục không
  /// thuộc nhóm nào (ví dụ [featured]).
  final String? group;

  /// Lối đi chính của nhóm — dựng thành một thẻ rộng cả hàng ở đầu trang.
  ///
  /// Mỗi hub có **nhiều nhất một** mục như vậy: nếu mọi thứ đều nổi bật thì
  /// không gì nổi bật.
  final bool featured;

  /// Phần hiển thị động bên phải ô (ví dụ badge số thẻ đến hạn). Chỉ là hàm
  /// dựng widget — số liệu nằm ở provider, không nằm trong metadata này.
  final WidgetBuilder? trailing;
}

/// Một đích đến của thanh điều hướng chính.
///
/// [entries] rỗng nghĩa là đích đến này tự nó là một màn hình (`/home`,
/// `/progress`); có phần tử nghĩa là nó là trang hub liệt kê các mục con.
@immutable
class AppDestination {
  const AppDestination({
    required this.path,
    required this.label,
    required this.icon,
    required this.selectedIcon,
    this.entries = const [],
    this.relatedPaths = const [],
    this.adminOnly = false,
    this.footer,
  });

  final String path;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final List<AppNavEntry> entries;

  /// Màn con không nằm trong [entries] nhưng vẫn thuộc đích đến này, để thanh điều
  /// hướng tô sáng đúng mục khi đang ở đó.
  final List<String> relatedPaths;
  final bool adminOnly;

  /// Ô hành động đặt sau mọi mục của trang hub (ví dụ Đăng xuất).
  ///
  /// Tách khỏi [entries] vì nó là một thao tác, không phải trang để điều hướng
  /// tới: không có đường dẫn, không tô sáng thanh điều hướng.
  final WidgetBuilder? footer;

  bool get isHub => entries.isNotEmpty;

  /// Mục chính của hub, hoặc `null` nếu hub không đề cử mục nào.
  AppNavEntry? get featured {
    for (final entry in entries) {
      if (entry.featured) return entry;
    }
    return null;
  }

  /// Các mục không phải [featured], gom theo [AppNavEntry.group] và giữ đúng
  /// thứ tự khai báo của cả nhóm lẫn mục trong nhóm.
  ///
  /// Khoá `null` là nhóm không tên, dựng trước mọi nhóm có tiêu đề.
  Map<String?, List<AppNavEntry>> get groups {
    final grouped = <String?, List<AppNavEntry>>{};
    for (final entry in entries) {
      if (entry.featured) continue;
      grouped.putIfAbsent(entry.group, () => []).add(entry);
    }
    return grouped;
  }
}

/// Nguồn sự thật duy nhất của điều hướng chính.
///
/// Thanh dưới, rail và các trang hub đều đọc từ đây, nên mobile và desktop
/// không thể lệch danh sách đích đến.
abstract final class AppNavigation {
  static List<AppDestination> destinations(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return [
      AppDestination(
        path: '/home',
        label: l10n.home,
        icon: Icons.home_outlined,
        selectedIcon: Icons.home,
      ),
      AppDestination(
        path: '/study',
        label: l10n.lessons,
        icon: Icons.school_outlined,
        selectedIcon: Icons.school,
        relatedPaths: const ['/exercise-history', '/jlpt-practice'],
        entries: const [
          // Lộ trình là con đường, danh sách bài là chỗ tra. Hai việc khác
          // nhau, nên hai mục — nhưng chỉ con đường được đề cử.
          AppNavEntry(
            path: '/roadmap',
            label: 'Lộ trình',
            subtitle: 'Bài nào đã xong, bài nào học tiếp',
            icon: Icons.route_outlined,
            color: AppColors.lesson,
            featured: true,
          ),
          AppNavEntry(
            path: '/lessons',
            label: 'Bài học',
            subtitle: 'Danh sách đầy đủ, tìm theo chủ đề',
            icon: Icons.menu_book_outlined,
            color: AppColors.lesson,
            group: 'Kho nội dung',
          ),
          AppNavEntry(
            path: '/vocabulary',
            label: 'Từ vựng',
            subtitle: 'Tra cứu và bộ thẻ',
            icon: Icons.spellcheck,
            color: AppColors.vocabulary,
            group: 'Kho nội dung',
          ),
          AppNavEntry(
            path: '/kanji',
            label: 'Kanji',
            subtitle: 'Chữ Hán theo trình độ',
            icon: Icons.draw_outlined,
            color: AppColors.kanji,
            group: 'Kho nội dung',
          ),
          AppNavEntry(
            path: '/grammar',
            label: 'Ngữ pháp',
            subtitle: 'Mẫu câu và cách dùng',
            icon: Icons.rule,
            color: AppColors.grammar,
            group: 'Kho nội dung',
          ),
          AppNavEntry(
            path: '/kana',
            label: 'Bảng chữ cái',
            subtitle: 'Hiragana và Katakana: nghe, viết, luyện',
            icon: Icons.translate,
            color: AppColors.lesson,
            group: 'Luyện tập',
          ),
          AppNavEntry(
            path: '/exercise',
            label: 'Bài tập',
            subtitle: 'Luyện tập theo chủ đề',
            icon: Icons.quiz_outlined,
            color: AppColors.exercise,
            group: 'Luyện tập',
          ),
          AppNavEntry(
            path: '/hanviet',
            label: 'Đoán nghĩa qua Hán Việt',
            subtitle: 'Dựa vào âm Hán Việt để đoán từ tiếng Nhật',
            icon: Icons.psychology_alt_outlined,
            color: AppColors.kanji,
            group: 'Luyện tập',
          ),
          AppNavEntry(
            path: '/jlpt',
            label: 'JLPT',
            subtitle: 'Đề thi thử',
            icon: Icons.workspace_premium_outlined,
            color: AppColors.jlpt,
            group: 'Luyện tập',
          ),
          AppNavEntry(
            path: '/listening',
            label: 'Luyện nghe',
            subtitle: 'Hội thoại thật theo tình huống, kèm câu hỏi',
            icon: Icons.headphones_outlined,
            color: AppColors.listening,
            group: 'Nghe, đọc và tra',
          ),
          AppNavEntry(
            path: '/news',
            label: 'Tin tức',
            subtitle: 'Đọc hiểu tiếng Nhật',
            icon: Icons.newspaper_outlined,
            color: AppColors.news,
            group: 'Nghe, đọc và tra',
          ),
          AppNavEntry(
            path: '/search',
            label: 'Tìm kiếm',
            subtitle: 'Tra toàn bộ nội dung',
            icon: Icons.search,
            color: AppColors.info,
            group: 'Nghe, đọc và tra',
          ),
        ],
      ),
      AppDestination(
        path: '/review',
        label: l10n.review,
        icon: Icons.style_outlined,
        selectedIcon: Icons.style,
        relatedPaths: const ['/leaderboard', '/friend-leaderboard'],
        entries: const [
          AppNavEntry(
            path: '/srs',
            label: 'Ôn tập hôm nay',
            subtitle: 'Từ vựng, Kanji và câu sai đến hạn ôn',
            icon: Icons.event_repeat_outlined,
            color: AppColors.primary,
            trailing: SrsDueBadge.builder,
            featured: true,
          ),
          AppNavEntry(
            path: '/flashcards',
            label: 'Bộ thẻ',
            subtitle: 'Bộ thẻ tự tạo',
            icon: Icons.style_outlined,
            color: AppColors.vocabulary,
            group: 'Tự ôn',
          ),
          AppNavEntry(
            path: '/notebook',
            label: 'Sổ tay',
            subtitle: 'Ghi chú của bạn',
            icon: Icons.book_outlined,
            color: AppColors.notebook,
            group: 'Tự ôn',
          ),
          AppNavEntry(
            path: '/streak',
            label: 'Chuỗi ngày',
            subtitle: 'Chuỗi, mục tiêu XP và cấp',
            icon: Icons.local_fire_department_outlined,
            color: AppColors.warning,
            group: 'Động lực',
          ),
          AppNavEntry(
            path: '/achievements',
            label: 'Thành tích',
            subtitle: 'Huy hiệu đã đạt',
            icon: Icons.emoji_events_outlined,
            color: AppColors.secondary,
            group: 'Động lực',
          ),
        ],
      ),
      AppDestination(
        path: '/progress',
        label: l10n.progress,
        icon: Icons.insights_outlined,
        selectedIcon: Icons.insights,
        relatedPaths: const ['/learning-history', '/statistics', '/goals'],
      ),
      AppDestination(
        path: '/account',
        label: l10n.account,
        icon: Icons.person_outline,
        selectedIcon: Icons.person,
        footer: (_) => const LogoutTile(),
        // `/change-password` và `/notification-settings` không còn là ô ở đây:
        // chúng là cài đặt, nên nằm trong màn Cài đặt. Riêng "Cài đặt thông báo"
        // từng đứng ngay cạnh "Thông báo" — hai nhãn lệch nhau một chữ ở cùng
        // một cấp là cách chắc chắn nhất để người học bấm sai. Vẫn giữ ở đây để
        // thanh điều hướng tô sáng đúng mục Tài khoản khi đang mở hai màn đó.
        //
        // `/payment` (Gói dịch vụ) tạm ẩn: app phải miễn phí theo giấy phép nội
        // dung (README) và chưa nối cổng thanh toán. Route giữ nguyên cho yêu cầu
        // đã gửi và trang quản trị giao dịch; mở lại thì thêm một `AppNavEntry`.
        relatedPaths: const ['/change-password', '/notification-settings', '/payment'],
        entries: const [
          AppNavEntry(
            path: '/profile',
            label: 'Hồ sơ',
            subtitle: 'Tên, email, trình độ',
            icon: Icons.badge_outlined,
            color: AppColors.primary,
            group: 'Tài khoản',
          ),
          AppNavEntry(
            path: '/settings',
            label: 'Cài đặt',
            subtitle: 'Giao diện, thông báo, mật khẩu',
            icon: Icons.settings_outlined,
            color: AppColors.neutral,
            group: 'Tài khoản',
          ),
          AppNavEntry(
            path: '/notifications',
            label: 'Thông báo',
            subtitle: 'Tin nhắn và nhắc nhở đã nhận',
            icon: Icons.notifications_outlined,
            color: AppColors.info,
            group: 'Tài khoản',
          ),
          // Nhóm đầu là lưới hai cột: bốn ô thì không ô nào đứng lẻ một hàng.
          AppNavEntry(
            path: '/offline-mode',
            label: 'Ngoại tuyến',
            subtitle: 'Dữ liệu đã tải sẵn',
            icon: Icons.cloud_off_outlined,
            color: AppColors.neutral,
            group: 'Tài khoản',
          ),
          AppNavEntry(
            path: '/export',
            label: 'Xuất dữ liệu',
            subtitle: 'Tải bản sao dữ liệu học',
            icon: Icons.download_outlined,
            color: AppColors.accent,
            group: 'Dữ liệu và hỗ trợ',
          ),
          AppNavEntry(
            path: '/report',
            label: 'Báo lỗi và góp ý',
            subtitle: 'Gửi lỗi nội dung hoặc ý tưởng',
            icon: Icons.flag_outlined,
            color: AppColors.error,
            group: 'Dữ liệu và hỗ trợ',
          ),
          AppNavEntry(
            path: '/help',
            label: 'Trợ giúp',
            subtitle: 'Câu hỏi thường gặp',
            icon: Icons.help_outline,
            color: AppColors.neutral,
            group: 'Dữ liệu và hỗ trợ',
          ),
        ],
      ),
      const AppDestination(
        path: '/admin',
        label: 'Quản trị',
        icon: Icons.admin_panel_settings_outlined,
        selectedIcon: Icons.admin_panel_settings,
        adminOnly: true,
        entries: [
          AppNavEntry(
            path: '/admin/dashboard',
            label: 'Bảng điều khiển',
            subtitle: 'Số liệu tổng quan',
            icon: Icons.dashboard_outlined,
            color: AppColors.primary,
            group: 'Tổng quan',
          ),
          AppNavEntry(
            path: '/admin/analytics',
            label: 'Thống kê',
            subtitle: 'Hoạt động hệ thống',
            icon: Icons.analytics_outlined,
            color: AppColors.progress,
            group: 'Tổng quan',
          ),
          AppNavEntry(
            path: '/admin/content',
            label: 'Nội dung',
            subtitle: 'Bài học, từ vựng, kanji',
            icon: Icons.library_books_outlined,
            color: AppColors.lesson,
            group: 'Nội dung',
          ),
          AppNavEntry(
            path: '/admin/exercises',
            label: 'Bài tập',
            subtitle: 'Câu hỏi và đáp án',
            icon: Icons.quiz_outlined,
            color: AppColors.exercise,
            group: 'Nội dung',
          ),
          AppNavEntry(
            path: '/admin/achievements',
            label: 'Thành tích',
            subtitle: 'Huy hiệu và điều kiện',
            icon: Icons.emoji_events_outlined,
            color: AppColors.secondary,
            group: 'Nội dung',
          ),
          AppNavEntry(
            path: '/admin/users',
            label: 'Người dùng',
            subtitle: 'Tài khoản và phân quyền',
            icon: Icons.people_outline,
            color: AppColors.info,
            group: 'Người dùng',
          ),
          AppNavEntry(
            path: '/admin/transactions',
            label: 'Giao dịch',
            subtitle: 'Lịch sử thanh toán',
            icon: Icons.receipt_long_outlined,
            color: AppColors.accent,
            group: 'Người dùng',
          ),
          AppNavEntry(
            path: '/admin/reports',
            label: 'Báo cáo',
            subtitle: 'Phản hồi từ người học',
            icon: Icons.flag_outlined,
            color: AppColors.error,
            group: 'Phản hồi',
          ),
        ],
      ),
    ];
  }

  /// Đích đến hiển thị cho một người dùng, theo quyền.
  static List<AppDestination> visibleDestinations(
    BuildContext context, {
    required bool isAdmin,
  }) =>
      destinations(context)
          .where((d) => !d.adminOnly || isAdmin)
          .toList(growable: false);

  /// Chỉ số đích đến đang mở, suy từ URL hiện tại.
  ///
  /// Trang của một mục con (`/profile` trong hub Tài khoản) tô sáng đích đến
  /// chứa mục đó: đường dẫn mục con không nằm dưới đường dẫn hub, nên chỉ so
  /// tiền tố hub thì thanh dưới rơi về ô đầu tiên và tô sáng nhầm Trang chủ.
  ///
  /// Trả `-1` khi trang hiện tại không thuộc đích đến nào, để shell không tô
  /// sáng nhầm mục.
  static int indexOfLocation(
    List<AppDestination> destinations,
    String location,
  ) {
    var best = -1;
    var bestLength = 0;
    for (var i = 0; i < destinations.length; i++) {
      final destination = destinations[i];
      for (final path in [
        destination.path,
        for (final entry in destination.entries) entry.path,
        ...destination.relatedPaths,
      ]) {
        if (_isUnder(location, path) && path.length > bestLength) {
          best = i;
          bestLength = path.length;
        }
      }
    }
    return best;
  }

  static bool _isUnder(String location, String path) =>
      location == path || location.startsWith('$path/');
}
