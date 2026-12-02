import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'notification_service.dart';

class FollowService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final NotificationService _notificationService = NotificationService();

  String get _currentUid {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Pengguna belum login.');
    }

    return user.uid;
  }

  CollectionReference<Map<String, dynamic>> get _users {
    return _firestore.collection('users');
  }

  Future<Set<String>> getFollowedCreators() async {
    final uid = _currentUid;
    final userRef = _users.doc(uid);

    final userSnapshot = await userRef.get();
    final followingSnapshot = await userRef.collection('following').get();

    final userData = userSnapshot.data();
    final followed = <String>{};

    final oldList = userData?['following_creators'];

    if (oldList is List) {
      followed.addAll(oldList.map((e) => e.toString()));
    }

    // Membaca data baru.
    for (final doc in followingSnapshot.docs) {
      followed.add(doc.id);
    }

    followed.remove(uid);

    return followed;
  }

  Future<Set<String>> toggleFollowCreator(String targetUid) async {
    final uid = _currentUid;

    if (targetUid.isEmpty || targetUid == uid) {
      throw Exception('Tidak dapat mengikuti akun ini.');
    }

    final currentUserRef = _users.doc(uid);
    final targetUserRef = _users.doc(targetUid);

    final followingRef = currentUserRef.collection('following').doc(targetUid);

    final followerRef = targetUserRef.collection('followers').doc(uid);

    final nowFollowing = await _firestore.runTransaction<bool>((
      transaction,
    ) async {
      final followingDoc = await transaction.get(followingRef);
      final currentUserDoc = await transaction.get(currentUserRef);
      final followerDoc = await transaction.get(followerRef);

      final currentData = currentUserDoc.data();
      final oldList = currentData?['following_creators'];

      final legacyFollowing =
          oldList is List &&
          oldList.any((item) => item.toString() == targetUid);

      final isFollowing = followingDoc.exists || legacyFollowing;

      if (isFollowing) {
        if (followingDoc.exists) {
          transaction.delete(followingRef);
        }

        if (followerDoc.exists) {
          transaction.delete(followerRef);
        }

        transaction.set(currentUserRef, {
          'following_creators': FieldValue.arrayRemove([targetUid]),
          'updated_at': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        return false;
      } else {
        transaction.set(followingRef, {
          'uid': targetUid,
          'createdAt': FieldValue.serverTimestamp(),
        });

        transaction.set(followerRef, {
          'uid': uid,
          'createdAt': FieldValue.serverTimestamp(),
        });

        transaction.set(currentUserRef, {
          'following_creators': FieldValue.arrayUnion([targetUid]),
          'updated_at': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        return true;
      }
    });

    unawaited(
      _notificationService.syncFollow(
        targetUid: targetUid,
        isFollowing: nowFollowing,
      ),
    );

    return getFollowedCreators();
  }

  Stream<int> watchFollowersCount(String uid) {
    return _users
        .doc(uid)
        .collection('followers')
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  Stream<int> watchFollowingCount(String uid) {
    return _users
        .doc(uid)
        .collection('following')
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  Stream<List<String>> watchFollowers(String uid) {
    return _users
        .doc(uid)
        .collection('followers')
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.id).toList());
  }

  Stream<List<String>> watchFollowing(String uid) {
    return _users
        .doc(uid)
        .collection('following')
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.id).toList());
  }
}
