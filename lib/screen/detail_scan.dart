import 'dart:async';

import 'package:dscan/flow/scan_flow.dart' show runScan;
import 'package:dscan/flow/share_flow.dart' show sharePagesAsPdf;
import 'package:dscan/model/document.dart';
import 'package:dscan/model/scan_settings.dart';
import 'package:dscan/riverpod/document.dart';
import 'package:dscan/riverpod/general.dart';
import 'package:dscan/riverpod/settings.dart';
import 'package:dscan/widget/general/item_scan_horinzontal.dart';
import 'package:dscan/widget/general/popup.dart';
import 'package:dscan/widget/general/scan_thumbnail.dart'
    show documentPageHeroTag;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class DetailScan extends ConsumerStatefulWidget {
  const DetailScan({super.key});

  @override
  ConsumerState<DetailScan> createState() => _DetailScanState();
}

class _DetailScanState extends ConsumerState<DetailScan> {
  final Set<int> _selectedPages = {};
  final ValueNotifier<bool> _dockVisible = ValueNotifier(false);
  ModalRoute<dynamic>? _route;
  Animation<double>? _routeAnimation;
  Timer? _dockRevealTimer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (!identical(route, _route)) {
      _routeAnimation?.removeStatusListener(_handleRouteStatus);
      _dockRevealTimer?.cancel();
      _route = route;
      _routeAnimation = route?.animation;
      if (_routeAnimation == null) {
        _dockVisible.value = true;
      } else {
        _routeAnimation!.addStatusListener(_handleRouteStatus);
        if (_routeAnimation!.status == AnimationStatus.completed) {
          _scheduleDockReveal();
        }
      }
    }
  }

  void _scheduleDockReveal() {
    _dockRevealTimer?.cancel();
    _dockVisible.value = false;
    _dockRevealTimer = Timer(const Duration(milliseconds: 70), () {
      if (mounted &&
          !_dockVisible.value &&
          _routeAnimation?.status == AnimationStatus.completed) {
        _dockVisible.value = true;
      }
    });
  }

  void _handleRouteStatus(AnimationStatus status) {
    if (!mounted) return;
    if (status == AnimationStatus.reverse ||
        status == AnimationStatus.dismissed) {
      _dockRevealTimer?.cancel();
      _dockVisible.value = false;
      return;
    }
    if (status == AnimationStatus.completed && !_dockVisible.value) {
      _scheduleDockReveal();
    }
  }

  @override
  void dispose() {
    _dockRevealTimer?.cancel();
    _dockVisible.dispose();
    _routeAnimation?.removeStatusListener(_handleRouteStatus);
    super.dispose();
  }

  void _togglePage(int pageNumber) {
    setState(() {
      if (_selectedPages.contains(pageNumber)) {
        _selectedPages.remove(pageNumber);
      } else {
        _selectedPages.add(pageNumber);
      }
    });
  }

  Future<void> _exportAll(DocumentModel doc) async {
    final pages = [...doc.pages]
      ..sort((a, b) => a.pageNumber.compareTo(b.pageNumber));
    await sharePagesAsPdf(
      context,
      ref,
      doc.name,
      pages.map((page) => page.path).toList(),
    );
  }

  Future<void> _shareSelected(DocumentModel doc) async {
    final selected =
        doc.pages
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
      message:
          'Delete ${selected.length} selected '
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
    ref.watch(documentRiverpod);
    final quality = ref.watch(scanSettingsProvider).quality;
    final documentId = ModalRoute.of(context)?.settings.arguments;
    final doc = ref
        .watch(documentRiverpod.notifier)
        .byId(documentId is int ? documentId : null);
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: cs.surface,
      body: Column(
        children: [
          _DetailHeader(
            doc: doc,
            selectedCount: _selectedPages.length,
            onDelete: doc == null ? null : () => _deleteSelected(doc),
            onShare: doc == null ? null : () => _shareSelected(doc),
            onExport: doc == null ? null : () => _exportAll(doc),
          ),
          Expanded(
            child: doc == null || doc.pages.isEmpty
                ? Center(
                    child: Text(
                      doc == null
                          ? 'Document not found.'
                          : 'No pages scanned yet.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  )
                : LayoutBuilder(
                    builder: (context, viewportConstraints) {
                      return SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: cs.surfaceContainerLow,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: cs.outlineVariant),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.folder_open,
                                    size: 20,
                                    color: cs.primary,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      'Scanning again adds pages inside this document folder without creating a new folder.',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(
                                            color: cs.onSurfaceVariant,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final itemWidth =
                                    (constraints.maxWidth - 12) / 2;
                                final itemHeight = itemWidth / 0.64;
                                final availableHeight =
                                    viewportConstraints.maxHeight - 200;
                                final visibleRows =
                                    (availableHeight / (itemHeight + 12))
                                        .ceil()
                                        .clamp(1, 10);
                                final heroLimit = visibleRows * 2;

                                return Wrap(
                                  spacing: 12,
                                  runSpacing: 12,
                                  children: [
                                    for (
                                      var index = 0;
                                      index < doc.pages.length;
                                      index++
                                    )
                                      SizedBox(
                                        width: itemWidth,
                                        height: itemHeight,
                                        child: GestureDetector(
                                          onTap: () => _togglePage(
                                            doc.pages[index].pageNumber,
                                          ),
                                          onLongPress: () => _togglePage(
                                            doc.pages[index].pageNumber,
                                          ),
                                          child: ItemScanGeneralHorizontal(
                                            title:
                                                'Page ${doc.pages[index].pageNumber}',
                                            subtitle: quality.dpiLabel,
                                            badge:
                                                'Page ${doc.pages[index].pageNumber}',
                                            imagePath: doc.pages[index].path,
                                            selected: _selectedPages.contains(
                                              doc.pages[index].pageNumber,
                                            ),
                                            heroTag:
                                                index < heroLimit &&
                                                    doc.id != null
                                                ? documentPageHeroTag(
                                                    doc.id!,
                                                    doc.pages[index].pageNumber,
                                                  )
                                                : null,
                                          ),
                                        ),
                                      ),
                                  ],
                                );
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          if (doc != null)
            _AnimatedScanDock(
              visibleNotifier: _dockVisible,
              documentId: doc.id,
            ),
        ],
      ),
    );
  }
}

class _DetailHeader extends StatelessWidget {
  final DocumentModel? doc;
  final int selectedCount;
  final VoidCallback? onDelete;
  final VoidCallback? onShare;
  final VoidCallback? onExport;

  const _DetailHeader({
    required this.doc,
    required this.selectedCount,
    required this.onDelete,
    required this.onShare,
    required this.onExport,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final pageCount = doc?.pages.length ?? 0;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: cs.surface,
        border: Border(bottom: BorderSide(color: cs.outlineVariant)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Row(
            children: [
              Material(
                color: cs.surfaceContainerLowest,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: BorderSide(color: cs.outlineVariant),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => Navigator.of(context).maybePop(),
                  child: SizedBox(
                    width: 40,
                    height: 40,
                    child: Icon(
                      Icons.arrow_back,
                      size: 20,
                      color: cs.onSurface,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      doc?.name ?? 'Detail Scan',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.headlineMedium?.copyWith(
                        color: cs.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$pageCount page${pageCount == 1 ? '' : 's'} • Child Document',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelSmall?.copyWith(
                        color: cs.onSurfaceVariant,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              if (selectedCount > 0) ...[
                IconButton(
                  tooltip: 'Delete selected pages',
                  onPressed: onDelete,
                  icon: Icon(Icons.delete_outline, color: cs.error),
                ),
                IconButton(
                  tooltip: 'Share selected as PDF',
                  onPressed: onShare,
                  icon: Badge(
                    label: Text('$selectedCount'),
                    backgroundColor: cs.primary,
                    textColor: cs.onPrimary,
                    child: Icon(
                      Icons.picture_as_pdf_outlined,
                      color: cs.onSurface,
                    ),
                  ),
                ),
              ] else
                Material(
                  color: cs.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(8),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: onExport,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Text(
                        'Export',
                        style: textTheme.labelLarge?.copyWith(
                          color: cs.primary,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnimatedScanDock extends ConsumerStatefulWidget {
  final ValueNotifier<bool> visibleNotifier;
  final int? documentId;

  const _AnimatedScanDock({
    required this.visibleNotifier,
    required this.documentId,
  });

  @override
  ConsumerState<_AnimatedScanDock> createState() => _AnimatedScanDockState();
}

class _AnimatedScanDockState extends ConsumerState<_AnimatedScanDock>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _fade;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
    widget.visibleNotifier.addListener(_handleVisibilityChanged);
    if (widget.visibleNotifier.value) {
      _controller.value = 1;
    }
  }

  @override
  void didUpdateWidget(covariant _AnimatedScanDock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.visibleNotifier, widget.visibleNotifier)) {
      oldWidget.visibleNotifier.removeListener(_handleVisibilityChanged);
      widget.visibleNotifier.addListener(_handleVisibilityChanged);
      if (widget.visibleNotifier.value) {
        _controller.value = 1;
      } else {
        _controller.value = 0;
      }
    }
  }

  void _handleVisibilityChanged() {
    if (widget.visibleNotifier.value) {
      _controller.forward(from: 0);
    } else {
      _controller.stop();
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    widget.visibleNotifier.removeListener(_handleVisibilityChanged);
    _fade.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isExpanded = ref.watch(actionButtonDetailRiverpod);

    return ValueListenableBuilder<bool>(
      valueListenable: widget.visibleNotifier,
      builder: (context, visible, child) =>
          IgnorePointer(ignoring: !visible, child: child),
      child: FadeTransition(
        opacity: _fade,
        child: _ScanAgainDock(
          expanded: isExpanded,
          onToggle: () {
            ref.read(actionButtonDetailRiverpod.notifier).state = !isExpanded;
          },
          onCamera: () {
            ref.read(actionButtonDetailRiverpod.notifier).state = false;
            runScan(
              context,
              ref,
              ScanSource.camera,
              documentId: widget.documentId,
            );
          },
          onImage: () {
            ref.read(actionButtonDetailRiverpod.notifier).state = false;
            runScan(
              context,
              ref,
              ScanSource.gallery,
              documentId: widget.documentId,
            );
          },
        ),
      ),
    );
  }
}

class _ScanAgainDock extends StatelessWidget {
  final bool expanded;
  final VoidCallback onToggle;
  final VoidCallback onCamera;
  final VoidCallback onImage;

  const _ScanAgainDock({
    required this.expanded,
    required this.onToggle,
    required this.onCamera,
    required this.onImage,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: cs.surfaceContainerLowest,
        border: Border(top: BorderSide(color: cs.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOut,
                switchOutCurve: Curves.easeIn,
                layoutBuilder: (currentChild, previousChildren) => Stack(
                  alignment: Alignment.topCenter,
                  children: [...previousChildren, ?currentChild],
                ),
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SizeTransition(
                    sizeFactor: animation,
                    axisAlignment: -1,
                    child: child,
                  ),
                ),
                child: expanded
                    ? Padding(
                        key: const ValueKey('scan-mode-picker'),
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: _ModeButton(
                                icon: Icons.photo_camera_outlined,
                                label: 'Camera',
                                onTap: onCamera,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _ModeButton(
                                icon: Icons.photo_library_outlined,
                                label: 'Image',
                                onTap: onImage,
                              ),
                            ),
                          ],
                        ),
                      )
                    : const SizedBox.shrink(
                        key: ValueKey('scan-mode-picker-hidden'),
                      ),
              ),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: onToggle,
                  style: FilledButton.styleFrom(
                    backgroundColor: cs.primary,
                    foregroundColor: cs.onPrimary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    textStyle: textTheme.labelLarge,
                  ),
                  icon: const Icon(Icons.add_a_photo_outlined, size: 20),
                  label: const Text('Scan Again'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ModeButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: cs.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: cs.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 20, color: cs.primary),
              const SizedBox(width: 8),
              Text(
                label,
                style: textTheme.labelLarge?.copyWith(color: cs.onSurface),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
