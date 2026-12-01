import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final _auth = FirebaseAuth.instance;

  static final List _recentAccounts = [];

  Stream<User?> get authState => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;
  List get recentAccounts => List.unmodifiable(_recentAccounts);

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

  Future<UserCredential> register(String email, String password) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    saveCurrentAccountToHistory();
    return cred;
  }

  Future<UserCredential> login(String email, String password) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    saveCurrentAccountToHistory();
    return cred;
  }

  Future<UserCredential> signInWithGoogle() async {
    final provider = GoogleAuthProvider()
      ..setCustomParameters({'prompt': 'select_account'});
    final cred = await _auth.signInWithProvider(provider);
    saveCurrentAccountToHistory();
    return cred;
  }

  Future<UserCredential> signInWithFacebook() async {
    final cred = await _auth.signInWithProvider(FacebookAuthProvider());
    saveCurrentAccountToHistory();
    return cred;
  }

  Future<UserCredential> signInWithX() async {
    final cred = await _auth.signInWithProvider(TwitterAuthProvider());
    saveCurrentAccountToHistory();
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