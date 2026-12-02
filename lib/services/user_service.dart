import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/user_model.dart';

class UserService {
  final _users = FirebaseFirestore.instance.collection('users');

  Future<void> saveUser(UserModel user) =>
      _users.doc(user.uid).set(user.toMap(), SetOptions(merge: true));

  Stream<UserModel?> watchUser(String uid) {
    return _users.doc(uid).snapshots().map((doc) {
      final data = doc.data();
      return data == null ? null : UserModel.fromMap(doc.id, data);
    });
  }

  Future<void> createIfMissing(User user) async {
    final ref = _users.doc(user.uid);
    final snap = await ref.get();
    if (snap.exists) return;

    final email = user.email ?? '';
    final displayName = user.displayName ?? '';
    final name = displayName.isNotEmpty
        ? displayName
        : (email.isNotEmpty ? email.split('@').first : 'Pengguna UNTALK');

    await ref.set({
      'name': name,
      'bio': '',
      'email': email,
      if (user.photoURL != null && user.photoURL!.isNotEmpty)
        'photoUrl': user.photoURL,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
