import 'package:dscan/model/app_theme.dart';
import 'package:dscan/model/scan_settings.dart';
import 'package:dscan/service/notification_service.dart';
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

final themeModeProvider =
    StateNotifierProvider<ThemeModeNotifier, AppThemeMode>((ref) {
      return ThemeModeNotifier(ref.watch(settingsServiceProvider));
    });

final notificationsProvider =
    StateNotifierProvider<NotificationsNotifier, bool>((ref) {
      return NotificationsNotifier(ref.watch(settingsServiceProvider));
    });

class ScanSettings {
  final bool autoCapture;
  final ScanQuality quality;

  const ScanSettings({required this.autoCapture, required this.quality});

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

class ThemeModeNotifier extends StateNotifier<AppThemeMode> {
  final SettingsService _service;

  ThemeModeNotifier(SettingsService service)
    : _service = service,
      super(service.themeMode);

  Future<void> setThemeMode(AppThemeMode value) async {
    state = value;
    await _service.setThemeMode(value);
  }
}

class NotificationsNotifier extends StateNotifier<bool> {
  final SettingsService _service;

  NotificationsNotifier(SettingsService service)
    : _service = service,
      super(service.notifications);

  Future<void> setNotifications(bool value) async {
    if (!value) {
      state = false;
      await _service.setNotifications(false);
      return;
    }
    final granted = await NotificationService.instance.requestPermission();
    state = granted;
    await _service.setNotifications(granted);
  }
}
