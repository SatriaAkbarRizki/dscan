import 'package:dscan/model/scan_adjustment.dart';
import 'package:dscan/riverpod/document.dart';
import 'package:dscan/riverpod/image.dart';
import 'package:dscan/route/route.dart';
import 'package:dscan/screen/gallery_crop_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> runScan(
  BuildContext context,
  WidgetRef ref,
  ScanSource source, {
  int? documentId,
}) async {
  final imageNotifier = ref.read(imageRiverpod.notifier);
  BuildContext? loadingContext;
  RawDialogRoute<void>? loadingRoute;
  Future<void>? loadingCompleted;
  var loadingVisible = false;

  Future<void> showLoading() async {
    if (!context.mounted || loadingVisible) return;
    loadingVisible = true;
    final route = RawDialogRoute<void>(
      barrierDismissible: false,
      barrierLabel: 'Processing scan',
      barrierColor: Colors.black.withValues(alpha: 0.45),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        loadingContext = dialogContext;
        return const _ScanningLoadingDialog();
      },
      transitionBuilder: (dialogContext, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.94, end: 1).animate(curved),
            child: child,
          ),
        );
      },
    );
    loadingRoute = route;
    loadingCompleted = Navigator.of(context, rootNavigator: true).push(route);
    await WidgetsBinding.instance.endOfFrame;
  }

  Future<void> hideLoading() async {
    if (!loadingVisible) return;
    loadingVisible = false;
    final route = loadingRoute;
    final dialogContext = loadingContext;
    final completed = loadingCompleted;
    loadingRoute = null;
    loadingContext = null;
    loadingCompleted = null;
    if (dialogContext != null && dialogContext.mounted) {
      Navigator.of(dialogContext, rootNavigator: true).pop();
    }
    if (completed != null) {
      await completed;
    }
    if (route != null) {
      await route.completed;
    }
  }

  try {
    final List<String> rawPaths;
    List<ScanAdjustment?>? adjustments;

    if (source == ScanSource.gallery) {
      rawPaths = await imageNotifier.pickGallery();
      if (rawPaths.isEmpty) return;

      final selectedAdjustments = <ScanAdjustment>[];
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
        selectedAdjustments.add(adjustment);
      }
      adjustments = selectedAdjustments;
      await showLoading();
    } else {
      rawPaths = await imageNotifier.scanCamera();
      if (rawPaths.isEmpty) return;
      await showLoading();
    }

    final paths = await imageNotifier.processPaths(
      rawPaths,
      adjustments: adjustments,
    );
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
          runScan(context, ref, source, documentId: documentId);
        },
      ),
    ),
  );
}

class _ScanningLoadingDialog extends StatefulWidget {
  const _ScanningLoadingDialog();

  @override
  State<_ScanningLoadingDialog> createState() => _ScanningLoadingDialogState();
}

class _ScanningLoadingDialogState extends State<_ScanningLoadingDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return PopScope(
      canPop: false,
      child: Center(
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: 270,
            padding: const EdgeInsets.fromLTRB(24, 26, 24, 24),
            decoration: BoxDecoration(
              color: cs.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: cs.outlineVariant),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 24,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedBuilder(
                  animation: _pulse,
                  builder: (context, child) {
                    final pulse = _pulse.value;
                    return Container(
                      width: 74,
                      height: 74,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: cs.primary.withValues(
                          alpha: 0.08 + 0.08 * pulse,
                        ),
                      ),
                      child: Center(
                        child: SizedBox(
                          width: 52,
                          height: 52,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              SizedBox(
                                width: 52,
                                height: 52,
                                child: CircularProgressIndicator(
                                  strokeWidth: 3,
                                  color: cs.primary,
                                  backgroundColor: cs.primary.withValues(
                                    alpha: 0.14,
                                  ),
                                ),
                              ),
                              Transform.scale(
                                scale: 0.9 + 0.1 * pulse,
                                child: Icon(
                                  Icons.document_scanner_outlined,
                                  size: 26,
                                  color: cs.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 18),
                Text(
                  'Processing scan...',
                  style: textTheme.titleMedium?.copyWith(color: cs.onSurface),
                ),
                const SizedBox(height: 6),
                Text(
                  'Converting and saving pages in the background',
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall?.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
