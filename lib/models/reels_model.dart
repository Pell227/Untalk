typedef _Json = Map<String, dynamic>;

class ReelModel {
  final String id;
  final String code;
  final String creatorId;
  final String creatorUsername;
  final String videoUrl;
  final String? caption;
  final bool isFollowing;

  const ReelModel({
    required this.id,
    required this.code,
    required this.creatorId,
    required this.creatorUsername,
    required this.videoUrl,
    this.caption,
    this.isFollowing = false,
  });

  ReelModel copyWith({bool? isFollowing}) {
    return ReelModel(
      id: id,
      code: code,
      creatorId: creatorId,
      creatorUsername: creatorUsername,
      videoUrl: videoUrl,
      caption: caption,
      isFollowing: isFollowing ?? this.isFollowing,
    );
  }

  static _Json asMap(dynamic v) {
    if (v is _Json) return v;
    if (v is Map) {
      return v.map((key, value) => MapEntry(key.toString(), value));
    }
    return <String, dynamic>{};
  }

  static String _pickString(List<_Json> srcs, List<String> keys) {
    for (final s in srcs) {
      for (final k in keys) {
        final v = s[k];
        if (v is String && v.trim().isNotEmpty) return v.trim();
        if (v is num) return v.toString();
      }
    }
    return '';
  }

  static String _searchUrlDeep(dynamic value) {
    if (value is String) {
      final trimmed = value.trim();
      if (trimmed.startsWith('http') &&
          (trimmed.contains('.mp4') ||
              trimmed.contains('video') ||
              trimmed.contains('cdninstagram') ||
              trimmed.contains('fbcdn'))) {
        return trimmed;
      }
      return '';
    }
    if (value is List) {
      for (final item in value) {
        final found = _searchUrlDeep(item);
        if (found.isNotEmpty) return found;
      }
    }
    if (value is Map) {
      for (final key in const [
        'url',
        'video_url',
        'play_url',
        'download_url',
        'video_versions',
        'media',
        'node',
      ]) {
        if (value.containsKey(key)) {
          final found = _searchUrlDeep(value[key]);
          if (found.isNotEmpty) return found;
        }
      }
      for (final val in value.values) {
        final found = _searchUrlDeep(val);
        if (found.isNotEmpty) return found;
      }
    }
    return '';
  }

  static String _pickVideoUrl(List<_Json> srcs) {
    for (final s in srcs) {
      final versions = s['video_versions'];
      if (versions is List && versions.isNotEmpty) {
        for (final v in versions) {
          final url = _pickString([asMap(v)], ['url', 'video_url']);
          if (url.isNotEmpty) return url;
        }
      }
    }

    final directUrl = _pickString(srcs, [
      'video_url',
      'play_url',
      'video_dash_manifest_url',
      'download_url',
      'url',
    ]);
    if (directUrl.isNotEmpty) return directUrl;

    for (final s in srcs) {
      final deepUrl = _searchUrlDeep(s);
      if (deepUrl.isNotEmpty) return deepUrl;
    }

    return '';
  }

  static String? _pickCaption(List<_Json> srcs) {
    for (final s in srcs) {
      final cap = s['caption'];
      if (cap is Map) {
        final text = cap['text']?.toString().trim();
        if (text != null && text.isNotEmpty) return text;
      } else if (cap is String && cap.trim().isNotEmpty) {
        return cap.trim();
      }
    }
    return null;
  }

  factory ReelModel.fromJson(Map<String, dynamic> json) {
    final node = asMap(json['node']);
    final media = asMap(node.isNotEmpty ? (node['media'] ?? node) : json);

    final sources = <_Json>[
      if (media.isNotEmpty) media,
      if (node.isNotEmpty) node,
      json,
    ];

    _Json user = <String, dynamic>{};
    for (final s in sources) {
      final candidate = asMap(s['user'] ?? s['owner']);
      if (candidate.isNotEmpty) {
        user = candidate;
        break;
      }
    }

    return ReelModel(
      id: _pickString(sources, ['id', 'pk', 'media_id']),
      code: _pickString(sources, ['code', 'shortcode']),
      creatorId: _pickString([user, ...sources], ['id', 'pk', 'user_id']),
      creatorUsername: _pickString(
        [user, ...sources],
        ['username', 'user_name'],
      ),
      videoUrl: _pickVideoUrl(sources),
      caption: _pickCaption(sources),
      isFollowing: false,
    );
  }
}
