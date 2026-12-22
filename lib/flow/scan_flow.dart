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
  final paths = await ref.read(imageRiverpod.notifier).resolve(source);
  if (paths.isEmpty) return;

  if (documentId == null) {
    final root = await ref
        .read(documentRiverpod.notifier)
        .createRootDocument(source, paths);
    if (root == null || !context.mounted) return;
    Navigator.of(context).pushNamed(RouteNav.routeDetail, arguments: root.id);
    documentId = root.id;
  } else {
    await ref.read(documentRiverpod.notifier).addChildPages(documentId, paths);
  }

  if (!context.mounted) return;
  final again = await showScanAgainDialog(context) ?? false;
  if (!again || !context.mounted) return;
  await runScan(context, ref, source, documentId: documentId);
}
