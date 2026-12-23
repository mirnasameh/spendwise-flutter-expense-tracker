import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

/// Email/password account operations for SpendWise.
class FirebaseAuthService {
  FirebaseAuthService();

  FirebaseAuth? _auth;
  FirebaseAuth get _firebaseAuth => _auth ??= FirebaseAuth.instance;

  User? get currentUser => _firebaseAuth.currentUser;

  Future<UserCredential> signIn({
    required String email,
    required String password,
  }) {
    return _firebaseAuth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<UserCredential> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final credential = await _firebaseAuth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await credential.user?.updateDisplayName(name.trim());
    await credential.user?.reload();
    return credential;
  }

  Future<void> signOut() async {
    if (Firebase.apps.isNotEmpty) await _firebaseAuth.signOut();
  }

  static String messageFor(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-email':
          return 'That email address is not valid.';
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'Email or password is incorrect.';
        case 'email-already-in-use':
          return 'An account already uses that email.';
        case 'weak-password':
          return 'Choose a stronger password (at least 6 characters).';
        case 'network-request-failed':
          return 'Could not connect. Check your internet and try again.';
        case 'too-many-requests':
          return 'Too many attempts. Please wait and try again.';
      }
    }
    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'Your account may be ready, but Firestore denied access. '
              'Check that the deployed rules are current.';
        case 'unavailable':
          return 'Firebase is temporarily unavailable. Please try again.';
        default:
          return 'Firebase ${error.plugin} error (${error.code}). '
              'Please share this code so we can diagnose it.';
      }
    }
    return 'Something went wrong. Please try again.';
  }
}
