import 'package:dscan/config/config.dart';
import 'package:dscan/riverpod/document.dart';
import 'package:flutter/services.dart';
import 'package:flutter_doc_scanner/flutter_doc_scanner.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:image_picker/image_picker.dart';

final imageRiverpod =
    StateNotifierProvider<ImageRiverpod, List<String>>((ref) => ImageRiverpod());

class ImageRiverpod extends StateNotifier<List<String>> {
  ImageRiverpod() : super(const []);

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
    dynamic result;
    try {
      result = await FlutterDocScanner().getScannedDocumentAsImages(page: 20);
    } on PlatformException catch (e) {
      ConfigGeneral.logger.e('Camera scan failed: $e');
      state = const [];
      return state;
    }

    state = _extractImagePaths(result);
    ConfigGeneral.logger.d('Camera scan result: $state');
    return state;
  }

  Future<List<String>> resolve(ScanSource source) =>
      source == ScanSource.gallery ? pickImageGallery() : scanCameraDocument();

  List<String> _extractImagePaths(dynamic result) {
    final rawValues = <dynamic>[];
    if (result is Map) {
      rawValues.addAll(result['images'] as List<dynamic>? ?? const []);
      rawValues.addAll(result['Uri'] as List<dynamic>? ?? const []);
    } else if (result is List) {
      rawValues.addAll(result);
    } else if (result != null) {
      rawValues.addAll(
        result.toString().replaceAll('[', '').replaceAll(']', '').split(','),
      );
    }
    return rawValues.map(_cleanPath).where((path) => path.isNotEmpty).toList();
  }

  String _cleanPath(dynamic value) {
    var path = value.toString().trim();
    if (path.startsWith('[')) path = path.substring(1);
    if (path.endsWith(']')) path = path.substring(0, path.length - 1);
    path = path.trim();
    if (path.startsWith('file://')) path = path.substring('file://'.length);
    return path;
  }
}
