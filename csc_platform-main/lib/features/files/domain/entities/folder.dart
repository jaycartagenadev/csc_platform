import 'package:equatable/equatable.dart';
import 'document.dart';

/// Folder entity for organizing documents
class Folder extends Equatable {
  final String id;
  final String name;
  final String? description;
  final String? parentId;
  final int documentCount;
  final int subfolderCount;
  final DocumentPermission permission;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Folder({
    required this.id,
    required this.name,
    this.description,
    this.parentId,
    this.documentCount = 0,
    this.subfolderCount = 0,
    required this.permission,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isRoot => parentId == null;

  @override
  List<Object?> get props => [
        id,
        name,
        description,
        parentId,
        documentCount,
        subfolderCount,
        permission,
        createdAt,
        updatedAt,
      ];
}
