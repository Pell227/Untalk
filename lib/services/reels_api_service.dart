import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

import '../models/reels_model.dart';

class ReelsApiService {
  static const String _userReelsPath = '/get_ig_user_reels.php';

  String get _apiKey => dotenv.env['RAPIDAPI_KEY'] ?? '';
  String get _apiHost =>
      dotenv.env['RAPIDAPI_HOST'] ??
      'instagram-scraper-stable-api.p.rapidapi.com';

  List<dynamic> _extractRawList(dynamic decoded) {
    if (decoded is List) return decoded;
    if (decoded is Map) {
      final map = ReelModel.asMap(decoded);
      for (final key in const ['reels', 'data', 'items', 'edges']) {
        final candidate = map[key];
        if (candidate is List) return candidate;
        if (candidate is Map) {
          final nested = _extractRawList(candidate);
          if (nested.isNotEmpty) return nested;
        }
      }
    }
    return const [];
  }

  Future<List<ReelModel>> fetchReelsByCreator({
    required String usernameOrUrl,
    String amount = '10',
    Set<String> followedCreatorIds = const {},
  }) async {
    if (_apiKey.isEmpty) {
      throw Exception('RAPIDAPI_KEY belum diisi di file .env');
    }

    final uri = Uri.https(_apiHost, _userReelsPath);
    final request = http.MultipartRequest('POST', uri)
      ..headers.addAll({'x-rapidapi-key': _apiKey, 'x-rapidapi-host': _apiHost})
      ..fields['username_or_url'] = usernameOrUrl
      ..fields['amount'] = amount;

    final streamedResponse = await request.send();
    final responseBody = await streamedResponse.stream.bytesToString();

    debugPrint('REELS STATUS: ${streamedResponse.statusCode}');
    debugPrint('REELS BODY: $responseBody');

    if (streamedResponse.statusCode != 200) {
      throw Exception(
        'Gagal memuat Reels (${streamedResponse.statusCode}): $responseBody',
      );
    }

    final dynamic decoded = jsonDecode(responseBody);
    final rawList = _extractRawList(decoded);
    debugPrint('REELS RAW LENGTH: ${rawList.length}');

    final fallbackUsername = usernameOrUrl
        .replaceAll(RegExp(r'^https?://(www\.)?instagram\.com/'), '')
        .replaceAll('/', '')
        .trim();

    return rawList
        .whereType()
        .map((item) => ReelModel.fromJson(ReelModel.asMap(item)))
        .where((reel) => reel.videoUrl.isNotEmpty)
        .map((reel) {
          final username = reel.creatorUsername.isNotEmpty
              ? reel.creatorUsername
              : fallbackUsername;
          final creatorId = reel.creatorId.isNotEmpty
              ? reel.creatorId
              : username;

          return ReelModel(
            id: reel.id,
            code: reel.code,
            creatorId: creatorId,
            creatorUsername: username,
            videoUrl: reel.videoUrl,
            caption: reel.caption,
            isFollowing:
                followedCreatorIds.contains(creatorId) ||
                followedCreatorIds.contains(username),
          );
        })
        .toList();
  }

  Future<List<ReelModel>> fetchForYouReels({
    required List<String> publicCreators,
    Set<String> followedCreatorIds = const {},
  }) async {
    if (publicCreators.isEmpty) return [];

    final shuffledCreators = List<String>.from(publicCreators)
      ..shuffle(Random());
    final selectedCreator = shuffledCreators.first;

    final reels = await fetchReelsByCreator(
      usernameOrUrl: selectedCreator,
      amount: '10',
      followedCreatorIds: followedCreatorIds,
    );

    reels.shuffle(Random());
    return reels;
  }

  Future<List<ReelModel>> fetchFollowingReels({
    required Set<String> followedCreatorIds,
  }) async {
    if (followedCreatorIds.isEmpty) return [];

    final List<ReelModel> result = [];
    for (final creator in followedCreatorIds) {
      final items = await fetchReelsByCreator(
        usernameOrUrl: creator,
        amount: '5',
        followedCreatorIds: followedCreatorIds,
      );
      result.addAll(items);
    }
    return result;
  }
}
