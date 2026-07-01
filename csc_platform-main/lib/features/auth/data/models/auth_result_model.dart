import '../../domain/entities/auth_result.dart';
import 'user_model.dart';

/// Auth result model for API serialization/deserialization
class AuthResultModel extends AuthResult {
  const AuthResultModel({
    required super.user,
    required super.accessToken,
    required super.refreshToken,
    required super.expiresAt,
  });

  factory AuthResultModel.fromJson(Map<String, dynamic> json) {
    return AuthResultModel(
      user: UserModel.fromJson(json['user'] as Map<String, dynamic>),
      accessToken: json['access_token'] as String,
      refreshToken: json['refresh_token'] as String,
      expiresAt: DateTime.parse(json['expires_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user': (user as UserModel).toJson(),
      'access_token': accessToken,
      'refresh_token': refreshToken,
      'expires_at': expiresAt.toIso8601String(),
    };
  }

  factory AuthResultModel.fromEntity(AuthResult result) {
    return AuthResultModel(
      user: result.user,
      accessToken: result.accessToken,
      refreshToken: result.refreshToken,
      expiresAt: result.expiresAt,
    );
  }
}
