import 'package:firebase_auth/firebase_auth.dart';

import '../../../../core/error/app_exception.dart';
import '../models/auth_user_model.dart';

abstract interface class AuthRemoteDataSource {
  Stream<AuthUserModel?> authStateChanges();

  Future<AuthUserModel> signInWithEmailAndPassword({
    required String email,
    required String password,
  });

  Future<AuthUserModel> signUpWithEmailAndPassword({
    required String email,
    required String password,
    String? displayName,
  });

  Future<void> signOut();
}

class FirebaseAuthRemoteDataSource implements AuthRemoteDataSource {
  const FirebaseAuthRemoteDataSource(this._firebaseAuth);

  final FirebaseAuth _firebaseAuth;

  @override
  Stream<AuthUserModel?> authStateChanges() {
    return _firebaseAuth.authStateChanges().map((user) {
      if (user == null) {
        return null;
      }
      return AuthUserModel.fromFirebaseUser(user);
    });
  }

  @override
  Future<AuthUserModel> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) {
    return _guardAuthCall(() async {
      final cleanEmail = _normalizeEmail(email);
      _validateEmail(cleanEmail);
      _validatePassword(password);

      final credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AppException('Khong the doc thong tin tai khoan.');
      }
      return AuthUserModel.fromFirebaseUser(user);
    });
  }

  @override
  Future<AuthUserModel> signUpWithEmailAndPassword({
    required String email,
    required String password,
    String? displayName,
  }) {
    return _guardAuthCall(() async {
      final cleanEmail = _normalizeEmail(email);
      final cleanDisplayName = _normalizeDisplayName(displayName);
      _validateEmail(cleanEmail);
      _validatePassword(password);

      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AppException('Khong the tao tai khoan.');
      }

      if (cleanDisplayName != null) {
        await user.updateDisplayName(cleanDisplayName);
        await user.reload();
        final currentUser = _firebaseAuth.currentUser;
        return AuthUserModel.fromFirebaseUser(currentUser ?? user);
      }

      return AuthUserModel.fromFirebaseUser(user);
    });
  }

  @override
  Future<void> signOut() {
    return _guardAuthCall(_firebaseAuth.signOut);
  }

  Future<T> _guardAuthCall<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseAuthException catch (error) {
      throw AppException(_authErrorMessage(error));
    } on AppException {
      rethrow;
    } catch (_) {
      throw const AppException('Da co loi xay ra. Vui long thu lai.');
    }
  }

  String _normalizeEmail(String email) => email.trim();

  String? _normalizeDisplayName(String? displayName) {
    final cleanName = displayName?.trim();
    if (cleanName == null || cleanName.isEmpty) {
      return null;
    }
    return cleanName;
  }

  void _validateEmail(String email) {
    if (email.isEmpty) {
      throw const AppException('Nhap email cua ban');
    }
    if (!email.contains('@') || !email.contains('.')) {
      throw const AppException('Email khong hop le');
    }
  }

  void _validatePassword(String password) {
    if (password.isEmpty) {
      throw const AppException('Nhap mat khau');
    }
    if (password.length < 6) {
      throw const AppException('Mat khau toi thieu 6 ky tu');
    }
  }

  String _authErrorMessage(FirebaseAuthException error) {
    switch (error.code) {
      case 'invalid-email':
        return 'Email khong hop le.';
      case 'user-disabled':
        return 'Tai khoan nay da bi vo hieu hoa.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email hoac mat khau khong dung.';
      case 'email-already-in-use':
        return 'Email nay da duoc su dung.';
      case 'weak-password':
        return 'Mat khau qua yeu.';
      case 'operation-not-allowed':
        return 'Dang nhap bang email/mat khau chua duoc bat trong Firebase.';
      case 'network-request-failed':
        return 'Khong co ket noi mang. Vui long thu lai.';
      default:
        return error.message ?? 'Khong the xac thuc. Vui long thu lai.';
    }
  }
}
