import 'package:dscan/flow/share_flow.dart' show shareDocumentPdf;
import 'package:dscan/model/document.dart';
import 'package:dscan/riverpod/document.dart';
import 'package:dscan/route/route.dart';
import 'package:dscan/widget/general/item_scan.dart';
import 'package:dscan/widget/general/popup.dart';
import 'package:dscan/widget/general/scan_thumbnail.dart' show formatScanDate;
import 'package:dscan/widget/general/screen_header.dart';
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
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        const ScreenHeader(),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Recent Folders',
                  style: textTheme.displayLarge?.copyWith(color: cs.onSurface),
                ),
                const SizedBox(height: 4),
                Text(
                  'Top-level document folders created from your scans.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),
                SearchBoxRecent(
                  onChanged: (value) => setState(() => _query = value),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: filtered.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 24),
                            child: Text(
                              query.isEmpty
                                  ? 'No scans yet. Start with Image or Camera Scan!'
                                  : 'No documents match "${_query.trim()}".',
                              textAlign: TextAlign.center,
                              style: textTheme.bodyMedium?.copyWith(
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.only(bottom: 24),
                          itemCount: filtered.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final doc = filtered[index];
                            return _RecentFolderTile(
                              doc: doc,
                              onTap: () => Navigator.pushNamed(
                                context,
                                RouteNav.routeDetail,
                                arguments: doc.id,
                              ),
                              onLongPress: () => showItemActions(
                                context,
                                onShare: () =>
                                    shareDocumentPdf(context, ref, doc),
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
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _RecentFolderTile extends StatelessWidget {
  final DocumentModel doc;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _RecentFolderTile({
    required this.doc,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Material(
      color: cs.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: cs.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: ItemScanGeneral(
            title: doc.name,
            subtitle: formatScanDate(doc.createdAt),
            pageCount: doc.pages.length,
            imagePath: doc.path,
            heroDocumentId: doc.id,
            heroPagePaths: doc.pages.map((page) => page.path).toList(),
          ),
        ),
      ),
    );
  }
}
