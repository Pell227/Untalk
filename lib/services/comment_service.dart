import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/comment_model.dart';
import 'notification_service.dart';

class CommentService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final NotificationService _notificationService = NotificationService();

  CollectionReference<Map<String, dynamic>> _commentsRef(String postId) {
    return _firestore
        .collection('posts')
        .doc(postId)
        .collection('comments');
  }

  Future<void> addComment({
    required String postId,
    required String userName,
    required String text,
  }) async {
    final document = _commentsRef(postId).doc();

    final comment = CommentModel(
      id: document.id,
      userName: userName,
      text: text,
      createdAt: DateTime.now(),
    );

    await document.set(comment.toMap());

    unawaited(
      _notificationService.syncComment(
        postId: postId,
        commentId: document.id,
        commentText: text,
        actorName: userName,
      ),
    );    
  }

  Stream<List<CommentModel>> watchComments(String postId) {
    return _commentsRef(postId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return CommentModel.fromMap(doc.id, doc.data());
      }).toList();
    });
  }
}