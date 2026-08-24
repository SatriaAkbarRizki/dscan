import 'package:dscan/flow/share_flow.dart' show shareDocumentPdf;
import 'package:dscan/riverpod/document.dart';
import 'package:dscan/riverpod/navbar.dart';
import 'package:dscan/route/route.dart';
import 'package:dscan/widget/general/item_scan.dart';
import 'package:dscan/widget/general/popup.dart';
import 'package:dscan/widget/general/scan_thumbnail.dart' show formatScanDate;
import 'package:dscan/widget/home/card_action_scan.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final documents = ref.watch(documentRiverpod);
    final recentScans = documents.take(6).toList();

    return Padding(
      padding: EdgeInsets.all(12),
      child: Scaffold(
        appBar: AppBar(
          forceMaterialTransparency: true,
          title: Text('Dscan', style: Theme.of(context).textTheme.titleMedium),
          titleSpacing: 0,
        ),
        body: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.start,
            spacing: 10,
            children: [
              Text(
                "Ready to scan?",
                style: Theme.of(context).textTheme.titleSmall,
              ),
              Text(
                "Digitize your physical documents instantly with high precision.",
                style: Theme.of(context).textTheme.bodySmall,
              ),
              CardActionScanHome(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Recent Scans',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  TextButton(
                    onPressed: () => ref
                        .read(indexNavRiverpod.notifier)
                        .changeScreen(1),
                    child: Text(
                      'View All',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                ],
              ),
              if (recentScans.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text(
                      'No scans yet. Start with Image or Camera Scan!',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                )
              else
                SizedBox(
                  height: 250,

                  child: ListView.builder(
                    physics: NeverScrollableScrollPhysics(),
                    itemCount: recentScans.length,
                    scrollDirection: Axis.horizontal,

                    itemBuilder: (context, index) {
                      final doc = recentScans[index];
                      return GestureDetector(
                        onTap: () => Navigator.pushNamed(
                          context,
                          RouteNav.routeDetail,
                          arguments: doc.id,
                        ),
                        onLongPress: () => showItemActions(
                          context,
                          onShare: () => shareDocumentPdf(context, ref, doc),
                          onRename: () =>
                              _showRename(context, ref, doc.id!, doc.name),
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
      ),
    );
  }

  void _showRename(BuildContext context, WidgetRef ref, int id, String current) {
    showRenameDialog(
      context,
      initialName: current,
      onSave: (name) =>
          ref.read(documentRiverpod.notifier).renameDocument(id, name),
    );
  }
}
