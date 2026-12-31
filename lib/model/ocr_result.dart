import 'dart:ui';

/// One selectable word detected on an OCR image.
class OcrWord {
  final String text;

  /// Bounds normalized to `0..1` relative to the source image size.
  final Rect normalizedBounds;

  const OcrWord({required this.text, required this.normalizedBounds});
}

/// One detected OCR line and its selectable words.
class OcrLine {
  final String text;

  /// Bounds normalized to `0..1` relative to the source image size.
  final Rect normalizedBounds;

  final List<OcrWord> words;

  const OcrLine({
    required this.text,
    required this.normalizedBounds,
    this.words = const [],
  });
}

/// A word with its position in the reading order of the whole image.
class OcrToken {
  final int lineIndex;
  final String text;
  final Rect normalizedBounds;

  const OcrToken({
    required this.lineIndex,
    required this.text,
    required this.normalizedBounds,
  });
}

class OcrImageResult {
  final String imagePath;
  final Size imageSize;
  final List<OcrLine> lines;

  const OcrImageResult({
    required this.imagePath,
    required this.imageSize,
    required this.lines,
  });

  String get text => lines.map((line) => line.text).join('\n');

  /// All words in reading order, used for precise text selection.
  List<OcrToken> get tokens {
    final result = <OcrToken>[];
    for (var lineIndex = 0; lineIndex < lines.length; lineIndex++) {
      final line = lines[lineIndex];
      if (line.words.isNotEmpty) {
        for (final word in line.words) {
          result.add(
            OcrToken(
              lineIndex: lineIndex,
              text: word.text,
              normalizedBounds: word.normalizedBounds,
            ),
          );
        }
      } else {
        result.add(
          OcrToken(
            lineIndex: lineIndex,
            text: line.text,
            normalizedBounds: line.normalizedBounds,
          ),
        );
      }
    }
    return result;
  }
}

class OcrResult {
  final List<OcrImageResult> images;

  const OcrResult({required this.images});

  String get text => images
      .map((image) => image.text.trim())
      .where((text) => text.isNotEmpty)
      .join('\n\n');

  bool get hasText => text.trim().isNotEmpty;
}
