import 'package:dscan/flow/scan_flow.dart' show runScan;
import 'package:dscan/flow/share_flow.dart' show sharePagesAsPdf;
import 'package:dscan/model/document.dart';
import 'package:dscan/riverpod/document.dart';
import 'package:dscan/riverpod/general.dart';
import 'package:dscan/widget/detail/floatingactioncard.dart';
import 'package:dscan/widget/general/item_scan_horinzontal.dart';
import 'package:dscan/widget/general/popup.dart';
import 'package:dscan/widget/general/scan_thumbnail.dart' show formatScanDate;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class DetailScan extends ConsumerStatefulWidget {
  const DetailScan({super.key});

  @override
  ConsumerState<DetailScan> createState() => _DetailScanState();
}

class _DetailScanState extends ConsumerState<DetailScan> {
  final Set<int> _selectedPages = {};

  void _togglePage(int pageNumber) {
    setState(() {
      if (_selectedPages.contains(pageNumber)) {
        _selectedPages.remove(pageNumber);
      } else {
        _selectedPages.add(pageNumber);
      }
    });
  }

  Future<void> _shareSelected(DocumentModel doc) async {
    final selected = doc.pages
        .where((page) => _selectedPages.contains(page.pageNumber))
        .toList()
      ..sort((a, b) => a.pageNumber.compareTo(b.pageNumber));

    await sharePagesAsPdf(
      context,
      ref,
      doc.name,
      selected.map((page) => page.path).toList(),
      suffix: '_pages',
    );
    if (mounted) setState(() => _selectedPages.clear());
  }

  void _deleteSelected(DocumentModel doc) {
    if (_selectedPages.isEmpty) return;
    final selected = Set<int>.of(_selectedPages);
    final deleteAll = selected.length >= doc.pages.length;
    showDeleteDialog(
      context,
      message: 'Delete ${selected.length} selected '
          'page${selected.length > 1 ? 's' : ''}?',
      onDelete: () async {
        await ref
            .read(documentRiverpod.notifier)
            .deletePages(doc.id!, selected);
        if (!mounted) return;
        setState(() => _selectedPages.clear());
        if (deleteAll) Navigator.of(context).pop();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isExpanded = ref.watch(actionButtonDetailRiverpod);
    ref.watch(documentRiverpod);
    final documentId = ModalRoute.of(context)?.settings.arguments;
    final doc = ref.watch(documentRiverpod.notifier).byId(
          documentId is int ? documentId : null,
        );

    return Scaffold(
      appBar: AppBar(
        forceMaterialTransparency: true,
        leadingWidth: 40,
        title: Text(
          doc?.name ?? 'Detail Scan',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        titleSpacing: 0,
        actions: [
          if (doc != null && _selectedPages.isNotEmpty) ...[
            IconButton(
              tooltip: 'Delete selected pages',
              onPressed: () => _deleteSelected(doc),
              icon: const Icon(Icons.delete_outline, color: Colors.red),
            ),
            IconButton(
              tooltip: 'Share selected as PDF',
              onPressed: () => _shareSelected(doc),
              icon: Badge(
                label: Text('${_selectedPages.length}'),
                child: const Icon(Icons.picture_as_pdf_outlined),
              ),
            ),
          ],
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(5),
        child: doc == null || doc.pages.isEmpty
            ? Center(
                child: Text(
                  doc == null
                      ? 'Document not found.'
                      : 'No pages scanned yet.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              )
            : ListView.builder(
                itemCount: doc.pages.length,
                shrinkWrap: true,
                itemBuilder: (context, index) {
                  final page = doc.pages[index];
                  return GestureDetector(
                    onTap: () => _togglePage(page.pageNumber),
                    onLongPress: () => _togglePage(page.pageNumber),
                    child: ItemScanGeneralHorizontal(
                      title: 'Page ${page.pageNumber}',
                      subtitle: formatScanDate(page.createdAt),
                      badge: 'Page ${page.pageNumber}',
                      imagePath: page.path,
                      selected:
                          _selectedPages.contains(page.pageNumber),
                    ),
                  );
                },
              ),
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (isExpanded && doc != null) ...[
            FloatingActionCard(
              icon: 'assets/icons/icon-image.svg',
              title: 'Image Scan',
              subtitle: 'Add page from Gallery',
              onTap: () {
                ref.read(actionButtonDetailRiverpod.notifier).state = false;
                runScan(
                  context,
                  ref,
                  ScanSource.gallery,
                  documentId: doc.id,
                );
              },
            ),
            const SizedBox(height: 12),
            FloatingActionCard(
              icon: 'assets/icons/icon-camera.svg',
              title: 'Camera Scan',
              subtitle: 'Scan again with device camera',
              onTap: () {
                ref.read(actionButtonDetailRiverpod.notifier).state = false;
                runScan(
                  context,
                  ref,
                  ScanSource.camera,
                  documentId: doc.id,
                );
              },
            ),
            const SizedBox(height: 16),
          ],

          FloatingActionButton(
            onPressed: () {
              ref.read(actionButtonDetailRiverpod.notifier).state = !ref.read(
                actionButtonDetailRiverpod,
              );
            },
            child: Icon(isExpanded ? Icons.close : Icons.add_a_photo_outlined),
          ),
        ],
      ),
    );
  }
}
