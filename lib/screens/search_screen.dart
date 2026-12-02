import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'user_profile_screen.dart';
import '../services/follow_service.dart';
import '../models/user_model.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final FollowService _followService = FollowService();

  Set<String> _followedUsers = {};
  bool _isLoadingFollow = true;

  final TextEditingController _searchController = TextEditingController();

  static const Color primaryColor = Color(0xFFAB1FCA);
  static const Color secondaryColor = Color(0xFFF87572);

  final String? _currentUid = FirebaseAuth.instance.currentUser?.uid;

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _usersStream =
      FirebaseFirestore.instance.collection('users').snapshots();

  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_searchUsers);
    _loadFollowedUsers();
  }

  void _openUserProfile(String uid) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => UserProfileScreen(uid: uid)),
    );
  }

  void _searchUsers() {
    setState(() {
      _searchQuery = _searchController.text.trim().toLowerCase();
    });
  }

  @override
  void dispose() {
    _searchController.removeListener(_searchUsers);
    _searchController.dispose();
    super.dispose();
  }

  List<UserModel> _filterUsers(List<UserModel> users) {
    return users.where((user) {
      if (user.uid == _currentUid) return false;

      if (_searchQuery.isEmpty) return true;

      final name = user.name.toLowerCase();
      final username = (user.altName ?? '').toLowerCase();

      return name.contains(_searchQuery) || username.contains(_searchQuery);
    }).toList();
  }

  Future<void> _toggleFollow(String uid) async {
    try {
      final updated = await _followService.toggleFollowCreator(uid);

      if (!mounted) return;

      setState(() {
        _followedUsers = updated;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal memperbarui Follow: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final backgroundColor = theme.scaffoldBackgroundColor;
    final cardColor = theme.cardColor;
    final textColor = theme.colorScheme.onSurface;

    final secondaryText = isDark
        ? Colors.grey.shade400
        : const Color(0xFF7A7D85);

    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.10)
        : const Color(0xFFE9EBF0);

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(textColor: textColor, secondaryText: secondaryText),

            _buildSearchBar(
              cardColor: cardColor,
              textColor: textColor,
              secondaryText: secondaryText,
              borderColor: borderColor,
            ),

            const SizedBox(height: 28),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _usersStream,
                builder: (context, snapshot) {
                  if (snapshot.hasData) {
                    final users = snapshot.data!.docs
                        .map((doc) => UserModel.fromMap(doc.id, doc.data()))
                        .toList();

                    final filteredUsers = _filterUsers(users);

                    return Row(
                      children: [
                        Expanded(
                          child: Text(
                            _searchQuery.isNotEmpty
                                ? 'Search Results'
                                : 'Suggested Accounts',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: textColor,
                            ),
                          ),
                        ),

                        if (_searchQuery.isEmpty)
                          Text(
                            '${filteredUsers.length} accounts',
                            style: TextStyle(
                              fontSize: 12,
                              color: secondaryText,
                            ),
                          ),
                      ],
                    );
                  }

                  return Text(
                    'Suggested Accounts',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 12),

            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _usersStream,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return _buildMessageState(
                      icon: Icons.error_outline_rounded,
                      title: 'Something went wrong',
                      message: 'Unable to load accounts. Please try again.',
                      textColor: textColor,
                      secondaryText: secondaryText,
                      isDark: isDark,
                    );
                  }

                  if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(color: primaryColor),
                    );
                  }

                  final users = snapshot.data!.docs
                      .map((doc) => UserModel.fromMap(doc.id, doc.data()))
                      .toList();

                  final filteredUsers = _filterUsers(users);

                  if (filteredUsers.isEmpty) {
                    return _buildEmptyState(
                      textColor: textColor,
                      secondaryText: secondaryText,
                      isDark: isDark,
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                    itemCount: filteredUsers.length,
                    itemBuilder: (context, index) {
                      final user = filteredUsers[index];

                      return TweenAnimationBuilder<double>(
                        key: ValueKey(user.uid),
                        tween: Tween(begin: 0.0, end: 1.0),
                        duration: Duration(milliseconds: 250 + (index * 40)),
                        builder: (context, value, child) {
                          return Opacity(
                            opacity: value,
                            child: Transform.translate(
                              offset: Offset(0, 12 * (1 - value)),
                              child: child,
                            ),
                          );
                        },
                        child: _buildUserTile(
                          user,
                          cardColor: cardColor,
                          textColor: textColor,
                          secondaryText: secondaryText,
                          borderColor: borderColor,
                          isDark: isDark,
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader({
    required Color textColor,
    required Color secondaryText,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Discover',
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.bold,
              letterSpacing: -0.8,
              color: textColor,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            'Find people and connect with them.',
            style: TextStyle(fontSize: 14, color: secondaryText),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar({
    required Color cardColor,
    required Color textColor,
    required Color secondaryText,
    required Color borderColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.035),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: TextField(
          controller: _searchController,
          textInputAction: TextInputAction.search,
          style: TextStyle(color: textColor),
          decoration: InputDecoration(
            hintText: 'Search name or username...',
            hintStyle: TextStyle(fontSize: 14, color: secondaryText),

            prefixIcon: const Icon(
              Icons.search_rounded,
              size: 23,
              color: primaryColor,
            ),

            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    onPressed: _searchController.clear,
                    icon: Icon(Icons.close_rounded, color: secondaryText),
                  )
                : null,

            border: InputBorder.none,

            contentPadding: const EdgeInsets.symmetric(
              vertical: 18,
              horizontal: 8,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUserTile(
    UserModel user, {
    required Color cardColor,
    required Color textColor,
    required Color secondaryText,
    required Color borderColor,
    required bool isDark,
  }) {
    final photoUrl = user.photoUrl;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),

      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: () => _openUserProfile(user.uid),
              borderRadius: BorderRadius.circular(12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFFF0D9F3),
                        width: 1.5,
                      ),
                    ),
                    child: CircleAvatar(
                      radius: 25,
                      backgroundColor: isDark
                          ? const Color(0xFF49334F)
                          : const Color(0xFFF9E8FA),
                      backgroundImage: photoUrl != null && photoUrl.isNotEmpty
                          ? NetworkImage(photoUrl)
                          : null,
                      child: photoUrl == null || photoUrl.isEmpty
                          ? Text(
                              user.name.isNotEmpty
                                  ? user.name[0].toUpperCase()
                                  : '?',
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.bold,
                                color: primaryColor,
                              ),
                            )
                          : null,
                    ),
                  ),

                  const SizedBox(width: 13),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: textColor,
                          ),
                        ),

                        if (user.altName != null &&
                            user.altName!.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            user.altName!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: secondaryText,
                            ),
                          ),
                        ],

                        if (user.bio.isNotEmpty) ...[
                          const SizedBox(height: 5),
                          Text(
                            user.bio,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: secondaryText,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(width: 8),

          _isLoadingFollow
              ? const SizedBox(
                  width: 85,
                  height: 36,
                  child: Center(
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: primaryColor,
                      ),
                    ),
                  ),
                )
              : SizedBox(
                  width: 100,
                  height: 36,
                  child: ElevatedButton(
                    onPressed: () => _toggleFollow(user.uid),

                    style: ElevatedButton.styleFrom(
                      backgroundColor: _followedUsers.contains(user.uid)
                          ? cardColor
                          : primaryColor,

                      foregroundColor: _followedUsers.contains(user.uid)
                          ? primaryColor
                          : Colors.white,

                      elevation: 0,

                      padding: const EdgeInsets.symmetric(horizontal: 8),

                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                        side: const BorderSide(color: primaryColor, width: 1),
                      ),
                    ),

                    child: Text(
                      _followedUsers.contains(user.uid)
                          ? 'Following'
                          : 'Follow',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
        ],
      ),
    );
  }

  Widget _buildEmptyState({
    required Color textColor,
    required Color secondaryText,
    required bool isDark,
  }) {
    return _buildMessageState(
      icon: Icons.person_search_rounded,
      title: 'No accounts found',
      message:
          'We couldn\'t find anyone matching your search. '
          'Try another name or username.',
      textColor: textColor,
      secondaryText: secondaryText,
      isDark: isDark,
    );
  }

  Widget _buildMessageState({
    required IconData icon,
    required String title,
    required String message,
    required Color textColor,
    required Color secondaryText,
    required bool isDark,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF49334F)
                    : const Color(0xFFF9E8FA),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 48, color: primaryColor),
            ),

            const SizedBox(height: 22),

            Text(
              title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, height: 1.5, color: secondaryText),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _loadFollowedUsers() async {
    try {
      final followed = await _followService.getFollowedCreators();

      if (!mounted) return;

      setState(() {
        _followedUsers = followed;
        _isLoadingFollow = false;
      });
    } catch (e) {
      debugPrint('Gagal memuat following: $e');

      if (!mounted) return;

      setState(() {
        _isLoadingFollow = false;
      });
    }
  }
}
