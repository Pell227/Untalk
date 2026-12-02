import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/bubble_model.dart';
import '../models/chat_model.dart';
import '../models/user_model.dart';
import '../utils/chat_utils.dart';

class ChatService {
  ChatService._();

  static final ChatService instance = ChatService._();

  static const int messageLimit = 200;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  StreamSubscription<User?>? _authSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _chatsSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _profileSub;

  ({String name, String? photoUrl})? _myProfile;

  CollectionReference<Map<String, dynamic>> get _chats =>
      _firestore.collection('chats');

  static String chatIdFor(String uidA, String uidB) {
    final ids = [uidA, uidB]..sort();
    return ids.join('_');
  }

  void start() {
    _authSub ??= _auth.authStateChanges().listen(_onUserChanged);
  }

  void _onUserChanged(User? user) {
    _chatsSub?.cancel();
    _profileSub?.cancel();
    _chatsSub = null;
    _profileSub = null;
    _myProfile = null;

    chatsNotifier.value = const <ChatModel>[];
    chatsErrorNotifier.value = null;

    if (user == null) return;

    _profileSub = _firestore
        .collection('users')
        .doc(user.uid)
        .snapshots()
        .listen(
          (doc) {
            final data = doc.data();
            final name = data?['name'];
            final photo = data?['photoUrl'];
            _myProfile = (
              name: name is String && name.trim().isNotEmpty
                  ? name
                  : _authName(user),
              photoUrl: photo is String && photo.isNotEmpty
                  ? photo
                  : user.photoURL,
            );
          },
          onError: (Object error) {
            debugPrint('ChatService: could not load your profile: $error');
          },
        );

    _listenToChats(user.uid);
  }

  void _listenToChats(String uid) {
    _chatsSub?.cancel();
    _chatsSub = _chats
        .where('participants', arrayContains: uid)
        .snapshots()
        .listen(
          (snapshot) {
            chatsErrorNotifier.value = null;
            chatsNotifier.value = _visibleChats(snapshot, uid);
          },
          onError: (Object error) {
            debugPrint(
              'ChatService: loading chats failed: $error\n'
              'If this is permission-denied, the Firestore rules for '
              '"chats" are probably missing.',
            );
            chatsErrorNotifier.value = error;
          },
        );
  }

  List<ChatModel> _visibleChats(
    QuerySnapshot<Map<String, dynamic>> snapshot,
    String uid,
  ) {
    final chats = <ChatModel>[];

    for (final doc in snapshot.docs) {
      final data = doc.data();

      final lastMessage = data['lastMessage'];
      if (lastMessage is! String || lastMessage.isEmpty) continue;

      final hiddenBy = data['hiddenBy'];
      if (hiddenBy is List && hiddenBy.contains(uid)) continue;

      chats.add(ChatModel.fromMap(doc.id, data, currentUid: uid));
    }

    return chats;
  }

  void retry() {
    final user = _auth.currentUser;
    if (user == null) return;

    chatsErrorNotifier.value = null;
    _listenToChats(user.uid);
  }

