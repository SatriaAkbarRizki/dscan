import 'dart:io';
import 'dart:math';

import 'package:dscan/config/config.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class PdfService {
  Future<File?> buildPdf(String name, List<String> imagePaths) async {
    final pages = <pw.MemoryImage>[];
    for (final path in imagePaths) {
      try {
        final file = File(path);
        if (!file.existsSync()) continue;
        pages.add(pw.MemoryImage(file.readAsBytesSync()));
      } catch (e) {
        ConfigGeneral.logger.w('Skipped page for PDF: $path ($e)');
      }
    }

    if (pages.isEmpty) return null;

    // Use one uniform page size for every page in the PDF so parent and child
    // scans line up vertically instead of each page using its own image size.
    final pageFormat = _pageFormatFor(pages.first);
    final pdf = pw.Document();
    for (final image in pages) {
      pdf.addPage(
        pw.Page(
          pageFormat: pageFormat,
          margin: pw.EdgeInsets.zero,
          build: (context) => pw.Center(
            child: pw.Image(image, fit: pw.BoxFit.contain),
          ),
        ),
      );
    }

    final baseDir = await getApplicationDocumentsDirectory();
    final scanDir = Directory(
      '${baseDir.path}/${ConfigGeneral.scanFolderName}',
    );
    if (!scanDir.existsSync()) scanDir.createSync(recursive: true);

    final safeName = name.replaceAll(RegExp(r'[^\w\-]+'), '_');
    final outFile = File(
      '${scanDir.path}/${safeName}_${DateTime.now().millisecondsSinceEpoch}.pdf',
    );
    await outFile.writeAsBytes(await pdf.save());

    ConfigGeneral.logger.d(
      'PDF created with ${pages.length} page(s): ${outFile.path}',
    );
    return outFile;
  }

  PdfPageFormat _pageFormatFor(pw.ImageProvider image) {
    final width = image.width?.toDouble() ?? 0;
    final height = image.height?.toDouble() ?? 0;
    if (width <= 0 || height <= 0) return PdfPageFormat.a4;

    const maxSide = 1200;
    final scale = min(1.0, maxSide / max(width, height));
    return PdfPageFormat(width * scale, height * scale);
  }
}
