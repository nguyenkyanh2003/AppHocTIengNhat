import '../../../core/network/api_client.dart';

/// Một bài đọc trong mục Tin tức.
///
/// Bài hiện có do AI soạn để luyện đọc, không phải tin thời sự, nên model không
/// có nguồn báo hay lượt xem (API cũng không trả hai trường đó).
class News {
  const News({
    required this.id,
    required this.title,
    required this.description,
    required this.contentHtml,
    required this.createdAt,
    this.imageUrl,
    this.level,
  });

  factory News.fromJson(Map<String, dynamic> json) {
    final image = json['image_url'] as String?;
    return News(
      id: json['_id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      contentHtml: json['content_html'] as String? ?? '',
      imageUrl: image == null || image.isEmpty ? null : ApiClient.resolveAssetUrl(image),
      level: json['level'] as String?,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
    );
  }

  final String id;
  final String title;
  final String description;
  final String contentHtml;

  /// Địa chỉ đầy đủ của ảnh bìa (đường dẫn tương đối của server đã được nối host).
  /// Ảnh hiện có cũng do AI tạo; nơi hiện ảnh to phải ghi rõ điều đó.
  final String? imageUrl;
  final String? level;
  final DateTime createdAt;

  String get timeAgo {
    final difference = DateTime.now().difference(createdAt);
    if (difference.inMinutes < 1) return 'Vừa xong';
    if (difference.inHours < 1) return '${difference.inMinutes} phút trước';
    if (difference.inDays < 1) return '${difference.inHours} giờ trước';
    if (difference.inDays < 7) return '${difference.inDays} ngày trước';
    if (difference.inDays < 30) return '${(difference.inDays / 7).floor()} tuần trước';
    return '${(difference.inDays / 30).floor()} tháng trước';
  }
}
