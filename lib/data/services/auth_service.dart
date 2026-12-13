import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Minimal user snapshot used by the UI / sync layer. We keep this DTO rather
/// than leaking `firebase_auth`'s `User` object around.
class AuthUser {
  const AuthUser({required this.uid, required this.email, this.displayName});
  final String uid;
  final String email;
  final String? displayName;

  @override
  String toString() => 'AuthUser($uid, $email)';
}

/// Result of an auth attempt.
sealed class AuthResult {
  const AuthResult();
}

class AuthSuccess extends AuthResult {
  const AuthSuccess(this.user);
  final AuthUser user;
}

class AuthFailure extends AuthResult {
  const AuthFailure(this.reason);
  final String reason;
}

/// Wraps Firebase Auth + Google Sign-in for the premium cloud-sync tier.
///
/// The app is fully functional offline; this service is only invoked when a
/// premium user opts into cloud sync. All methods degrade gracefully: if
/// Firebase isn't reachable, the caller gets an [AuthFailure] and the app
/// carries on locally.
class AuthService {
  AuthService();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _google = GoogleSignIn(scopes: ['email']);

  Stream<AuthUser?> get authStateChanges =>
      _auth.authStateChanges().map(_toAuthUser);

  AuthUser? get currentUser => _toAuthUser(_auth.currentUser);

  /// Attempts Google Sign-in and exchanges the credential with Firebase.
  Future<AuthResult> signInWithGoogle() async {
    try {
      final account = await _google.signIn();
      if (account == null) {
        return const AuthFailure('Sign-in cancelled.');
      }
      final googleAuth = await account.authentication;
      final credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
        accessToken: googleAuth.accessToken,
      );
      final userCred = await _auth.signInWithCredential(credential);
      final u = userCred.user;
      if (u == null) return const AuthFailure('No user returned.');
      return AuthSuccess(_toAuthUser(u)!);
    } on FirebaseAuthException catch (e) {
      return AuthFailure(_humanize(e));
    } catch (e) {
      debugPrint('Google sign-in error: $e');
      return AuthFailure('Sign-in failed: $e');
    }
  }

  /// Anonymous sign-in — a lightweight fallback so premium-only sync logic
  /// still has a uid to key documents on, even without a Google account.
  Future<AuthResult> signInAnonymously() async {
    try {
      final userCred = await _auth.signInAnonymously();
      final u = userCred.user;
      if (u == null) return const AuthFailure('No user returned.');
      return AuthSuccess(_toAuthUser(u)!);
    } on FirebaseAuthException catch (e) {
      return AuthFailure(_humanize(e));
    } catch (e) {
      return AuthFailure('Anonymous sign-in failed: $e');
    }
  }

  Future<void> signOut() async {
    await Future.wait([
      _google.signOut().catchError((_) => null),
      _auth.signOut(),
    ]);
  }

  AuthUser? _toAuthUser(User? u) {
    if (u == null) return null;
    return AuthUser(uid: u.uid, email: u.email ?? '', displayName: u.displayName);
  }

  String _humanize(FirebaseAuthException e) {
    switch (e.code) {
      case 'network-request-failed':
        return 'No network. Cloud sync needs an internet connection.';
      case 'operation-not-allowed':
        return 'Google sign-in is not enabled for this Firebase project.';
      case 'invalid-credential':
        return 'Those credentials were rejected.';
      default:
        return e.message ?? e.code;
    }
  }
}
