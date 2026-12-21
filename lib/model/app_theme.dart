import 'package:flutter/material.dart';

enum AppThemeColor {
  blue,
  orange,
  green,
  black,
  purple,
}

extension AppThemeColorX on AppThemeColor {
  String get label {
    switch (this) {
      case AppThemeColor.blue:
        return 'Blue';
      case AppThemeColor.orange:
        return 'Orange';
      case AppThemeColor.green:
        return 'Green';
      case AppThemeColor.black:
        return 'Black';
      case AppThemeColor.purple:
        return 'Purple';
    }
  }

  Color get color {
    switch (this) {
      case AppThemeColor.blue:
        return const Color(0xFF0277BD);
      case AppThemeColor.orange:
        return const Color(0xFFEF6C00);
      case AppThemeColor.green:
        return const Color(0xFF2E7D32);
      case AppThemeColor.black:
        return const Color(0xFF000000);
      case AppThemeColor.purple:
        return const Color(0xFF6A1B9A);
    }
  }
}
