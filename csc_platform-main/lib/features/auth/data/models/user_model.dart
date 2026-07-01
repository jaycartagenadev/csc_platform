import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/user.dart';

/// User model for Firestore serialization/deserialization
class UserModel extends User {
  const UserModel({
    required super.id,
    required super.email,
    super.studentId,
    super.idNumber,
    required super.firstName,
    required super.lastName,
    required super.role,
    super.profileImageUrl,
    super.department,
    super.yearLevel,
    required super.createdAt,
    super.lastLoginAt,
  });

  /// Create a UserModel from a Firestore document snapshot
  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    // Handle 'name' field (single name) or 'firstName'/'lastName' fields
    String firstName = '';
    String lastName = '';
    
    if (data['firstName'] != null || data['first_name'] != null) {
      firstName = data['firstName'] as String? ?? data['first_name'] as String? ?? '';
      lastName = data['lastName'] as String? ?? data['last_name'] as String? ?? '';
    } else if (data['name'] != null) {
      // Split name into first and last name
      final nameParts = (data['name'] as String).split(' ');
      firstName = nameParts.isNotEmpty ? nameParts.first : 'Student';
      lastName = nameParts.length > 1 ? nameParts.sublist(1).join(' ') : '';
    }
    
    return UserModel(
      id: doc.id,
      email: data['email'] as String? ?? '',
      studentId: data['studentId'] as String?,
      idNumber: data['idNumber'] as String?,
      firstName: firstName,
      lastName: lastName,
      role: _mapFirestoreRole(data['role'] as String?),
      profileImageUrl: data['profileImageUrl'] as String? ?? data['photoURL'] as String?,
      department: data['department'] as String?,
      yearLevel: data['yearLevel'] as String?,
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      lastLoginAt: data['lastLoginAt'] != null
          ? (data['lastLoginAt'] as Timestamp).toDate()
          : null,
    );
  }

  /// Map Firestore role string to UserRole
  static UserRole _mapFirestoreRole(String? role) {
    switch (role?.toLowerCase()) {
      case 'admin':
      case 'officer':
        return UserRole.officer;
      case 'student':
      default:
        return UserRole.student;
    }
  }

  /// Convert to Firestore document data
  Map<String, dynamic> toFirestore() {
    return {
      'email': email,
      'studentId': studentId,
      'idNumber': idNumber,
      'firstName': firstName,
      'lastName': lastName,
      'role': role.name,
      'profileImageUrl': profileImageUrl,
      'department': department,
      'yearLevel': yearLevel,
      'createdAt': Timestamp.fromDate(createdAt),
      'lastLoginAt': lastLoginAt != null 
          ? Timestamp.fromDate(lastLoginAt!) 
          : FieldValue.serverTimestamp(),
    };
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String? ?? json['uid'] as String? ?? '',
      email: json['email'] as String? ?? '',
      studentId: json['student_id'] as String? ?? json['studentId'] as String?,
      idNumber: json['id_number'] as String? ?? json['idNumber'] as String?,
      firstName: json['first_name'] as String? ?? json['firstName'] as String? ?? '',
      lastName: json['last_name'] as String? ?? json['lastName'] as String? ?? '',
      role: UserRole.fromString(json['role'] as String? ?? 'student'),
      profileImageUrl: json['profile_image_url'] as String? ?? json['profileImageUrl'] as String?,
      department: json['department'] as String?,
      yearLevel: json['year_level'] as String? ?? json['yearLevel'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : json['createdAt'] != null
              ? (json['createdAt'] as Timestamp).toDate()
              : DateTime.now(),
      lastLoginAt: json['last_login_at'] != null
          ? DateTime.parse(json['last_login_at'] as String)
          : json['lastLoginAt'] != null
              ? (json['lastLoginAt'] as Timestamp).toDate()
              : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'student_id': studentId,
      'id_number': idNumber,
      'first_name': firstName,
      'last_name': lastName,
      'role': role.name,
      'profile_image_url': profileImageUrl,
      'department': department,
      'year_level': yearLevel,
      'created_at': createdAt.toIso8601String(),
      'last_login_at': lastLoginAt?.toIso8601String(),
    };
  }

  factory UserModel.fromEntity(User user) {
    return UserModel(
      id: user.id,
      email: user.email,
      studentId: user.studentId,
      idNumber: user.idNumber,
      firstName: user.firstName,
      lastName: user.lastName,
      role: user.role,
      profileImageUrl: user.profileImageUrl,
      department: user.department,
      yearLevel: user.yearLevel,
      createdAt: user.createdAt,
      lastLoginAt: user.lastLoginAt,
    );
  }
}
