import '../models/settings_model.dart';
import 'settings_util.dart';


String tr(String key) {
  final isId = settingsNotifier.value.language == AppLanguage.indonesian;
  return (isId ? _id[key] : _en[key]) ?? _en[key] ?? key;
}

String audienceLabel(Audience a) {
  switch (a) {
    case Audience.everyone:
      return tr('aud_everyone');
    case Audience.friends:
      return tr('aud_friends');
    case Audience.nobody:
      return tr('aud_nobody');
  }
}

String filterLabel(FilterLevel f) {
  switch (f) {
    case FilterLevel.off:
      return tr('filter_off');
    case FilterLevel.standard:
      return tr('filter_standard');
    case FilterLevel.strict:
      return tr('filter_strict');
  }
}

/// Language names are always shown in their own language.
String languageLabel(AppLanguage l) {
  switch (l) {
    case AppLanguage.english:
      return 'English';
    case AppLanguage.indonesian:
      return 'Bahasa Indonesia';
  }
}

String fontScaleLabel(double scale) {
  const keys = [
    'font_small',
    'font_default',
    'font_large',
    'font_larger',
    'font_largest',
  ];
  return tr(keys[nearestFontStep(scale)]);
}

// ---- Strings ----------------------------------------------------------------

const Map<String, String> _en = {
  'settings': 'Settings',
  'sec_preferences': 'Preferences',
  'sec_privacy': 'Privacy & interactions',
  'sec_safety': 'Safety',
  'notifications': 'Notifications',
  'language': 'Language',
  'accessibility': 'Accessibility',
  'storage': 'Storage & cache',
  'tag_mention': 'Tags & mentions',
  'direct_message': 'Direct messages',
  'comments': 'Comments',
  'content_filter': 'Content filter',
  'blocked': 'Blocked accounts',
  'on': 'On',
  'off': 'Off',
  'cancel': 'Cancel',
  'add': 'Add',

  'aud_everyone': 'Everyone',
  'aud_friends': 'Friends',
  'aud_nobody': 'No one',
  'aud_everyone_sub': 'Anyone on Untalk',
  'aud_friends_sub': 'Only people you are friends with',
  'aud_nobody_sub': 'Turned off for everyone',
  'tag_desc': 'Choose who can tag or mention you in posts and comments.',
  'dm_desc': 'Choose who can send you messages.',
  'comment_desc': 'Choose who can comment on your posts.',

  'notif_push': 'Push notifications',
  'notif_push_sub': 'Turn all notifications on or off',
  'sec_notify_about': 'Notify me about',
  'notif_likes': 'Likes & reactions',
  'notif_comments': 'Comments & replies',
  'notif_requests': 'Friend requests',
  'notif_messages': 'Messages',
  'sec_alerts': 'Alerts',
  'notif_sound': 'Sound',
  'notif_vibration': 'Vibration',

  'language_desc': 'Choose the language of the app.',

  'filter_off': 'Off',
  'filter_standard': 'Standard',
  'filter_strict': 'Strict',
  'filter_level': 'Sensitive content',
  'filter_off_sub': 'Show everything',
  'filter_standard_sub': 'Hide graphic or disturbing content',
  'filter_strict_sub': 'Also hide suggestive and borderline content',
  'hidden_words': 'Hidden words',
  'hidden_words_desc':
      'Posts and comments that contain these words are hidden from you.',
  'add_word': 'Add a word',
  'no_hidden_words': 'No hidden words yet',

  'blocked_desc':
      "Blocked people can't see your profile, message you or comment on your posts.",
  'unblock': 'Unblock',
  'unblocked': 'unblocked',
  'unblock_confirm':
      '{name} will be able to see your profile and interact with you again.',
  'no_blocked': 'No blocked accounts',
  'blocked_on': 'Blocked',

  'font_size': 'Font size',
  'font_size_desc': 'Changes the text size across the whole app.',
  'font_small': 'Small',
  'font_default': 'Default',
  'font_large': 'Large',
  'font_larger': 'Larger',
  'font_largest': 'Largest',
  'font_preview': 'Preview',
  'font_preview_in': 'Are you coming to the meeting later?',
  'font_preview_out': 'Yes, see you there!',
  'font_reset': 'Reset to default',

  'storage_image_cache': 'Image cache',
  'storage_cache_desc':
      'Pictures and thumbnails kept in memory so they load faster. Clearing it frees memory; images are downloaded again when needed.',
  'storage_images': '{n} images',
  'storage_clear': 'Clear cache',
  'storage_cleared': 'Cache cleared',
};

