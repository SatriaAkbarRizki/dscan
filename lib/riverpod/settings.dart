import 'package:dscan/model/app_theme.dart';
import 'package:dscan/model/scan_settings.dart';
import 'package:dscan/service/settings_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

final settingsServiceProvider = Provider<SettingsService>((ref) {
  throw UnimplementedError('SettingsService must be overridden in main()');
});

final scanSettingsProvider =
    StateNotifierProvider<ScanSettingsNotifier, ScanSettings>((ref) {
  return ScanSettingsNotifier(ref.watch(settingsServiceProvider));
});

final themeColorProvider =
    StateNotifierProvider<ThemeColorNotifier, AppThemeColor>((ref) {
  return ThemeColorNotifier(ref.watch(settingsServiceProvider));
});

class ScanSettings {
  final bool autoCapture;
  final ScanQuality quality;

  const ScanSettings({
    required this.autoCapture,
    required this.quality,
  });

  ScanSettings copyWith({bool? autoCapture, ScanQuality? quality}) {
    return ScanSettings(
      autoCapture: autoCapture ?? this.autoCapture,
      quality: quality ?? this.quality,
    );
  }
}

class ScanSettingsNotifier extends StateNotifier<ScanSettings> {
  final SettingsService _service;

  ScanSettingsNotifier(SettingsService service)
      : _service = service,
        super(
          ScanSettings(
            autoCapture: service.autoCapture,
            quality: service.quality,
          ),
        );

  Future<void> setAutoCapture(bool value) async {
    state = state.copyWith(autoCapture: value);
    await _service.setAutoCapture(value);
  }

  Future<void> setQuality(ScanQuality value) async {
    state = state.copyWith(quality: value);
    await _service.setQuality(value);
  }
}

class ThemeColorNotifier extends StateNotifier<AppThemeColor> {
  final SettingsService _service;

  ThemeColorNotifier(SettingsService service)
      : _service = service,
        super(service.themeColor);

  Future<void> setThemeColor(AppThemeColor value) async {
    state = value;
    await _service.setThemeColor(value);
  }
}
