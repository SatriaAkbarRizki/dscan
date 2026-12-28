import 'package:dscan/config/config.dart';
import 'package:dscan/model/app_theme.dart';
import 'package:dscan/model/scan_settings.dart';
import 'package:hive/hive.dart';

class SettingsService {
  static const _autoCaptureKey = 'auto_capture';
  static const _qualityKey = 'scan_quality';
  static const _themeModeKey = 'theme_mode';
  static const _notificationsKey = 'notifications';

  late final Box<dynamic> _box;

  Future<void> init() async {
    _box = await Hive.openBox<dynamic>(ConfigGeneral.settingsBoxName);
  }

  bool get autoCapture =>
      _box.get(_autoCaptureKey, defaultValue: true) as bool? ?? true;

  ScanQuality get quality {
    final raw = _box.get(_qualityKey) as String?;
    return ScanQuality.values.firstWhere(
      (quality) => quality.name == raw,
      orElse: () => ScanQuality.high,
    );
  }

  AppThemeMode get themeMode {
    final raw = _box.get(_themeModeKey) as String?;
    return AppThemeMode.values.firstWhere(
      (mode) => mode.name == raw,
      orElse: () => AppThemeMode.light,
    );
  }

  bool get notifications =>
      _box.get(_notificationsKey, defaultValue: false) as bool? ?? false;

  Future<void> setAutoCapture(bool value) => _box.put(_autoCaptureKey, value);

  Future<void> setQuality(ScanQuality value) =>
      _box.put(_qualityKey, value.name);

  Future<void> setThemeMode(AppThemeMode value) =>
      _box.put(_themeModeKey, value.name);

  Future<void> setNotifications(bool value) =>
      _box.put(_notificationsKey, value);
}