const Map<String, String> _id = {
  'settings': 'Pengaturan',
  'sec_preferences': 'Preferensi',
  'sec_privacy': 'Privasi & interaksi',
  'sec_safety': 'Keamanan',
  'notifications': 'Notifikasi',
  'language': 'Bahasa',
  'accessibility': 'Aksesibilitas',
  'storage': 'Penyimpanan & cache',
  'tag_mention': 'Tag & sebutan',
  'direct_message': 'Pesan langsung',
  'comments': 'Komentar',
  'content_filter': 'Filter konten',
  'blocked': 'Akun diblokir',
  'on': 'Aktif',
  'off': 'Nonaktif',
  'cancel': 'Batal',
  'add': 'Tambah',

  'aud_everyone': 'Semua orang',
  'aud_friends': 'Teman',
  'aud_nobody': 'Tidak ada',
  'aud_everyone_sub': 'Siapa saja di Untalk',
  'aud_friends_sub': 'Hanya orang yang berteman denganmu',
  'aud_nobody_sub': 'Dimatikan untuk semua orang',
  'tag_desc': 'Pilih siapa yang bisa menandai atau menyebutmu di postingan dan komentar.',
  'dm_desc': 'Pilih siapa yang bisa mengirimmu pesan.',
  'comment_desc': 'Pilih siapa yang bisa mengomentari postinganmu.',

  'notif_push': 'Notifikasi push',
  'notif_push_sub': 'Aktifkan atau matikan semua notifikasi',
  'sec_notify_about': 'Beri tahu saya tentang',
  'notif_likes': 'Suka & reaksi',
  'notif_comments': 'Komentar & balasan',
  'notif_requests': 'Permintaan pertemanan',
  'notif_messages': 'Pesan',
  'sec_alerts': 'Peringatan',
  'notif_sound': 'Suara',
  'notif_vibration': 'Getar',

  'language_desc': 'Pilih bahasa aplikasi.',

  'filter_off': 'Nonaktif',
  'filter_standard': 'Standar',
  'filter_strict': 'Ketat',
  'filter_level': 'Konten sensitif',
  'filter_off_sub': 'Tampilkan semuanya',
  'filter_standard_sub': 'Sembunyikan konten grafis atau mengganggu',
  'filter_strict_sub': 'Sembunyikan juga konten sugestif dan yang berbatasan',
  'hidden_words': 'Kata tersembunyi',
  'hidden_words_desc':
      'Postingan dan komentar yang berisi kata-kata ini akan disembunyikan darimu.',
  'add_word': 'Tambah kata',
  'no_hidden_words': 'Belum ada kata tersembunyi',

  'blocked_desc':
      'Akun yang diblokir tidak bisa melihat profilmu, mengirim pesan, atau mengomentari postinganmu.',
  'unblock': 'Buka blokir',
  'unblocked': 'diblokir tidak lagi',
  'unblock_confirm':
      '{name} akan bisa melihat profilmu dan berinteraksi denganmu lagi.',
  'no_blocked': 'Tidak ada akun diblokir',
  'blocked_on': 'Diblokir',

  'font_size': 'Ukuran font',
  'font_size_desc': 'Mengubah ukuran teks di seluruh aplikasi.',
  'font_small': 'Kecil',
  'font_default': 'Standar',
  'font_large': 'Besar',
  'font_larger': 'Lebih besar',
  'font_largest': 'Terbesar',
  'font_preview': 'Pratinjau',
  'font_preview_in': 'Kamu ikut rapat nanti?',
  'font_preview_out': 'Iya, sampai ketemu di sana!',
  'font_reset': 'Kembalikan ke standar',

  'storage_image_cache': 'Cache gambar',
  'storage_cache_desc':
      'Gambar dan thumbnail disimpan di memori agar dimuat lebih cepat. Menghapusnya membebaskan memori; gambar diunduh lagi saat dibutuhkan.',
  'storage_images': '{n} gambar',
  'storage_clear': 'Hapus cache',
  'storage_cleared': 'Cache dihapus',
};