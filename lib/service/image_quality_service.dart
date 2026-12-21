import 'dart:io';
import 'dart:isolate';

import 'package:dscan/config/config.dart';
import 'package:dscan/model/scan_settings.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

final imageQualityServiceProvider =
    Provider<ImageQualityService>((ref) => ImageQualityService());

const _fileChannel = MethodChannel('dscan/file');

class ImageQualityService {
  /// Returns processed copies of [paths] resized/compressed for [quality].
  /// Files that cannot be read or decoded are returned unchanged.
  Future<List<String>> applyAll(
    List<String> paths,
    ScanQuality quality,
  ) async {
    if (paths.isEmpty) return const [];

    final processed = <String>[];
    for (var i = 0; i < paths.length; i++) {
      processed.add(await _apply(paths[i], quality, i));
    }
    return processed;
  }

  Future<String> _apply(
    String sourcePath,
    ScanQuality quality,
    int index,
  ) async {
    String localPath = sourcePath;
    try {
      localPath = await _resolveLocalPath(sourcePath);
      final source = File(localPath);
      if (!source.existsSync()) return localPath;

      final bytes = await source.readAsBytes();
      final result = await Isolate.run(
        () => _processImageBytes(
          bytes,
          quality.maxDimension,
          quality.jpegQuality,
        ),
      );

      final baseDir = await getTemporaryDirectory();
      final outputDir = Directory('${baseDir.path}/dscan_processed');
      if (!outputDir.existsSync()) outputDir.createSync(recursive: true);

      final output = File(
        '${outputDir.path}/scan_'
        '${DateTime.now().microsecondsSinceEpoch}_$index.jpg',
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
) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) {
    throw const FormatException('Unsupported or invalid image data');
  }

  var image = img.bakeOrientation(decoded);
  final longestSide = image.width > image.height ? image.width : image.height;
  if (longestSide > maxDimension) {
    if (image.width >= image.height) {
      image = img.copyResize(
        image,
        width: maxDimension,
        interpolation: img.Interpolation.average,
      );
    } else {
      image = img.copyResize(
        image,
        height: maxDimension,
        interpolation: img.Interpolation.average,
      );
    }
  }

  return img.encodeJpg(image, quality: jpegQuality);
}
