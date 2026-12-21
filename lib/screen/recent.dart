import 'package:dscan/flow/share_flow.dart' show shareDocumentPdf;
import 'package:dscan/riverpod/document.dart';
import 'package:dscan/route/route.dart';
import 'package:dscan/widget/general/item_scan.dart';
import 'package:dscan/widget/general/popup.dart';
import 'package:dscan/widget/general/scan_thumbnail.dart' show formatScanDate;
import 'package:dscan/widget/recent/search_box.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class RecentScreen extends ConsumerStatefulWidget {
  const RecentScreen({super.key});

  @override
  ConsumerState<RecentScreen> createState() => _RecentScreenState();
}

class _RecentScreenState extends ConsumerState<RecentScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final documents = ref.watch(documentRiverpod);
    final query = _query.trim().toLowerCase();
    final filtered = query.isEmpty
        ? documents
        : documents
            .where((doc) => doc.name.toLowerCase().contains(query))
            .toList();

    return Padding(
      padding: EdgeInsets.all(12),
      child: Scaffold(
        appBar: AppBar(
          forceMaterialTransparency: true,
          title: Text('Dscan', style: Theme.of(context).textTheme.titleMedium),
          titleSpacing: 0,
        ),
        body: Column(
          spacing: 10,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SearchBoxRecent(onChanged: (value) => setState(() => _query = value)),
            if (filtered.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    query.isEmpty
                        ? 'No scans yet. Start with Image or Camera Scan!'
                        : 'No documents match "${_query.trim()}".',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              )
            else
              Flexible(
                child: GridView.builder(
                  itemCount: filtered.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 0.75,
                  ),
                  itemBuilder: (context, index) {
                    final doc = filtered[index];
                    return GestureDetector(
                      onTap: () => Navigator.pushNamed(
                        context,
                        RouteNav.routeDetail,
                        arguments: doc.id,
                      ),
                      onLongPress: () => showItemActions(
                        context,
                        onShare: () => shareDocumentPdf(context, ref, doc),
                        onRename: () => showRenameDialog(
                          context,
                          initialName: doc.name,
                          onSave: (name) => ref
                              .read(documentRiverpod.notifier)
                              .renameDocument(doc.id!, name),
                        ),
                        onDelete: () => ref
                            .read(documentRiverpod.notifier)
                            .deleteDocument(doc.id!),
                      ),
                      child: ItemScanGeneral(
                        title: doc.name,
                        subtitle: formatScanDate(doc.createdAt),
                        pageCount: doc.pages.length,
                        imagePath: doc.path,
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
