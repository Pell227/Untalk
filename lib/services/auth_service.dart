import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'user_service.dart';

typedef _Account = Map<String, String>;

class AuthService {
  final _auth = FirebaseAuth.instance;

  static final List<_Account> _recentAccounts = [];

  Stream<User?> get authState => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;
  List<_Account> get recentAccounts => List.unmodifiable(_recentAccounts);

  void saveCurrentAccountToHistory() {
    final user = _auth.currentUser;
    if (user == null) return;

    final email = user.email ?? '';
    if (email.isEmpty) return;

    _recentAccounts.removeWhere((acc) => acc['email'] == email);
    _recentAccounts.insert(0, {
      'email': email,
      'name': (user.displayName != null && user.displayName!.isNotEmpty)
          ? user.displayName!
          : email.split('@').first,
    });
  }

  Future<void> _onSignedIn() async {
    saveCurrentAccountToHistory();

    final user = _auth.currentUser;
    if (user == null) return;

    try {
      await UserService().createIfMissing(user);
    } catch (e) {
      debugPrint('CREATE USER DOC ERROR: $e');
    }
  }

  Future<UserCredential> register(
    String email,
    String password, {
    String? name,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    if (name != null && name.trim().isNotEmpty) {
      await cred.user?.updateDisplayName(name.trim());
    }
    await _onSignedIn();
    return cred;
  }

  Future<UserCredential> login(String email, String password) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    await _onSignedIn();
    return cred;
  }

  Future<UserCredential> signInWithGoogle() async {
    final provider = GoogleAuthProvider()
      ..setCustomParameters({'prompt': 'select_account'});
    final cred = await _auth.signInWithProvider(provider);
    await _onSignedIn();
    return cred;
  }

  Future<UserCredential> signInWithFacebook() async {
    final cred = await _auth.signInWithProvider(FacebookAuthProvider());
    await _onSignedIn();
    return cred;
  }

  Future<UserCredential> signInWithX() async {
    final cred = await _auth.signInWithProvider(TwitterAuthProvider());
    await _onSignedIn();
    return cred;
  }

  Future<void> resetPassword(String email) =>
      _auth.sendPasswordResetEmail(email: email);

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _auth.currentUser;
    if (user == null || user.email == null) {
      throw FirebaseAuthException(
        code: 'no-current-user',
        message: 'Akun ini tidak menggunakan login email/password.',
      );
    }

    final credential = EmailAuthProvider.credential(
      email: user.email!,
      password: currentPassword,
    );
    await user.reauthenticateWithCredential(credential);
    await user.updatePassword(newPassword);
  }

  Future<void> logout() => _auth.signOut();
}
