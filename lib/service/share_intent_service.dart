import 'dart:async';

import 'package:dscan/config/config.dart';
import 'package:flutter/services.dart';

/// Receives images shared/opened in dscan from other apps.
class ShareIntentService {
  ShareIntentService._();

  static final ShareIntentService instance = ShareIntentService._();

  static const _channel = MethodChannel('dscan/share_intent');

  final _controller = StreamController<List<String>>.broadcast();
  bool _handlerReady = false;

  Stream<List<String>> get sharedImages => _controller.stream;

  void ensureHandler() {
    if (_handlerReady) return;
    _handlerReady = true;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onSharedImages') {
        final paths = _parsePaths(call.arguments);
        if (paths.isNotEmpty) _controller.add(paths);
      }
      return null;
    });
  }

  Future<List<String>> getInitialImages() async {
    ensureHandler();
    try {
      final result = await _channel.invokeMethod<dynamic>(
        'getInitialSharedImages',
      );
      return _parsePaths(result);
    } on MissingPluginException {
      return const [];
    } on PlatformException catch (e) {
      ConfigGeneral.logger.w('Could not read shared images: $e');
      return const [];
    }
  }

  List<String> _parsePaths(dynamic value) {
    if (value is! List) return const [];
    return value
        .whereType<String>()
        .where((path) => path.trim().isNotEmpty)
        .toList();
  }
}
