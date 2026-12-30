import 'package:dscan/model/scan_adjustment.dart';
import 'package:dscan/riverpod/document.dart';
import 'package:dscan/riverpod/image.dart';
import 'package:dscan/route/route.dart';
import 'package:dscan/screen/gallery_crop_screen.dart';
import 'package:dscan/widget/general/scanning_loading_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> runScan(
  BuildContext context,
  WidgetRef ref,
  ScanSource source, {
  int? documentId,
}) async {
  final imageNotifier = ref.read(imageRiverpod.notifier);

  if (source == ScanSource.gallery) {
    final rawPaths = await imageNotifier.pickGallery();
    if (rawPaths.isEmpty || !context.mounted) return;
    await runSelectedImagesScan(
      context,
      ref,
      rawPaths,
      documentId: documentId,
    );
    return;
  }

  final rawPaths = await imageNotifier.scanCamera();
  if (rawPaths.isEmpty || !context.mounted) return;
  await _processScanPaths(
    context,
    ref,
    rawPaths,
    source: source,
    documentId: documentId,
  );
}

/// Lets the user customize pre-selected images (for example shared from another
/// app), then saves them as a new document or appends them to [documentId].
Future<void> runSelectedImagesScan(
  BuildContext context,
  WidgetRef ref,
  List<String> rawPaths, {
  int? documentId,
}) async {
  if (rawPaths.isEmpty) return;

  final adjustments = <ScanAdjustment>[];
  for (var i = 0; i < rawPaths.length; i++) {
    if (!context.mounted) return;
    final adjustment = await Navigator.of(context).push<ScanAdjustment>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => GalleryCropScreen(
          imagePath: rawPaths[i],
          pageIndex: i,
          pageCount: rawPaths.length,
        ),
      ),
    );
    if (!context.mounted) return;
    if (adjustment == null) return;
    adjustments.add(adjustment);
  }

  await _processScanPaths(
    context,
    ref,
    rawPaths,
    source: ScanSource.gallery,
    documentId: documentId,
    adjustments: adjustments,
  );
}

Future<void> _processScanPaths(
  BuildContext context,
  WidgetRef ref,
  List<String> rawPaths, {
  required ScanSource source,
  int? documentId,
  List<ScanAdjustment?>? adjustments,
}) async {
  final loading = LoadingDialogController();
  var targetDocumentId = documentId;
  var saved = false;

  try {
    await loading.show(context);
    final paths = await ref
        .read(imageRiverpod.notifier)
        .processPaths(rawPaths, adjustments: adjustments);
    if (paths.isEmpty) return;

    if (targetDocumentId == null) {
      final root = await ref
          .read(documentRiverpod.notifier)
          .createRootDocument(source, paths);
      if (root == null) return;
      targetDocumentId = root.id;
      saved = true;
      await loading.hide();
      if (context.mounted) {
        Navigator.of(
          context,
        ).pushNamed(RouteNav.routeDetail, arguments: root.id);
      }
    } else {
      await ref
          .read(documentRiverpod.notifier)
          .addChildPages(targetDocumentId, paths);
      await WidgetsBinding.instance.endOfFrame;
      await loading.hide();
      saved = true;
    }
  } finally {
    await loading.hide();
  }

  if (!saved || !context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: const Text('Scanning successful!'),
      persist: false,
      duration: const Duration(milliseconds: 1500),
      action: SnackBarAction(
        label: 'Scan again',
        onPressed: () {
          if (!context.mounted) return;
          messenger.hideCurrentSnackBar();
          runScan(context, ref, source, documentId: targetDocumentId);
        },
      ),
    ),
  );
}
