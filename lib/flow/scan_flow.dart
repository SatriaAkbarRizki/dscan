import 'package:dscan/riverpod/document.dart';
import 'package:dscan/riverpod/image.dart';
import 'package:dscan/route/route.dart';
import 'package:dscan/widget/general/popup.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> runScan(
  BuildContext context,
  WidgetRef ref,
  ScanSource source, {
  int? documentId,
}) async {
  BuildContext? loadingContext;
  var loadingVisible = false;

  Future<void> showLoading() async {
    if (!context.mounted || loadingVisible) return;
    loadingVisible = true;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      useRootNavigator: true,
      builder: (dialogContext) {
        loadingContext = dialogContext;
        final cs = Theme.of(dialogContext).colorScheme;
        final textTheme = Theme.of(dialogContext).textTheme;
        return PopScope(
          canPop: false,
          child: AlertDialog(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 24,
              vertical: 20,
            ),
            content: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: cs.primary,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    'Processing scan...',
                    style: textTheme.bodyMedium?.copyWith(
                      color: cs.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    await WidgetsBinding.instance.endOfFrame;
  }

  Future<void> hideLoading() async {
    final dialogContext = loadingContext;
    loadingContext = null;
    if (loadingVisible && dialogContext != null && dialogContext.mounted) {
      Navigator.of(dialogContext, rootNavigator: true).pop();
      await WidgetsBinding.instance.endOfFrame;
    }
    loadingVisible = false;
  }

  try {
    final paths = await ref
        .read(imageRiverpod.notifier)
        .resolve(source, onScannerClosed: showLoading);
    if (paths.isEmpty) return;

    if (documentId == null) {
      final root = await ref
          .read(documentRiverpod.notifier)
          .createRootDocument(source, paths);
      if (root == null || !context.mounted) return;
      await hideLoading();
      if (!context.mounted) return;
      Navigator.of(context).pushNamed(RouteNav.routeDetail, arguments: root.id);
      documentId = root.id;
    } else {
      await ref
          .read(documentRiverpod.notifier)
          .addChildPages(documentId, paths);
      await WidgetsBinding.instance.endOfFrame;
      await hideLoading();
    }
  } finally {
    await hideLoading();
  }

  if (!context.mounted) return;
  final again = await showScanAgainDialog(context) ?? false;
  if (!again || !context.mounted) return;
  await runScan(context, ref, source, documentId: documentId);
}
