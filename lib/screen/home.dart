import 'package:dscan/flow/share_flow.dart' show shareDocumentPdf;
import 'package:dscan/model/document.dart';
import 'package:dscan/riverpod/document.dart';
import 'package:dscan/riverpod/navbar.dart';
import 'package:dscan/route/route.dart';
import 'package:dscan/widget/general/item_scan.dart';
import 'package:dscan/widget/general/popup.dart';
import 'package:dscan/widget/general/scan_thumbnail.dart' show formatScanDate;
import 'package:dscan/widget/general/screen_header.dart';
import 'package:dscan/widget/home/card_action_scan.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final documents = ref.watch(documentRiverpod);
    final latest = documents.isEmpty ? null : documents.first;
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        const ScreenHeader(),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'New Scan',
                  style: textTheme.displayLarge?.copyWith(color: cs.onSurface),
                ),
                const SizedBox(height: 4),
                Text(
                  'Choose a capture method to create a new document folder.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                const CardActionScanHome(),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Latest Folder',
                        style: textTheme.headlineMedium?.copyWith(
                          color: cs.onSurface,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          ref.read(indexNavRiverpod.notifier).changeScreen(1),
                      style: TextButton.styleFrom(
                        foregroundColor: cs.primary,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: const Size(0, 40),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text('View all'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (latest == null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: cs.outlineVariant),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.folder_open_outlined,
                          size: 32,
                          color: cs.onSurfaceVariant,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'No scans yet. Start with Image or Camera Scan!',
                          textAlign: TextAlign.center,
                          style: textTheme.bodyMedium?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  _FolderCard(
                    doc: latest,
                    onTap: () => Navigator.pushNamed(
                      context,
                      RouteNav.routeDetail,
                      arguments: latest.id,
                    ),
                    onLongPress: () => showItemActions(
                      context,
                      onShare: () => shareDocumentPdf(context, ref, latest),
                      onRename: () =>
                          _showRename(context, ref, latest.id!, latest.name),
                      onDelete: () => ref
                          .read(documentRiverpod.notifier)
                          .deleteDocument(latest.id!),
                    ),
                  ),
                if (documents.length > 1) ...[
                  const SizedBox(height: 24),
                  Text(
                    'Recent Scans',
                    style: textTheme.headlineMedium?.copyWith(
                      color: cs.onSurface,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 88,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: documents.skip(1).take(5).length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final doc = documents.skip(1).elementAt(index);
                        return SizedBox(
                          width: 264,
                          child: _FolderCard(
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
                              onRename: () =>
                                  _showRename(context, ref, doc.id!, doc.name),
                              onDelete: () => ref
                                  .read(documentRiverpod.notifier)
                                  .deleteDocument(doc.id!),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _showRename(
    BuildContext context,
    WidgetRef ref,
    int id,
    String current,
  ) {
    showRenameDialog(
      context,
      initialName: current,
      onSave: (name) =>
          ref.read(documentRiverpod.notifier).renameDocument(id, name),
    );
  }
}

class _FolderCard extends StatelessWidget {
  final DocumentModel doc;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _FolderCard({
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
          padding: const EdgeInsets.all(12),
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
