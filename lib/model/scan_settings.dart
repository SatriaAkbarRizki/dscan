enum ScanQuality { low, medium, high }

extension ScanQualityX on ScanQuality {
  String get label {
    switch (this) {
      case ScanQuality.low:
        return 'Low';
      case ScanQuality.medium:
        return 'Medium';
      case ScanQuality.high:
        return 'High';
    }
  }

  String get description {
    switch (this) {
      case ScanQuality.low:
        return 'Smaller file size';
      case ScanQuality.medium:
        return 'Balanced quality and size';
      case ScanQuality.high:
        return 'Best clarity, larger file size';
    }
  }

  String get dpiLabel {
    switch (this) {
      case ScanQuality.low:
        return '72 DPI';
      case ScanQuality.medium:
        return '150 DPI';
      case ScanQuality.high:
        return '300 DPI';
    }
  }

  /// Maximum dimension (width or height) in pixels after processing.
  int get maxDimension {
    switch (this) {
      case ScanQuality.low:
        return 1000;
      case ScanQuality.medium:
        return 1800;
      case ScanQuality.high:
        return 2600;
    }
  }

  /// JPEG compression quality (0-100) applied to scanned output.
  int get jpegQuality {
    switch (this) {
      case ScanQuality.low:
        return 55;
      case ScanQuality.medium:
        return 75;
      case ScanQuality.high:
        return 90;
    }
  }

  /// Compression quality (0.0-1.0) passed to the document scanner plugin.
  double get pluginQuality => jpegQuality / 100;
}
