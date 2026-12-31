import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:dscan/config/config.dart';
import 'package:dscan/model/scan_adjustment.dart';
import 'package:dscan/model/scan_settings.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

final imageQualityServiceProvider = Provider<ImageQualityService>(
  (ref) => ImageQualityService(),
);

const _fileChannel = MethodChannel('dscan/file');

class ImageQualityService {
  /// Returns processed copies of [paths] resized/compressed for [quality].
  /// Optional [ScanAdjustment]s are rotated and rectified before resizing.
  /// Files that cannot be read or decoded are returned unchanged.
  Future<List<String>> applyAll(
    List<String> paths,
    ScanQuality quality, {
    List<ScanAdjustment?>? adjustments,
  }) async {
    if (paths.isEmpty) return const [];

    final results = List<String?>.filled(paths.length, null);
    var nextIndex = 0;
    final workerCount = math.min(
      paths.length,
      math.max(1, math.min(2, Platform.numberOfProcessors)),
    );

    Future<void> worker() async {
      while (true) {
        final index = nextIndex;
        if (index >= paths.length) return;
        nextIndex++;
        final adjustment = adjustments != null && index < adjustments.length
            ? adjustments[index]
            : null;
        results[index] = await _apply(paths[index], quality, index, adjustment);
      }
    }

    await Future.wait(List.generate(workerCount, (_) => worker()));
    return results.cast<String>();
  }

  Future<String> _apply(
    String sourcePath,
    ScanQuality quality,
    int index,
    ScanAdjustment? adjustment,
  ) async {
    String localPath = sourcePath;
    try {
      localPath = await _resolveLocalPath(sourcePath);
      final source = File(localPath);
      if (!source.existsSync()) return localPath;

      final baseDir = await getTemporaryDirectory();
      final outputDir = Directory('${baseDir.path}/dscan_processed');
      if (!outputDir.existsSync()) outputDir.createSync(recursive: true);
      final output = File(
        '${outputDir.path}/scan_'
        '${DateTime.now().microsecondsSinceEpoch}_$index.jpg',
      );

      final corners = adjustment?.corners;
      final quarterTurns = adjustment?.quarterTurns ?? 0;

      if (Platform.isAndroid) {
        try {
          final nativeResult = await _fileChannel.invokeMethod<String>(
            'processImage',
            {
              'sourcePath': localPath,
              'outputPath': output.path,
              'maxDimension': quality.maxDimension,
              'jpegQuality': quality.jpegQuality,
              'corners': corners,
              'quarterTurns': quarterTurns,
            },
          );
          if (nativeResult != null &&
              nativeResult.isNotEmpty &&
              File(nativeResult).existsSync()) {
            return nativeResult;
          }
        } on PlatformException catch (e) {
          ConfigGeneral.logger.w(
            'Native image processing failed ($e). Falling back to Dart.',
          );
        } on MissingPluginException {
          // Use the Dart fallback when the native handler is unavailable.
        }
      }

      final bytes = await source.readAsBytes();
      final result = await Isolate.run(
        () => _processImageBytes(
          bytes,
          quality.maxDimension,
          quality.jpegQuality,
          corners,
          quarterTurns,
        ),
      );

      await output.writeAsBytes(result, flush: true);
      return output.path;
    } catch (e) {
      ConfigGeneral.logger.w(
        'Quality processing failed for $sourcePath ($e). Using original.',
      );
      return localPath;
    }
  }

  /// Converts Android `content://` URIs into a readable local file path.
  Future<String> _resolveLocalPath(String path) async {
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

Uint8List _processImageBytes(
  Uint8List bytes,
  int maxDimension,
  int jpegQuality,
  List<double>? crop,
  int quarterTurns,
) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) {
    throw const FormatException('Unsupported or invalid image data');
  }

  var image = img.bakeOrientation(decoded);
  final turns = quarterTurns % 4;
  if (turns != 0) {
    image = img.copyRotate(image, angle: 90 * turns);
  }
  if (crop != null && crop.length == 8) {
    image = _rectifyImage(image, crop, maxDimension);
  }
  final longestSide = image.width > image.height ? image.width : image.height;
  if (longestSide > maxDimension) {
    if (image.width >= image.height) {
      image = img.copyResize(
        image,
        width: maxDimension,
        interpolation: img.Interpolation.linear,
      );
    } else {
      image = img.copyResize(
        image,
        height: maxDimension,
        interpolation: img.Interpolation.linear,
      );
    }
  }

  return img.encodeJpg(image, quality: jpegQuality);
}

img.Image _rectifyImage(
  img.Image source,
  List<double> quad,
  int maxDimension,
) {
  double coordinate(int index) => quad[index].clamp(0.0, 1.0).toDouble();

  final maxX = (source.width - 1).toDouble();
  final maxY = (source.height - 1).toDouble();
  final topLeft = img.Point(coordinate(0) * maxX, coordinate(1) * maxY);
  final topRight = img.Point(coordinate(2) * maxX, coordinate(3) * maxY);
  final bottomRight = img.Point(coordinate(4) * maxX, coordinate(5) * maxY);
  final bottomLeft = img.Point(coordinate(6) * maxX, coordinate(7) * maxY);

  double distance(img.Point a, img.Point b) {
    final dx = a.x - b.x;
    final dy = a.y - b.y;
    return math.sqrt(dx * dx + dy * dy);
  }

  var outputWidth = math.max(
    1,
    ((distance(topLeft, topRight) + distance(bottomLeft, bottomRight)) / 2)
        .round(),
  );
  var outputHeight = math.max(
    1,
    ((distance(topLeft, bottomLeft) + distance(topRight, bottomRight)) / 2)
        .round(),
  );

  final longestSide = math.max(outputWidth, outputHeight);
  if (longestSide > maxDimension) {
    final scale = maxDimension / longestSide;
    outputWidth = math.max(1, (outputWidth * scale).round());
    outputHeight = math.max(1, (outputHeight * scale).round());
  }

  return img.copyRectify(
    source,
    topLeft: topLeft,
    topRight: topRight,
    bottomLeft: bottomLeft,
    bottomRight: bottomRight,
    interpolation: img.Interpolation.linear,
    toImage: img.Image(width: outputWidth, height: outputHeight),
  );
}
