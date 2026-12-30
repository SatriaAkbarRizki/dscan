import 'package:dscan/config/config.dart';
import 'package:dscan/model/scan_adjustment.dart';
import 'package:dscan/model/scan_settings.dart';
import 'package:dscan/service/image_quality_service.dart';
import 'package:dscan/riverpod/settings.dart';
import 'package:flutter/services.dart';
import 'package:flutter_doc_scanner/flutter_doc_scanner.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:image_picker/image_picker.dart';

final imageRiverpod = StateNotifierProvider<ImageRiverpod, List<String>>(
  (ref) => ImageRiverpod(ref),
);

class ImageRiverpod extends StateNotifier<List<String>> {
  ImageRiverpod(this._ref) : super(const []);

  final Ref _ref;
  final picker = ImagePicker();

  Future<List<String>> pickImageGallery({bool multiple = true}) async {
    try {
      if (multiple) {
        final results = await picker.pickMultiImage();
        state = results.map((file) => file.path).toList();
      } else {
        final result = await picker.pickImage(source: ImageSource.gallery);
        state = result == null ? const [] : [result.path];
      }
    } catch (e) {
      ConfigGeneral.logger.e('Gallery pick failed: $e');
      state = const [];
    }
    return state;
  }

  Future<List<String>> scanCameraDocument() async {
    final settings = _ref.read(scanSettingsProvider);
    dynamic result;
    try {
      result = await FlutterDocScanner().getScannedDocumentAsImages(
        page: 20,
        imageFormat: ImageFormat.jpeg,
        quality: settings.quality.pluginQuality,
        useAutomaticSinglePictureProcessing: settings.autoCapture,
      );
    } on PlatformException catch (e) {
      ConfigGeneral.logger.e('Camera scan failed: $e');
      state = const [];
      return state;
    } on DocScanException catch (e) {
      ConfigGeneral.logger.e('Camera scan failed: $e');
      state = const [];
      return state;
    }

    state = _extractImagePaths(result);
    ConfigGeneral.logger.d('Camera scan result: $state');
    return state;
  }

  Future<List<String>> pickGallery({bool multiple = true}) async =>
      pickImageGallery(multiple: multiple);

  Future<List<String>> scanCamera() async => scanCameraDocument();

  Future<List<String>> processPaths(
    List<String> paths, {
    List<ScanAdjustment?>? adjustments,
  }) async {
    if (paths.isEmpty) return const [];
    final settings = _ref.read(scanSettingsProvider);
    final processed = await _ref
        .read(imageQualityServiceProvider)
        .applyAll(paths, settings.quality, adjustments: adjustments);
    state = processed;
    return processed;
  }

  List<String> _extractImagePaths(dynamic result) {
    final rawValues = <dynamic>[];
    if (result is ImageScanResult) {
      rawValues.addAll(result.images);
    } else if (result is Map) {
      rawValues.addAll(result['images'] as List<dynamic>? ?? const []);
      rawValues.addAll(result['Uri'] as List<dynamic>? ?? const []);
    } else if (result is List) {
      rawValues.addAll(result);
    } else if (result is String) {
      rawValues.addAll(result.split(','));
    }
    return rawValues.map(_cleanPath).where((path) => path.isNotEmpty).toList();
  }

  String _cleanPath(dynamic value) {
    var path = value.toString().trim();
    if (path.startsWith('[')) path = path.substring(1);
    if (path.endsWith(']')) path = path.substring(0, path.length - 1);
    path = path.trim();
    if (path.startsWith('file://')) {
      final uri = Uri.tryParse(path);
      if (uri != null && uri.scheme == 'file') {
        try {
          path = uri.toFilePath();
        } catch (_) {
          path = path.substring('file://'.length);
        }
      } else {
        path = path.substring('file://'.length);
      }
    }
    return path;
  }
}
