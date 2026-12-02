import 'package:flutter/material.dart';

import '../models/settings_model.dart';
import '../utils/settings_strings.dart';
import '../utils/settings_util.dart';
import '../utils/theme_controller.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  AppSettings _copySettings(
    AppSettings current, {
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
    Audience? whoCanTag,
    Audience? whoCanMessage,
    Audience? whoCanComment,
  }) {
    return AppSettings(
      pushEnabled: pushEnabled ?? current.pushEnabled,
      notifyLikes: notifyLikes ?? current.notifyLikes,
      notifyComments: notifyComments ?? current.notifyComments,
      notifyFriendRequests: notifyFriendRequests ?? current.notifyFriendRequests,
      notifyMessages: notifyMessages ?? current.notifyMessages,
      notifyMentions: notifyMentions ?? current.notifyMentions,
      soundEnabled: soundEnabled ?? current.soundEnabled,
      vibrationEnabled: vibrationEnabled ?? current.vibrationEnabled,
      language: language ?? current.language,
      fontScale: fontScale ?? current.fontScale,
      filterLevel: current.filterLevel,
      hiddenWords: current.hiddenWords,
      whoCanTag: whoCanTag ?? current.whoCanTag,
      whoCanMessage: whoCanMessage ?? current.whoCanMessage,
      whoCanComment: whoCanComment ?? current.whoCanComment,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppSettings>(
      valueListenable: settingsNotifier,
      builder: (context, settings, _) {
        return Scaffold(
          appBar: AppBar(
            title: Text(tr('settings')),
          ),
          body: ListView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: [
              _SectionHeader(title: tr('sec_preferences')),
              ListTile(
                leading: const Icon(Icons.language),
                title: Text(tr('language')),
                subtitle: Text(tr('language_desc')),
                trailing: DropdownButton<AppLanguage>(
                  value: settings.language,
                  underline: const SizedBox.shrink(),
                  items: AppLanguage.values
                      .map(
                        (lang) => DropdownMenuItem(
                          value: lang,
                          child: Text(languageLabel(lang)),
                        ),
                      )
                      .toList(),
                  onChanged: (lang) {
                    if (lang == null) return;
                    updateSettings((s) => _copySettings(s, language: lang));
                  },
                ),
              ),
              ValueListenableBuilder<ThemeMode>(
                valueListenable: themeNotifier,
                builder: (context, mode, _) => SwitchListTile(
                  secondary: const Icon(Icons.dark_mode_outlined),
                  title: const Text('Dark Mode'),
                  value: mode == ThemeMode.dark,
                  onChanged: (_) => toggleTheme(),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.text_fields),
                title: Text(tr('font_size')),
                subtitle: Text(
                  '${tr('font_size_desc')} (${fontScaleLabel(settings.fontScale)})',
                ),
                trailing: TextButton(
                  onPressed: () => updateSettings(
                    (s) => _copySettings(s, fontScale: 1.0),
                  ),
                  child: Text(tr('font_reset')),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    Slider(
                      value: settings.fontScale,
                      min: fontScaleSteps.first,
                      max: fontScaleSteps.last,
                      divisions: fontScaleSteps.length - 1,
                      label: fontScaleLabel(settings.fontScale),
                      onChanged: (value) {
                        final snapped =
                            fontScaleSteps[nearestFontStep(value)];
                        updateSettings(
                          (s) => _copySettings(s, fontScale: snapped),
                        );
                      },
                    ),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tr('font_preview'),
                              style: Theme.of(context).textTheme.labelMedium,
                            ),
                            const SizedBox(height: 6),
                            Text(tr('font_preview_in')),
                            const SizedBox(height: 4),
                            Align(
                              alignment: Alignment.centerRight,
                              child: Text(tr('font_preview_out')),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(),

              _SectionHeader(title: tr('notifications')),
              SwitchListTile(
                secondary: const Icon(Icons.notifications_active_outlined),
                title: Text(tr('notif_push')),
                subtitle: Text(tr('notif_push_sub')),
                value: settings.pushEnabled,
                onChanged: (v) =>
                    updateSettings((s) => _copySettings(s, pushEnabled: v)),
              ),
              _SectionHeader(title: tr('sec_notify_about')),
              SwitchListTile(
                title: Text(tr('notif_likes')),
                value: settings.notifyLikes,
                onChanged: settings.pushEnabled
                    ? (v) =>
                        updateSettings((s) => _copySettings(s, notifyLikes: v))
                    : null,
              ),
              SwitchListTile(
                title: Text(tr('notif_comments')),
                value: settings.notifyComments,
                onChanged: settings.pushEnabled
                    ? (v) => updateSettings(
                        (s) => _copySettings(s, notifyComments: v),
                      )
                    : null,
              ),
              SwitchListTile(
                title: Text(tr('notif_requests')),
                value: settings.notifyFriendRequests,
                onChanged: settings.pushEnabled
                    ? (v) => updateSettings(
                        (s) => _copySettings(s, notifyFriendRequests: v),
                      )
                    : null,
              ),
              SwitchListTile(
                title: Text(tr('notif_messages')),
                value: settings.notifyMessages,
                onChanged: settings.pushEnabled
                    ? (v) => updateSettings(
                        (s) => _copySettings(s, notifyMessages: v),
                      )
                    : null,
              ),
              _SectionHeader(title: tr('sec_alerts')),
              SwitchListTile(
                title: Text(tr('notif_sound')),
                value: settings.soundEnabled,
                onChanged: (v) =>
                    updateSettings((s) => _copySettings(s, soundEnabled: v)),
              ),
              SwitchListTile(
                title: Text(tr('notif_vibration')),
                value: settings.vibrationEnabled,
                onChanged: (v) =>
                    updateSettings((s) => _copySettings(s, vibrationEnabled: v)),
              ),
              const Divider(),

              _SectionHeader(title: tr('sec_privacy')),
              _AudienceTile(
                icon: Icons.alternate_email,
                title: tr('tag_mention'),
                subtitle: tr('tag_desc'),
                value: settings.whoCanTag,
                onChanged: (v) =>
                    updateSettings((s) => _copySettings(s, whoCanTag: v)),
              ),
              _AudienceTile(
                icon: Icons.mail_outline,
                title: tr('direct_message'),
                subtitle: tr('dm_desc'),
                value: settings.whoCanMessage,
                onChanged: (v) =>
                    updateSettings((s) => _copySettings(s, whoCanMessage: v)),
              ),
              _AudienceTile(
                icon: Icons.chat_bubble_outline,
                title: tr('comments'),
                subtitle: tr('comment_desc'),
                value: settings.whoCanComment,
                onChanged: (v) =>
                    updateSettings((s) => _copySettings(s, whoCanComment: v)),
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
      ),
    );
  }
}

class _AudienceTile extends StatelessWidget {
  const _AudienceTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Audience value;
  final ValueChanged<Audience> onChanged;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: DropdownButton<Audience>(
        value: value,
        underline: const SizedBox.shrink(),
        items: Audience.values
            .map(
              (a) => DropdownMenuItem(
                value: a,
                child: Text(audienceLabel(a)),
              ),
            )
            .toList(),
        onChanged: (a) {
          if (a != null) onChanged(a);
        },
      ),
    );
  }
}