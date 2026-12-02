import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FollowService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get _userDocId {
    final user = _auth.currentUser;
    return user != null ? user.uid : 'guest_user';
  }

  get _followingDoc {
    return _firestore.collection('users').doc(_userDocId);
  }

  Future<Set<String>> getFollowedCreators() async {
    final snapshot = await _followingDoc.get();
    final data = snapshot.data() as Map<String, dynamic>?;
    final list = (data?['following_creators'] as List<dynamic>?) ?? [];
    return list.map((e) => e.toString()).toSet();
  }

  Future<Set<String>> toggleFollowCreator(String creatorKey) async {
    final current = await getFollowedCreators();
    if (current.contains(creatorKey)) {
      current.remove(creatorKey);
    } else {
      current.add(creatorKey);
    }

    await _followingDoc.set({
      'following_creators': current.toList(),
      'updated_at': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    return current;
  }
}
