import 'package:flutter/foundation.dart';

import '../models/settings_model.dart';

final ValueNotifier<AppSettings> settingsNotifier =
    ValueNotifier<AppSettings>(const AppSettings());

void updateSettings(AppSettings Function(AppSettings current) change) {
  settingsNotifier.value = change(settingsNotifier.value);
}

const List<double> fontScaleSteps = [0.85, 1.0, 1.15, 1.3, 1.5];

int nearestFontStep(double scale) {
  var best = 0;
  for (var i = 1; i < fontScaleSteps.length; i++) {
    if ((fontScaleSteps[i] - scale).abs() <
        (fontScaleSteps[best] - scale).abs()) {
      best = i;
    }
  }
  return best;
}

String formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}