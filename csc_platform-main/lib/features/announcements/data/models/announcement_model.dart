import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/announcement.dart';

/// Announcement model for Firestore serialization/deserialization
class AnnouncementModel extends Announcement {
  const AnnouncementModel({
    required super.id,
    required super.title,
    required super.content,
    super.summary,
    required super.priority,
    required super.authorId,
    required super.authorName,
    super.attachments,
    required super.publishedAt,
    super.expiresAt,
    super.isRead,
    super.tags,
  });

  /// Create an AnnouncementModel from a Firestore document snapshot
  factory AnnouncementModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    return AnnouncementModel(
      id: doc.id,
      title: data['title'] as String? ?? '',
      content: data['content'] as String? ?? data['description'] as String? ?? '',
      summary: data['summary'] as String?,
      priority: _mapFirestorePriority(data['priority'] as String?),
      authorId: data['createdBy'] as String? ?? '',
      authorName: data['authorName'] as String? ?? data['createdBy'] as String? ?? 'Admin',
      attachments: (data['attachments'] as List<dynamic>?)
              ?.map((e) => AnnouncementAttachmentModel.fromFirestore(e as Map<String, dynamic>))
              .toList() ??
          [],
      publishedAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      expiresAt: data['expiresAt'] != null
          ? (data['expiresAt'] as Timestamp).toDate()
          : null,
      isRead: data['isRead'] as bool? ?? false,
      tags: (data['tags'] as List<dynamic>?)?.cast<String>() ?? [],
    );
  }

  /// Map Firestore priority string to AnnouncementPriority
  static AnnouncementPriority _mapFirestorePriority(String? priority) {
    switch (priority?.toLowerCase()) {
      case 'high':
      case 'urgent':
        return AnnouncementPriority.high;
      case 'low':
        return AnnouncementPriority.low;
      case 'normal':
      default:
        return AnnouncementPriority.normal;
    }
  }

  factory AnnouncementModel.fromJson(Map<String, dynamic> json) {
    return AnnouncementModel(
      id: json['id'] as String,
      title: json['title'] as String,
      content: json['content'] as String,
      summary: json['summary'] as String?,
      priority: AnnouncementPriority.fromString(json['priority'] as String? ?? 'normal'),
      authorId: json['author_id'] as String? ?? json['createdBy'] as String? ?? '',
      authorName: json['author_name'] as String? ?? json['authorName'] as String? ?? 'Admin',
      attachments: (json['attachments'] as List<dynamic>?)
              ?.map((e) => AnnouncementAttachmentModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      publishedAt: json['published_at'] != null
          ? DateTime.parse(json['published_at'] as String)
          : json['createdAt'] != null
              ? (json['createdAt'] as Timestamp).toDate()
              : DateTime.now(),
      expiresAt: json['expires_at'] != null
          ? DateTime.parse(json['expires_at'] as String)
          : null,
      isRead: json['is_read'] as bool? ?? json['isRead'] as bool? ?? false,
      tags: (json['tags'] as List<dynamic>?)?.cast<String>() ?? [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'summary': summary,
      'priority': priority.name,
      'author_id': authorId,
      'author_name': authorName,
      'attachments': attachments
          .map((e) => (e as AnnouncementAttachmentModel).toJson())
          .toList(),
      'published_at': publishedAt.toIso8601String(),
      'expires_at': expiresAt?.toIso8601String(),
      'is_read': isRead,
      'tags': tags,
    };
  }

  /// Create a copy with isRead updated
  AnnouncementModel copyWithRead(bool read) {
    return AnnouncementModel(
      id: id,
      title: title,
      content: content,
      summary: summary,
      priority: priority,
      authorId: authorId,
      authorName: authorName,
      attachments: attachments,
      publishedAt: publishedAt,
      expiresAt: expiresAt,
      isRead: read,
      tags: tags,
    );
  }
}

/// Announcement attachment model
class AnnouncementAttachmentModel extends AnnouncementAttachment {
  const AnnouncementAttachmentModel({
    required super.id,
    required super.name,
    required super.url,
    required super.mimeType,
    required super.sizeInBytes,
  });

  /// Create from Firestore map
  factory AnnouncementAttachmentModel.fromFirestore(Map<String, dynamic> data) {
    return AnnouncementAttachmentModel(
      id: data['id'] as String? ?? '',
      name: data['name'] as String? ?? 'attachment',
      url: data['url'] as String? ?? '',
      mimeType: data['mimeType'] as String? ?? data['mime_type'] as String? ?? 'application/octet-stream',
      sizeInBytes: data['sizeInBytes'] as int? ?? data['size_in_bytes'] as int? ?? 0,
    );
  }

  factory AnnouncementAttachmentModel.fromJson(Map<String, dynamic> json) {
    return AnnouncementAttachmentModel(
      id: json['id'] as String,
      name: json['name'] as String,
      url: json['url'] as String,
      mimeType: json['mime_type'] as String? ?? json['mimeType'] as String? ?? 'application/octet-stream',
      sizeInBytes: json['size_in_bytes'] as int? ?? json['sizeInBytes'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'url': url,
      'mime_type': mimeType,
      'size_in_bytes': sizeInBytes,
    };
  }
}
