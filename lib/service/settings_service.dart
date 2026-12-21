import 'package:dscan/config/config.dart';
import 'package:dscan/model/app_theme.dart';
import 'package:dscan/model/scan_settings.dart';
import 'package:hive/hive.dart';

class SettingsService {
  static const _autoCaptureKey = 'auto_capture';
  static const _qualityKey = 'scan_quality';
  static const _themeColorKey = 'theme_color';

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

  AppThemeColor get themeColor {
    final raw = _box.get(_themeColorKey) as String?;
    return AppThemeColor.values.firstWhere(
      (themeColor) => themeColor.name == raw,
      orElse: () => AppThemeColor.blue,
    );
  }

  Future<void> setAutoCapture(bool value) =>
      _box.put(_autoCaptureKey, value);

  Future<void> setQuality(ScanQuality value) =>
      _box.put(_qualityKey, value.name);

  Future<void> setThemeColor(AppThemeColor value) =>
      _box.put(_themeColorKey, value.name);
}
