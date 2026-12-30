import 'package:dscan/config/config.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Extracts text from images with on-device ML Kit text recognition.
///
/// OCR results are intentionally not persisted to the document database.
class OcrService {
  OcrService._();

  static final OcrService instance = OcrService._();

  static const _fileChannel = MethodChannel('dscan/file');

  Future<String> recognizeImages(List<String> imagePaths) async {
    if (imagePaths.isEmpty) return '';

    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    final parts = <String>[];
    try {
      for (final path in imagePaths) {
        final localPath = await resolveLocalPath(path);
        final inputImage = InputImage.fromFilePath(localPath);
        final recognized = await recognizer.processImage(inputImage);
        final text = recognized.text.trim();
        if (text.isNotEmpty) parts.add(text);
      }
    } finally {
      try {
        await recognizer.close();
      } catch (e) {
        ConfigGeneral.logger.w('Could not close OCR recognizer: $e');
      }
    }

    return parts.join('\n\n');
  }

  Future<String> resolveLocalPath(String path) async {
    if (!path.startsWith('content://')) return path;
    try {
      final resolved = await _fileChannel.invokeMethod<String>(
        'copyContentUri',
        path,
      );
      return (resolved == null || resolved.isEmpty) ? path : resolved;
    } on PlatformException catch (e) {
      ConfigGeneral.logger.w('Could not resolve content URI ($e): $path');
      return path;
    } on MissingPluginException {
      return path;
    }
  }
}
