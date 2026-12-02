import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/user_model.dart';

class UserService {
  final _users = FirebaseFirestore.instance.collection('users');

  Future<void> saveUser(UserModel user) =>
      _users.doc(user.uid).set(user.toMap(), SetOptions(merge: true));

  Future<UserModel?> getUser(String uid) async {
    final doc = await _users.doc(uid).get();
    final data = doc.data();
    return (!doc.exists || data == null)
        ? null
        : UserModel.fromMap(doc.id, data);
  }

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
      'uid': user.uid,
      'name': name,
      'email': email,
      'bio': '',
      'photoUrl': user.photoURL,
      'coverUrl': null,
      'interests': <String>[],
      'country': null,
      'city': null,
      'onboardingCompleted': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> saveUserProfileFields({
    required String uid,
    required String name,
    required String bio,
    String? photoUrl,
  }) async {
    await _users.doc(uid).set({
      'uid': uid,
      'name': name,
      'bio': bio,
      if (photoUrl != null && photoUrl.isNotEmpty) 'photoUrl': photoUrl,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> completeOnboarding({
    required String uid,
    required String bio,
    required List<String> interests,
    String? photoUrl,
    String? coverUrl,
    String? country,
    String? city,
  }) async {
    await _users.doc(uid).set({
      'bio': bio,
      'interests': interests,
      'photoUrl': photoUrl,
      'coverUrl': coverUrl,
      'country': country,
      'city': city,
      'onboardingCompleted': true,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> updateProfile({
    required String uid,
    required String name,
    String? altName,
    String? bio,
    String? photoUrl,
    String? coverUrl,
    DateTime? dateOfBirth,
    String? country,
    String? city,
  }) async {
    final data = <String, dynamic>{
      'uid': uid,
      'name': name,
      'bio': bio ?? '',
      if (altName != null) 'altName': altName,
      if (photoUrl != null && photoUrl.isNotEmpty) 'photoUrl': photoUrl,
      if (coverUrl != null && coverUrl.isNotEmpty) 'coverUrl': coverUrl,
      if (dateOfBirth != null) 'dateOfBirth': Timestamp.fromDate(dateOfBirth),
      if (country != null) 'country': country,
      if (city != null) 'city': city,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    await _users.doc(uid).set(data, SetOptions(merge: true));
  }

  Future<bool> isOnboardingCompleted(String uid) async {
    final doc = await _users.doc(uid).get();

    if (!doc.exists) {
      return false;
    }

    final data = doc.data();

    return data?['onboardingCompleted'] == true;
  }

  Future<void> updateRegistrationDetails({
    required String uid,
    required String name,
    required String altName,
    DateTime? dateOfBirth,
  }) async {
    await _users.doc(uid).set({
      'name': name,
      'altName': altName,
      if (dateOfBirth != null) 'dateOfBirth': Timestamp.fromDate(dateOfBirth),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
