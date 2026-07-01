import 'package:equatable/equatable.dart';

/// Announcement entity
class Announcement extends Equatable {
  final String id;
  final String title;
  final String content;
  final String? summary;
  final AnnouncementPriority priority;
  final String authorId;
  final String authorName;
  final List<AnnouncementAttachment> attachments;
  final DateTime publishedAt;
  final DateTime? expiresAt;
  final bool isRead;
  final List<String> tags;

  const Announcement({
    required this.id,
    required this.title,
    required this.content,
    this.summary,
    required this.priority,
    required this.authorId,
    required this.authorName,
    this.attachments = const [],
    required this.publishedAt,
    this.expiresAt,
    this.isRead = false,
    this.tags = const [],
  });

  bool get isExpired =>
      expiresAt != null && DateTime.now().isAfter(expiresAt!);

  bool get isHighPriority => priority == AnnouncementPriority.high;

  @override
  List<Object?> get props => [
        id,
        title,
        content,
        summary,
        priority,
        authorId,
        authorName,
        attachments,
        publishedAt,
        expiresAt,
        isRead,
        tags,
      ];
}

/// Announcement priority levels
enum AnnouncementPriority {
  low,
  normal,
  high;

  static AnnouncementPriority fromString(String value) {
    switch (value.toLowerCase()) {
      case 'high':
        return AnnouncementPriority.high;
      case 'low':
        return AnnouncementPriority.low;
      default:
        return AnnouncementPriority.normal;
    }
  }

  String get displayName {
    switch (this) {
      case AnnouncementPriority.high:
        return 'Important';
      case AnnouncementPriority.normal:
        return 'Normal';
      case AnnouncementPriority.low:
        return 'Low';
    }
  }
}

/// Announcement attachment
class AnnouncementAttachment extends Equatable {
  final String id;
  final String name;
  final String url;
  final String mimeType;
  final int sizeInBytes;

  const AnnouncementAttachment({
    required this.id,
    required this.name,
    required this.url,
    required this.mimeType,
    required this.sizeInBytes,
  });

  String get formattedSize {
    if (sizeInBytes < 1024) {
      return '$sizeInBytes B';
    } else if (sizeInBytes < 1024 * 1024) {
      return '${(sizeInBytes / 1024).toStringAsFixed(1)} KB';
    } else {
      return '${(sizeInBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
  }

  @override
  List<Object?> get props => [id, name, url, mimeType, sizeInBytes];
}
