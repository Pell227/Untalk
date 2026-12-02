enum Audience { everyone, friends, nobody }

enum FilterLevel { off, standard, strict }

enum AppLanguage { english, indonesian }

class BlockedAccount {
  final String id;
  final String name;
  final String? avatarUrl;
  final DateTime blockedAt;

  const BlockedAccount({
    required this.id,
    required this.name,
    this.avatarUrl,
    required this.blockedAt,
  });
}

class AppSettings {
  final bool pushEnabled;
  final bool notifyLikes;
  final bool notifyComments;
  final bool notifyFriendRequests;
  final bool notifyMessages;
  final bool notifyMentions;
  final bool soundEnabled;
  final bool vibrationEnabled;

  final AppLanguage language;

  final double fontScale;

  final FilterLevel filterLevel;
  final List<String> hiddenWords;

  final Audience whoCanTag;
  final Audience whoCanMessage;
  final Audience whoCanComment;

  const AppSettings({
    this.pushEnabled = true,
    this.notifyLikes = true,
    this.notifyComments = true,
    this.notifyFriendRequests = true,
    this.notifyMessages = true,
    this.notifyMentions = true,
    this.soundEnabled = true,
    this.vibrationEnabled = true,
    this.language = AppLanguage.english,
    this.fontScale = 1.0,
    this.filterLevel = FilterLevel.standard,
    this.hiddenWords = const [],
    this.whoCanTag = Audience.everyone,
    this.whoCanMessage = Audience.everyone,
    this.whoCanComment = Audience.everyone,
  });

  AppSettings copyWith({
    bool? pushEnabled,
    bool? notifyLikes,
    bool? notifyComments,
    bool? notifyFriendRequests,
    bool? notifyMessages,
    bool? notifyMentions,
    bool? soundEnabled,
    bool? vibrationEnabled,
    AppLanguage? language,
    double? fontScale,
    FilterLevel? filterLevel,
    List<String>? hiddenWords,
    Audience? whoCanTag,
    Audience? whoCanMessage,
    Audience? whoCanComment,
  }) {
    return AppSettings(
      pushEnabled: pushEnabled ?? this.pushEnabled,
      notifyLikes: notifyLikes ?? this.notifyLikes,
      notifyComments: notifyComments ?? this.notifyComments,
      notifyFriendRequests: notifyFriendRequests ?? this.notifyFriendRequests,
      notifyMessages: notifyMessages ?? this.notifyMessages,
      notifyMentions: notifyMentions ?? this.notifyMentions,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      language: language ?? this.language,
      fontScale: fontScale ?? this.fontScale,
      filterLevel: filterLevel ?? this.filterLevel,
      hiddenWords: hiddenWords ?? this.hiddenWords,
      whoCanTag: whoCanTag ?? this.whoCanTag,
      whoCanMessage: whoCanMessage ?? this.whoCanMessage,
      whoCanComment: whoCanComment ?? this.whoCanComment,
    );
  }
}