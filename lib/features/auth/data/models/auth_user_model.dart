import 'package:firebase_auth/firebase_auth.dart';

import '../../domain/entities/app_user.dart';

class AuthUserModel {
  const AuthUserModel({
    required this.id,
    required this.email,
    this.displayName,
  });

  factory AuthUserModel.fromFirebaseUser(User user) {
    final cleanDisplayName = _normalizeDisplayName(user.displayName);

    return AuthUserModel(
      id: user.uid,
      email: user.email ?? 'Tai khoan Firebase',
      displayName: cleanDisplayName,
    );
  }

  final String id;
  final String email;
  final String? displayName;

  AppUser toEntity() {
    return AppUser(
      id: id,
      email: email,
      displayName: displayName,
    );
  }

  static String? _normalizeDisplayName(String? displayName) {
    final cleanName = displayName?.trim();
    if (cleanName == null || cleanName.isEmpty) {
      return null;
    }
    return cleanName;
  }
}
