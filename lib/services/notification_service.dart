import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/notification_model.dart';
import '../models/settings_model.dart';
import '../utils/settings_util.dart';

final ValueNotifier<List<NotificationModel>> notificationsNotifier =
    ValueNotifier<List<NotificationModel>>([]);

bool shouldEmitNotification(NotificationType type) {
  final AppSettings s = settingsNotifier.value;
  if (!s.pushEnabled) return false;

  switch (type) {
    case NotificationType.like:
      return s.notifyLikes;
    case NotificationType.comment:
    case NotificationType.reply:
      return s.notifyComments;
    case NotificationType.follow:
    case NotificationType.friendRequest:
    case NotificationType.friendAccepted:
      return s.notifyFriendRequests;
    case NotificationType.mention:
      return s.notifyMentions;
    case NotificationType.share:
    case NotificationType.tag:
    case NotificationType.system:
      return true;
  }
}

void triggerAlertFeedback() {
  final s = settingsNotifier.value;
  if (!s.pushEnabled) return;

  if (s.vibrationEnabled) {
    HapticFeedback.mediumImpact();
  }
  if (s.soundEnabled) {
    SystemSound.play(SystemSoundType.click); 
  }
}

void emitNotification(NotificationModel item) {
  if (!shouldEmitNotification(item.type)) return;

  notificationsNotifier.value = [item, ...notificationsNotifier.value];
  triggerAlertFeedback();
}

class NotificationService {
  static const int pageSize = 100;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  static Future<void> _queue = Future<void>.value();

  Future<void> _enqueue(String label, Future<void> Function() task) {
    final run = _queue.then((_) => task()).catchError((Object error) {
      debugPrint(
        'NotificationService: "$label" failed: $error\n'
        'If this is permission-denied, the Firestore rules for '
        'users/{uid}/notifications are probably missing.',
      );
    });
    _queue = run;
    return run;
  }

  CollectionReference<Map<String, dynamic>> _notificationsRef(String uid) {
    return _firestore.collection('users').doc(uid).collection('notifications');
  }

  Query<Map<String, dynamic>> _latestQuery(String uid) {
    return _notificationsRef(uid)
        .orderBy('createdAt', descending: true)
        .limit(pageSize);
  }

  Stream<List<NotificationModel>> watchNotifications() {
    final user = _auth.currentUser;
    if (user == null) return Stream.value(const <NotificationModel>[]);

    return _latestQuery(user.uid).snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => NotificationModel.fromMap(doc.id, doc.data()))
          .toList();
    });
  }

  Future<void> refresh() async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _latestQuery(user.uid).get(const GetOptions(source: Source.server));
  }

  Future<void> setRead(String id, bool isRead) async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _notificationsRef(user.uid).doc(id).update({'isRead': isRead});
  }

  Future<void> markAllRead(Iterable<String> ids) async {
    final user = _auth.currentUser;
    if (user == null) return;

    final batch = _firestore.batch();
    for (final id in ids) {
      batch.update(_notificationsRef(user.uid).doc(id), {'isRead': true});
    }
    await batch.commit();
  }

  Future<void> setRequestStatus(String id, FriendRequestStatus status) async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _notificationsRef(user.uid).doc(id).update({
      'requestStatus': status.name,
      'isRead': true,
    });
  }

  Future<void> delete(String id) async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _notificationsRef(user.uid).doc(id).delete();
  }

  Future<void> restore(NotificationModel notification) async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _notificationsRef(
      user.uid,
    ).doc(notification.id).set(notification.toMap());
  }

  Future<void> deleteForPost(String postId) {
    return _enqueue('delete notifications for post', () async {
      final user = _auth.currentUser;
      if (user == null) return;

      final snapshot = await _notificationsRef(
        user.uid,
      ).where('postId', isEqualTo: postId).get();

      const chunkSize = 400;
      final docs = snapshot.docs;
      for (var i = 0; i < docs.length; i += chunkSize) {
        final batch = _firestore.batch();
        for (final doc in docs.skip(i).take(chunkSize)) {
          batch.delete(doc.reference);
        }
        await batch.commit();
      }
    });
  }

  Future<void> syncLike({
    required String postId,
    required String postOwnerId,
    required bool isLiked,
    required String actorName,
  }) {
    return _enqueue('like', () async {
      final user = _auth.currentUser;
      if (user == null || postOwnerId.isEmpty || postOwnerId == user.uid) {
        return;
      }

      final id = 'like_${postId}_${user.uid}';

      if (isLiked) {
        await _send(
          recipientId: postOwnerId,
          id: id,
          type: NotificationType.like,
          actorName: actorName,
          postId: postId,
        );
      } else {
        await _notificationsRef(postOwnerId).doc(id).delete();
      }
    });
  }

  Future<void> syncComment({
    required String postId,
    required String commentId,
    required String commentText,
    required String actorName,
  }) {
    return _enqueue('comment', () async {
      final postDoc = await _firestore.collection('posts').doc(postId).get();
      final data = postDoc.data();
      final ownerId = (data?['userId'] ?? data?['authorId'] ?? '').toString();

      await _send(
        recipientId: ownerId,
        id: 'comment_$commentId',
        type: NotificationType.comment,
        actorName: actorName,
        postId: postId,
        commentId: commentId,
        preview: _shorten(commentText),
      );
    });
  }

  Future<void> syncFollow({
    required String targetUid,
    required bool isFollowing,
  }) {
    return _enqueue('follow', () async {
      final user = _auth.currentUser;
      if (user == null || targetUid.isEmpty || targetUid == user.uid) return;

      final id = 'follow_${user.uid}';

      if (isFollowing) {
        await _send(
          recipientId: targetUid,
          id: id,
          type: NotificationType.follow,
          actorName: await _actorName(user),
        );
      } else {
        await _notificationsRef(targetUid).doc(id).delete();
      }
    });
  }

  Future<String> _actorName(User user) async {
    try {
      final doc = await _firestore.collection('users').doc(user.uid).get();
      final data = doc.data();
      for (final key in const ['name', 'altName']) {
        final value = data?[key];
        if (value is String && value.trim().isNotEmpty) return value;
      }
    } catch (error) {
      debugPrint('NotificationService: could not read the profile name: $error');
    }

    final displayName = user.displayName;
    if (displayName != null && displayName.trim().isNotEmpty) {
      return displayName;
    }

    final email = user.email;
    if (email != null && email.contains('@')) return email.split('@').first;

    return 'Someone';
  }

  Future<void> _send({
    required String recipientId,
    required String id,
    required NotificationType type,
    required String actorName,
    String? postId,
    String? commentId,
    String? preview,
  }) async {
    final user = _auth.currentUser;
    if (user == null || recipientId.isEmpty || recipientId == user.uid) return;

    final notification = NotificationModel(
      id: id,
      type: type,
      actorId: user.uid,
      actorName: actorName,
      actorAvatarUrl: await _actorAvatarUrl(user),
      postId: postId,
      commentId: commentId,
      preview: preview,
      createdAt: DateTime.now(),
    );

    await _notificationsRef(recipientId).doc(id).set({
      ...notification.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<String?> _actorAvatarUrl(User user) async {
    try {
      final doc = await _firestore.collection('users').doc(user.uid).get();
      final url = doc.data()?['photoUrl'];
      if (url is String && url.trim().isNotEmpty) return url;
    } catch (_) {
      
    }
    return user.photoURL;
  }

  String _shorten(String text, {int maxLength = 120}) {
    final oneLine = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (oneLine.length <= maxLength) return oneLine;
    return '${oneLine.substring(0, maxLength).trimRight()}…';
  }
}