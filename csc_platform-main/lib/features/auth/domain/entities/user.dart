import 'package:equatable/equatable.dart';

/// User entity representing the core user data
class User extends Equatable {
  final String id;
  final String email;
  final String? studentId;
  final String? idNumber;
  final String firstName;
  final String lastName;
  final UserRole role;
  final String? profileImageUrl;
  final String? department;
  final String? yearLevel;
  final DateTime createdAt;
  final DateTime? lastLoginAt;

  const User({
    required this.id,
    required this.email,
    this.studentId,
    this.idNumber,
    required this.firstName,
    required this.lastName,
    required this.role,
    this.profileImageUrl,
    this.department,
    this.yearLevel,
    required this.createdAt,
    this.lastLoginAt,
  });

  String get fullName {
    final name = '$firstName $lastName'.trim();
    return name.isEmpty ? email.split('@').first : name;
  }

  bool get isStudent => role == UserRole.student;
  bool get isOfficer => role == UserRole.officer;
  bool get isGuest => role == UserRole.guest;

  @override
  List<Object?> get props => [
        id,
        email,
        studentId,
        idNumber,
        firstName,
        lastName,
        role,
        profileImageUrl,
        department,
        yearLevel,
        createdAt,
        lastLoginAt,
      ];
}

/// User roles enum
enum UserRole {
  student,
  officer,
  guest;

  static UserRole fromString(String value) {
    switch (value.toLowerCase()) {
      case 'student':
        return UserRole.student;
      case 'officer':
        return UserRole.officer;
      case 'guest':
        return UserRole.guest;
      default:
        return UserRole.student;
    }
  }

  String get displayName {
    switch (this) {
      case UserRole.student:
        return 'Student';
      case UserRole.officer:
        return 'Officer';
      case UserRole.guest:
        return 'Guest';
    }
  }
}