  Future<void> refresh() async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _chats
        .where('participants', arrayContains: user.uid)
        .get(const GetOptions(source: Source.server));
  }

  Future<List<UserModel>> loadPeople({int limit = 200}) async {
    final myUid = _auth.currentUser?.uid;

    final snapshot = await _firestore
        .collection('users')
        .orderBy('name')
        .limit(limit)
        .get();

    final people = <UserModel>[];
    for (final doc in snapshot.docs) {
      if (doc.id == myUid) continue;
      try {
        people.add(UserModel.fromMap(doc.id, doc.data()));
      } catch (_) {
      }
    }
    return people;
  }

  Future<ChatModel> openDirectChat(UserModel other) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('You are signed out.');

    final chatId = chatIdFor(user.uid, other.uid);
    final me = _me(user);
    final otherName = other.name.trim().isNotEmpty ? other.name : 'User';
    final otherPhoto = (other.photoUrl != null && other.photoUrl!.isNotEmpty)
        ? other.photoUrl
        : null;

    final participants = [user.uid, other.uid]..sort();

    await _chats
        .doc(chatId)
        .set({
          'participants': participants,
          'members': {
            user.uid: {'name': me.name, 'photoUrl': me.photoUrl},
            other.uid: {'name': otherName, 'photoUrl': otherPhoto},
          },
          // Opening a chat you deleted brings it back.
          'hiddenBy': FieldValue.arrayRemove([user.uid]),
        }, SetOptions(merge: true))
        .timeout(const Duration(seconds: 10));

    final existing = chatsNotifier.value.where((c) => c.id == chatId);
    if (existing.isNotEmpty) return existing.first;

    return ChatModel(
      id: chatId,
      name: otherName,
      avatarUrl: otherPhoto,
      lastMessage: '',
      lastMessageAt: DateTime.now(),
      otherUserId: other.uid,
    );
  }

  Stream<List<MessageModel>> watchMessages(String chatId) {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return Stream.value(const <MessageModel>[]);

    return _chats
        .doc(chatId)
        .collection('messages')
        .orderBy('sentAt', descending: true)
        .limit(messageLimit)
        .snapshots(includeMetadataChanges: true)
        .map((snapshot) {
          final messages = [
            for (final doc in snapshot.docs)
              MessageModel.fromMap(
                doc.id,
                doc.data(),
                currentUid: uid,
                isPending: doc.metadata.hasPendingWrites,
              ),
          ];
          return messages.reversed.toList();
        });
  }

  Stream<DateTime?> watchOtherReadAt(String chatId, String otherUserId) {
    return _chats.doc(chatId).snapshots().map<DateTime?>((doc) {
      final readAt = doc.data()?['readAt'];
      if (readAt is Map) {
        final value = readAt[otherUserId];
        if (value is Timestamp) return value.toDate();
      }
      return null;
    });
  }

  Future<void> sendMessage(ChatModel chat, String text) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('You are signed out.');

    final otherId = chat.otherUserId;
    if (otherId == null) throw StateError('This chat has no recipient.');

    final body = text.trim();
    if (body.isEmpty) return;

    final me = _me(user);
    final participants = [user.uid, otherId]..sort();
    final chatRef = _chats.doc(chat.id);
    final messageRef = chatRef.collection('messages').doc();

    final batch = _firestore.batch();

    batch.set(chatRef, {
      'participants': participants,
      'members': {
        user.uid: {'name': me.name, 'photoUrl': me.photoUrl},
      },
      'lastMessage': body,
      'lastMessageAt': FieldValue.serverTimestamp(),
      'lastSenderId': user.uid,
      'unread': {otherId: FieldValue.increment(1), user.uid: 0},
      'readAt': {user.uid: FieldValue.serverTimestamp()},
      'hiddenBy': FieldValue.arrayRemove([user.uid, otherId]),
    }, SetOptions(merge: true));

    batch.set(messageRef, {
      'senderId': user.uid,
      'text': body,
      'sentAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  Future<void> markRead(String chatId) async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _chats.doc(chatId).update({
      'unread.${user.uid}': 0,
      'readAt.${user.uid}': FieldValue.serverTimestamp(),
    });
  }

  Future<void> setUnread(String chatId, int count) async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _chats.doc(chatId).update({'unread.${user.uid}': count});
  }

  Future<void> setPinned(String chatId, bool pinned) =>
      _setMembership(chatId, 'pinnedBy', pinned);

  Future<void> setMuted(String chatId, bool muted) =>
      _setMembership(chatId, 'mutedBy', muted);

  Future<void> setHidden(String chatId, bool hidden) =>
      _setMembership(chatId, 'hiddenBy', hidden);

  Future<void> _setMembership(String chatId, String field, bool on) async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _chats.doc(chatId).update({
      field: on
          ? FieldValue.arrayUnion([user.uid])
          : FieldValue.arrayRemove([user.uid]),
    });
  }

  ({String name, String? photoUrl}) _me(User user) {
    return _myProfile ?? (name: _authName(user), photoUrl: user.photoURL);
  }

  static String _authName(User user) {
    final name = user.displayName;
    if (name != null && name.trim().isNotEmpty) return name;

    final email = user.email;
    if (email != null && email.contains('@')) return email.split('@').first;

    return 'User';
  }
}
