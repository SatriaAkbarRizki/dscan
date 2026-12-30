import 'package:dscan/riverpod/image.dart';
import 'package:dscan/screen/ocr_text_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Picks a gallery image and extracts text from it without saving to documents.
Future<void> runOcrFromGallery(BuildContext context, WidgetRef ref) async {
  final paths = await ref
      .read(imageRiverpod.notifier)
      .pickGallery(multiple: false);
  if (paths.isEmpty || !context.mounted) return;

  await Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => OcrTextScreen(imagePaths: paths)),
  );
}
