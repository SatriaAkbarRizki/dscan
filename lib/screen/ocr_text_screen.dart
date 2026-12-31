import 'dart:io';
import 'dart:math' as math;

import 'package:dscan/config/config.dart';
import 'package:dscan/model/ocr_result.dart';
import 'package:dscan/service/ocr_service.dart';
import 'package:flutter/foundation.dart' show listEquals, setEquals;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

/// Shows word-level OCR detection boxes directly over the image.
///
/// Tap a word or drag across words to select specific text. The full text
/// result widget is hidden by default and opens from the **Text Result**
/// action.
class OcrTextScreen extends StatefulWidget {
  final List<String> imagePaths;

  const OcrTextScreen({super.key, required this.imagePaths});

  @override
  State<OcrTextScreen> createState() => _OcrTextScreenState();
}

class _OcrTextScreenState extends State<OcrTextScreen> {
  final PageController _pageController = PageController();
  final Set<int> _selectedTokens = {};

  bool _loading = true;
  String? _error;
  OcrResult? _result;
  int _pageIndex = 0;

  @override
  void initState() {
    super.initState();
    _recognize();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _recognize() async {
    setState(() {
      _loading = true;
      _error = null;
      _result = null;
      _selectedTokens.clear();
    });
    try {
      final result = await OcrService.instance.recognizeImages(widget.imagePaths);
      if (!mounted) return;
      setState(() {
        _result = result;
        _pageIndex = 0;
        _loading = false;
      });
    } catch (e) {
      ConfigGeneral.logger.e('OCR failed: $e');
      if (!mounted) return;
      setState(() {
        _error = 'Could not recognize text from this image.';
        _loading = false;
      });
    }
  }

  OcrImageResult? get _currentImage {
    final result = _result;
    if (result == null || result.images.isEmpty) return null;
    final index = _pageIndex.clamp(0, result.images.length - 1);
    return result.images[index];
  }

  String get _selectedText {
    final current = _currentImage;
    if (current == null || _selectedTokens.isEmpty) return '';
    final tokens = current.tokens;
    final buffer = StringBuffer();
    int? previousLine;
    for (var i = 0; i < tokens.length; i++) {
      if (!_selectedTokens.contains(i)) continue;
      final token = tokens[i];
      if (buffer.isNotEmpty) {
        buffer.write(previousLine == token.lineIndex ? ' ' : '\n');
      }
      buffer.write(token.text);
      previousLine = token.lineIndex;
    }
    return buffer.toString();
  }

  void _selectToken(int index) {
    setState(() {
      if (_selectedTokens.length == 1 && _selectedTokens.contains(index)) {
        _selectedTokens.clear();
      } else {
        _selectedTokens
          ..clear()
          ..add(index);
      }
    });
  }

  void _selectRange(int anchor, int current) {
    final start = math.min(anchor, current);
    final end = math.max(anchor, current);
    setState(() {
      _selectedTokens
        ..clear()
        ..addAll([for (var i = start; i <= end; i++) i]);
    });
  }

  void _clearSelection() {
    if (_selectedTokens.isEmpty) return;
    setState(() {
      _selectedTokens.clear();
    });
  }

  Future<void> _copySelectionOrAll() async {
    final result = _result;
    if (result == null) return;
    final selected = _selectedText;
    final text = selected.isNotEmpty ? selected : result.text;
    if (text.isEmpty) return;

    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            selected.isNotEmpty ? 'Selected text copied' : 'Text copied',
          ),
        ),
      );
  }

  Future<void> _showTextResult() async {
    final result = _result;
    if (result == null || !result.hasText) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => _OcrTextResultSheet(text: result.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final imageCount = widget.imagePaths.length;
    final hasText = _result?.hasText ?? false;

    return Scaffold(
      backgroundColor: cs.surface,
      body: Column(
        children: [
          DecoratedBox(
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
                            'OCR Text',
                            style: textTheme.headlineMedium?.copyWith(
                              color: cs.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            hasText
                                ? 'Tap, drag across words, or drag handles • Not saved'
                                : imageCount > 1
                                ? 'Extracted from $imageCount images • Not saved'
                                : 'Extracted from image • Not saved to documents',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.labelSmall?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(child: _buildBody(context)),
          if (!_loading && _error == null && hasText)
            DecoratedBox(
              decoration: BoxDecoration(
                color: cs.surfaceContainerLowest,
                border: Border(top: BorderSide(color: cs.outlineVariant)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_selectedTokens.isNotEmpty) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
                          decoration: BoxDecoration(
                            color: cs.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: cs.outlineVariant),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _selectedText,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: cs.onSurface,
                                  ),
                                ),
                              ),
                              IconButton(
                                onPressed: _clearSelection,
                                tooltip: 'Clear selection',
                                icon: const Icon(Icons.close, size: 16),
                                visualDensity: VisualDensity.compact,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 30,
                                  minHeight: 30,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _copySelectionOrAll,
                              icon: const Icon(Icons.copy, size: 18),
                              label: Text(
                                _selectedTokens.isEmpty
                                    ? 'Copy All'
                                    : 'Copy Selected (${_selectedTokens.length})',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: _showTextResult,
                              icon: const Icon(
                                Icons.text_snippet_outlined,
                                size: 18,
                              ),
                              label: const Text('Text Result'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    if (_loading) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 78,
                height: 78,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: cs.primary.withValues(alpha: 0.1),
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
                            backgroundColor: cs.primary.withValues(alpha: 0.14),
                          ),
                        ),
                        Icon(
                          Icons.document_scanner_outlined,
                          size: 24,
                          color: cs.primary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Recognizing text...',
                style: textTheme.titleMedium?.copyWith(color: cs.onSurface),
              ),
              const SizedBox(height: 6),
              Text(
                'Extracting text from your image on-device',
                textAlign: TextAlign.center,
                style: textTheme.bodySmall?.copyWith(
                  color: cs.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 40, color: cs.error),
              const SizedBox(height: 12),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: textTheme.bodyLarge?.copyWith(color: cs.onSurface),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _recognize,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    final result = _result;
    if (result == null || !result.hasText) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: cs.surfaceContainerLow,
                ),
                child: Icon(
                  Icons.text_fields_outlined,
                  size: 32,
                  color: cs.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'No text found',
                style: textTheme.titleMedium?.copyWith(color: cs.onSurface),
              ),
              const SizedBox(height: 6),
              Text(
                'Try an image with clearer, sharper text.',
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  color: cs.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final images = result.images;
    final currentIndex = _pageIndex.clamp(0, images.length - 1);

    return Column(
      children: [
        Expanded(
          child: PageView.builder(
            controller: _pageController,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: images.length,
            onPageChanged: (index) {
              setState(() {
                _pageIndex = index;
                _selectedTokens.clear();
              });
            },
            itemBuilder: (context, index) {
              final image = images[index];
              final isCurrent = index == currentIndex;
              return Padding(
                padding: const EdgeInsets.all(16),
                child: _OcrImageOverlay(
                  image: image,
                  selectedTokens: isCurrent
                      ? _selectedTokens
                      : const <int>{},
                  onTapToken: isCurrent ? _selectToken : (_) {},
                  onTapEmpty: isCurrent ? _clearSelection : () {},
                  onDragSelect: isCurrent ? _selectRange : (_, _) {},
                ),
              );
            },
          ),
        ),
        if (images.length > 1)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  onPressed: currentIndex > 0
                      ? () => _pageController.previousPage(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                        )
                      : null,
                  tooltip: 'Previous image',
                  icon: const Icon(Icons.chevron_left, size: 20),
                  visualDensity: VisualDensity.compact,
                ),
                for (var i = 0; i < images.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: i == currentIndex ? 20 : 7,
                    height: 7,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: i == currentIndex
                          ? cs.primary
                          : cs.outlineVariant,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                IconButton(
                  onPressed: currentIndex < images.length - 1
                      ? () => _pageController.nextPage(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                        )
                      : null,
                  tooltip: 'Next image',
                  icon: const Icon(Icons.chevron_right, size: 20),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _OcrImageOverlay extends StatefulWidget {
  final OcrImageResult image;
  final Set<int> selectedTokens;
  final ValueChanged<int> onTapToken;
  final VoidCallback onTapEmpty;
  final void Function(int anchor, int current) onDragSelect;

  const _OcrImageOverlay({
    required this.image,
    required this.selectedTokens,
    required this.onTapToken,
    required this.onTapEmpty,
    required this.onDragSelect,
  });

  @override
  State<_OcrImageOverlay> createState() => _OcrImageOverlayState();
}

class _OcrImageOverlayState extends State<_OcrImageOverlay> {
  final GlobalKey _stackKey = GlobalKey();
  int? _dragAnchor;
  int? _handleAnchor;

  Rect _tokenRect(Rect normalized, Rect imageRect) {
    return Rect.fromLTRB(
      imageRect.left + normalized.left * imageRect.width,
      imageRect.top + normalized.top * imageRect.height,
      imageRect.left + normalized.right * imageRect.width,
      imageRect.top + normalized.bottom * imageRect.height,
    );
  }

  int? _hitTest(Offset local, Rect imageRect, List<OcrToken> tokens) {
    if (!imageRect.contains(local)) return null;

    int? best;
    var bestArea = double.infinity;
    for (var i = 0; i < tokens.length; i++) {
      final rect = _tokenRect(tokens[i].normalizedBounds, imageRect).inflate(3);
      if (!rect.contains(local)) continue;
      final area = rect.width * rect.height;
      if (area < bestArea) {
        bestArea = area;
        best = i;
      }
    }
    if (best != null) return best;

    // Be forgiving when tapping or dragging near a small word.
    var nearestDistance = 18.0;
    for (var i = 0; i < tokens.length; i++) {
      final rect = _tokenRect(tokens[i].normalizedBounds, imageRect).inflate(2);
      final dx = local.dx < rect.left
          ? rect.left - local.dx
          : (local.dx > rect.right ? local.dx - rect.right : 0.0);
      final dy = local.dy < rect.top
          ? rect.top - local.dy
          : (local.dy > rect.bottom ? local.dy - rect.bottom : 0.0);
      final distance = math.sqrt(dx * dx + dy * dy);
      if (distance < nearestDistance) {
        nearestDistance = distance;
        best = i;
      }
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tokens = widget.image.tokens;

    return LayoutBuilder(
      builder: (context, constraints) {
        final fitted = applyBoxFit(
          BoxFit.contain,
          widget.image.imageSize,
          Size(constraints.maxWidth, constraints.maxHeight),
        );
        final size = fitted.destination;
        final imageRect = Rect.fromCenter(
          center: Offset(
            constraints.maxWidth / 2,
            constraints.maxHeight / 2,
          ),
          width: math.max(1, size.width),
          height: math.max(1, size.height),
        );

        int? firstSelected;
        int? lastSelected;
        for (var i = 0; i < tokens.length; i++) {
          if (!widget.selectedTokens.contains(i)) continue;
          firstSelected ??= i;
          lastSelected = i;
        }

        return MouseRegion(
          cursor: SystemMouseCursors.text,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (details) {
              _dragAnchor = null;
              final hit = _hitTest(details.localPosition, imageRect, tokens);
              if (hit == null) {
                widget.onTapEmpty();
              } else {
                widget.onTapToken(hit);
              }
            },
            onPanDown: (details) {
              _dragAnchor = _hitTest(
                details.localPosition,
                imageRect,
                tokens,
              );
            },
            onPanStart: (_) {
              final anchor = _dragAnchor;
              if (anchor != null) {
                widget.onDragSelect(anchor, anchor);
              }
            },
            onPanUpdate: (details) {
              final anchor = _dragAnchor;
              if (anchor == null) return;
              final hit = _hitTest(details.localPosition, imageRect, tokens);
              if (hit != null) {
                widget.onDragSelect(anchor, hit);
              }
            },
            onPanEnd: (_) {
              _dragAnchor = null;
            },
            onPanCancel: () {
              _dragAnchor = null;
            },
            child: Stack(
              key: _stackKey,
              clipBehavior: Clip.none,
              children: [
                Positioned.fromRect(
                  rect: imageRect,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(
                      File(widget.image.imagePath),
                      fit: BoxFit.fill,
                      filterQuality: FilterQuality.medium,
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: cs.surfaceContainerLow,
                        child: Icon(
                          Icons.broken_image_outlined,
                          size: 40,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned.fromRect(
                  rect: imageRect,
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _OcrOverlayPainter(
                        imageRect: Offset.zero & imageRect.size,
                        tokens: tokens,
                        selectedTokens: Set<int>.of(widget.selectedTokens),
                        color: cs.primary,
                      ),
                    ),
                  ),
                ),
                if (firstSelected != null && lastSelected != null)
                  _buildHandle(
                    tokenIndex: firstSelected,
                    isStart: true,
                    anchor: lastSelected,
                    imageRect: imageRect,
                    tokens: tokens,
                    color: cs.primary,
                  ),
                if (firstSelected != null && lastSelected != null)
                  _buildHandle(
                    tokenIndex: lastSelected,
                    isStart: false,
                    anchor: firstSelected,
                    imageRect: imageRect,
                    tokens: tokens,
                    color: cs.primary,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHandle({
    required int tokenIndex,
    required bool isStart,
    required int anchor,
    required Rect imageRect,
    required List<OcrToken> tokens,
    required Color color,
  }) {
    final tokenRect = _tokenRect(tokens[tokenIndex].normalizedBounds, imageRect);
    final center = Offset(
      isStart ? tokenRect.left : tokenRect.right,
      tokenRect.bottom,
    );
    const handleSize = 32.0;

    return Positioned(
      left: center.dx - handleSize / 2,
      top: center.dy - handleSize / 2,
      width: handleSize,
      height: handleSize,
      child: MouseRegion(
        cursor: SystemMouseCursors.grab,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {},
          onPanDown: (_) {
            _handleAnchor = anchor;
          },
          onPanUpdate: (details) {
            final fixedAnchor = _handleAnchor;
            if (fixedAnchor == null) return;
            final box = _stackKey.currentContext?.findRenderObject();
            if (box is! RenderBox) return;
            final local = box.globalToLocal(details.globalPosition);
            final hit = _hitTest(local, imageRect, tokens);
            if (hit != null) {
              widget.onDragSelect(fixedAnchor, hit);
            }
          },
          onPanEnd: (_) {
            _handleAnchor = null;
          },
          onPanCancel: () {
            _handleAnchor = null;
          },
          child: Center(
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.25),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OcrOverlayPainter extends CustomPainter {
  final Rect imageRect;
  final List<OcrToken> tokens;
  final Set<int> selectedTokens;
  final Color color;

  const _OcrOverlayPainter({
    required this.imageRect,
    required this.tokens,
    required this.selectedTokens,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < tokens.length; i++) {
      final bounds = tokens[i].normalizedBounds;
      final rect = Rect.fromLTRB(
        imageRect.left + bounds.left * imageRect.width,
        imageRect.top + bounds.top * imageRect.height,
        imageRect.left + bounds.right * imageRect.width,
        imageRect.top + bounds.bottom * imageRect.height,
      ).inflate(1);
      final selected = selectedTokens.contains(i);
      final radius = Radius.circular(selected ? 4 : 2.5);

      final fillPaint = Paint()
        ..color = color.withValues(alpha: selected ? 0.34 : 0.1);
      canvas.drawRRect(RRect.fromRectAndRadius(rect, radius), fillPaint);

      final borderPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = selected ? 2.2 : 1.0
        ..color = selected
            ? color
            : color.withValues(alpha: 0.42);
      canvas.drawRRect(RRect.fromRectAndRadius(rect, radius), borderPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _OcrOverlayPainter oldDelegate) {
    return oldDelegate.imageRect != imageRect ||
        !listEquals(oldDelegate.tokens, tokens) ||
        !setEquals(oldDelegate.selectedTokens, selectedTokens) ||
        oldDelegate.color != color;
  }
}

class _OcrTextResultSheet extends StatelessWidget {
  final String text;

  const _OcrTextResultSheet({required this.text});

  Future<void> _copyText(BuildContext context) async {
    if (text.isEmpty) return;
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    Navigator.of(context).pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Text copied')));
  }

  Future<void> _shareText(BuildContext context) async {
    if (text.isEmpty) return;
    try {
      await SharePlus.instance.share(
        ShareParams(text: text, subject: 'OCR Text'),
      );
    } catch (e) {
      ConfigGeneral.logger.w('Sharing OCR text failed: $e');
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not share text.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final maxHeight = MediaQuery.of(context).size.height * 0.78;

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'OCR Result',
                      style: textTheme.headlineMedium?.copyWith(
                        color: cs.onSurface,
                      ),
                    ),
                  ),
                  Text(
                    '${text.length} characters',
                    style: textTheme.labelSmall?.copyWith(
                      color: cs.onSurfaceVariant,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Flexible(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cs.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: cs.outlineVariant),
                  ),
                  child: SingleChildScrollView(
                    child: Text(
                      text,
                      style: textTheme.bodyLarge?.copyWith(
                        color: cs.onSurface,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _copyText(context),
                      icon: const Icon(Icons.copy, size: 18),
                      label: const Text('Copy Text'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => _shareText(context),
                      icon: const Icon(Icons.share_outlined, size: 18),
                      label: const Text('Share Text'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
