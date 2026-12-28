import 'package:dscan/config/config.dart';
import 'package:dscan/model/document.dart';
import 'package:dscan/riverpod/settings.dart';
import 'package:dscan/service/notification_service.dart';
import 'package:dscan/service/pdf_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

final pdfServiceProvider = Provider<PdfService>((ref) => PdfService());

Future<void> sharePagesAsPdf(
  BuildContext context,
  WidgetRef ref,
  String documentName,
  List<String> pagePaths, {
  String suffix = '',
}) async {
  if (pagePaths.isEmpty) return;

  final messenger = ScaffoldMessenger.of(context);
  messenger.showSnackBar(
    const SnackBar(
      content: Text('Creating PDF...'),
      duration: Duration(minutes: 1),
    ),
  );

  final pdfFile = await ref
      .read(pdfServiceProvider)
      .buildPdf('$documentName$suffix', pagePaths);

  messenger.hideCurrentSnackBar();

  if (pdfFile == null) {
    messenger.showSnackBar(
      const SnackBar(content: Text('Could not create PDF from these pages.')),
    );
    return;
  }

  final fileName = pdfFile.path.split('/').last;
  final shouldNotify = ref.read(notificationsProvider);
  try {
    await SharePlus.instance.share(
      ShareParams(files: [XFile(pdfFile.path)], title: fileName),
    );
  } catch (e) {
    ConfigGeneral.logger.w('Sharing PDF failed: $e');
  }

  // Send a system notification once the share sheet is dismissed.
  if (shouldNotify) {
    try {
      await NotificationService.instance.showPdfExportFinished(fileName);
    } catch (e) {
      ConfigGeneral.logger.w('Showing export notification failed: $e');
    }
  }
}

Future<void> shareDocumentPdf(
  BuildContext context,
  WidgetRef ref,
  DocumentModel doc,
) {
  return sharePagesAsPdf(
    context,
    ref,
    doc.name,
    doc.pages.map((page) => page.path).toList(),
  );
}
