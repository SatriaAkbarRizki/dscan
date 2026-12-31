import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:dscan/config/config.dart';
import 'package:dscan/model/ocr_result.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Extracts text and text bounds from images with on-device ML Kit OCR.
///
/// OCR results are intentionally not persisted to the document database.
class OcrService {
  OcrService._();

  static final OcrService instance = OcrService._();

  static const _fileChannel = MethodChannel('dscan/file');

  Future<OcrResult> recognizeImages(List<String> imagePaths) async {
    if (imagePaths.isEmpty) return const OcrResult(images: []);

    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    final results = <OcrImageResult>[];
    try {
      for (final path in imagePaths) {
        final localPath = await resolveLocalPath(path);
        final imageSize = await _readImageSize(localPath);
        final inputImage = InputImage.fromFilePath(localPath);
        final recognized = await recognizer.processImage(inputImage);

        final lines = <OcrLine>[];
        for (final block in recognized.blocks) {
          for (final line in block.lines) {
            final text = line.text.trim();
            if (text.isEmpty) continue;
            final bounds = _normalizeBounds(line.boundingBox, imageSize);
            if (bounds == null) continue;
            final words = <OcrWord>[];
            for (final element in line.elements) {
              final elementText = element.text.trim();
              if (elementText.isEmpty) continue;
              final elementBounds = _normalizeBounds(
                element.boundingBox,
                imageSize,
              );
              if (elementBounds == null) continue;
              words.add(
                OcrWord(text: elementText, normalizedBounds: elementBounds),
              );
            }
            if (words.isEmpty) {
              words.addAll(_splitWordsEvenly(text, bounds));
            }
            lines.add(
              OcrLine(
                text: text,
                normalizedBounds: bounds,
                words: words,
              ),
            );
          }
        }
        results.add(
          OcrImageResult(
            imagePath: localPath,
            imageSize: imageSize,
            lines: lines,
          ),
        );
      }
    } finally {
      try {
        await recognizer.close();
      } catch (e) {
        ConfigGeneral.logger.w('Could not close OCR recognizer: $e');
      }
    }

    return OcrResult(images: results);
  }

  Future<ui.Size> _readImageSize(String path) async {
    final bytes = await File(path).readAsBytes();
    final codec = await ui.instantiateImageCodec(bytes);
    try {
      final frame = await codec.getNextFrame();
      final size = ui.Size(
        frame.image.width.toDouble(),
        frame.image.height.toDouble(),
      );
      frame.image.dispose();
      return size;
    } finally {
      codec.dispose();
    }
  }

  List<OcrWord> _splitWordsEvenly(String text, ui.Rect lineBounds) {
    final pieces = text
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();
    if (pieces.isEmpty) return const [];
    final totalChars = pieces.fold<int>(
      0,
      (sum, word) => sum + word.length,
    );
    if (totalChars == 0) return const [];

    var cursor = lineBounds.left;
    final words = <OcrWord>[];
    for (var i = 0; i < pieces.length; i++) {
      final word = pieces[i];
      final width = lineBounds.width * (word.length / totalChars);
      final left = cursor;
      final right = i == pieces.length - 1
          ? lineBounds.right
          : math.min(lineBounds.right, left + width);
      cursor = right;
      if (right <= left) continue;
      words.add(
        OcrWord(
          text: word,
          normalizedBounds: ui.Rect.fromLTRB(
            left,
            lineBounds.top,
            right,
            lineBounds.bottom,
          ),
        ),
      );
    }
    return words;
  }

  ui.Rect? _normalizeBounds(ui.Rect box, ui.Size imageSize) {
    if (imageSize.width <= 0 || imageSize.height <= 0) return null;
    final left = (box.left / imageSize.width).clamp(0.0, 1.0).toDouble();
    final top = (box.top / imageSize.height).clamp(0.0, 1.0).toDouble();
    final right = (box.right / imageSize.width).clamp(0.0, 1.0).toDouble();
    final bottom = (box.bottom / imageSize.height).clamp(0.0, 1.0).toDouble();
    if (right <= left || bottom <= top) return null;
    return ui.Rect.fromLTRB(left, top, right, bottom);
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
