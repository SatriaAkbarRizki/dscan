import 'dart:io';
import 'dart:math' as math;

import 'package:dscan/model/scan_adjustment.dart';
import 'package:flutter/material.dart';

enum _EditTool { adjust, rotate }

/// Lets the user customize a picked gallery image before scanning:
/// drag four crop corners to match document edges and rotate the image.
///
/// Pops a [ScanAdjustment] when confirmed, or `null` when cancelled.
class GalleryCropScreen extends StatefulWidget {
  final String imagePath;
  final int pageIndex;
  final int pageCount;

  const GalleryCropScreen({
    super.key,
    required this.imagePath,
    this.pageIndex = 0,
    this.pageCount = 1,
  });

  @override
  State<GalleryCropScreen> createState() => _GalleryCropScreenState();
}

class _GalleryCropScreenState extends State<GalleryCropScreen> {
  static const _fullCorners = [
    Offset(0, 0),
    Offset(1, 0),
    Offset(1, 1),
    Offset(0, 1),
  ];

  List<Offset> _corners = List<Offset>.from(_fullCorners);
  int _quarterTurns = 0;
  _EditTool _activeTool = _EditTool.adjust;
  Size? _imageSize;
  bool _loadFailed = false;
  ImageStream? _imageStream;
  ImageStreamListener? _imageListener;

  @override
  void initState() {
    super.initState();
    _loadImageSize();
  }

  void _loadImageSize() {
    final stream = FileImage(
      File(widget.imagePath),
    ).resolve(const ImageConfiguration());
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (info, _) {
        if (mounted) {
          stream.removeListener(listener);
          _imageStream = null;
          _imageListener = null;
          setState(() {
            _imageSize = Size(
              info.image.width.toDouble(),
              info.image.height.toDouble(),
            );
          });
        }
      },
      onError: (Object error, StackTrace? stackTrace) {
        if (mounted) {
          stream.removeListener(listener);
          _imageStream = null;
          _imageListener = null;
          setState(() => _loadFailed = true);
        }
      },
    );
    _imageStream = stream;
    _imageListener = listener;
    stream.addListener(listener);
  }

  @override
  void dispose() {
    final stream = _imageStream;
    final listener = _imageListener;
    if (stream != null && listener != null) {
      stream.removeListener(listener);
    }
    super.dispose();
  }

  void _reset() {
    setState(() {
      _corners = List<Offset>.from(_fullCorners);
      _quarterTurns = 0;
    });
  }

  void _confirm() {
    Navigator.of(context).pop(
      ScanAdjustment(
        corners: <double>[
          for (final corner in _corners) ...[corner.dx, corner.dy],
        ],
        quarterTurns: _quarterTurns,
      ),
    );
  }

  void _rotateClockwise() {
    setState(() {
      _quarterTurns = (_quarterTurns + 1) % 4;
      final corners = _corners;
      Offset rotate(Offset point) => Offset(1 - point.dy, point.dx);
      _corners = [
        rotate(corners[3]),
        rotate(corners[0]),
        rotate(corners[1]),
        rotate(corners[2]),
      ];
    });
  }

  void _rotateCounterClockwise() {
    setState(() {
      _quarterTurns = (_quarterTurns + 3) % 4;
      final corners = _corners;
      Offset rotate(Offset point) => Offset(point.dy, 1 - point.dx);
      _corners = [
        rotate(corners[1]),
        rotate(corners[2]),
        rotate(corners[3]),
        rotate(corners[0]),
      ];
    });
  }

  void _dragCorner(int index, Offset delta, Rect displayRect) {
    final current = _corners[index];
    final next = Offset(
      (current.dx + delta.dx / displayRect.width).clamp(0.0, 1.0).toDouble(),
      (current.dy + delta.dy / displayRect.height).clamp(0.0, 1.0).toDouble(),
    );
    final proposed = List<Offset>.from(_corners)..[index] = next;
    if (_isConvexQuad(proposed)) {
      setState(() => _corners = proposed);
    }
  }

  bool _isConvexQuad(List<Offset> quad) {
    double? sign;
    for (var i = 0; i < 4; i++) {
      final a = quad[i];
      final b = quad[(i + 1) % 4];
      final c = quad[(i + 2) % 4];
      final cross =
          (b.dx - a.dx) * (c.dy - b.dy) - (b.dy - a.dy) * (c.dx - b.dx);
      if (cross.abs() < 1e-5) return false;
      final crossSign = cross.sign;
      sign ??= crossSign;
      if (sign != crossSign) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final nextLabel = widget.pageIndex < widget.pageCount - 1
        ? 'Next'
        : 'Apply';

    return Scaffold(
      backgroundColor: cs.surface,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Cancel',
          icon: Icon(Icons.close, color: cs.onSurface),
          onPressed: () => Navigator.of(context).pop(),
        ),
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Customize Scan',
              style: textTheme.titleMedium?.copyWith(color: cs.onSurface),
            ),
            if (widget.pageCount > 1)
              Text(
                'Page ${widget.pageIndex + 1} of ${widget.pageCount}',
                style: textTheme.labelSmall?.copyWith(
                  color: cs.onSurfaceVariant,
                ),
              ),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: _activeTool == _EditTool.adjust
                  ? Text(
                      'Drag the four corners to match the document edges.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _rotateCounterClockwise,
                          icon: const Icon(Icons.rotate_left, size: 18),
                          label: const Text('Rotate left'),
                        ),
                        const SizedBox(width: 12),
                        OutlinedButton.icon(
                          onPressed: _rotateClockwise,
                          icon: const Icon(Icons.rotate_right, size: 18),
                          label: const Text('Rotate right'),
                        ),
                      ],
                    ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: _buildEditor(context),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: cs.outlineVariant),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _ToolButton(
                        icon: Icons.crop_free,
                        label: 'Adjust',
                        selected: _activeTool == _EditTool.adjust,
                        onTap: () =>
                            setState(() => _activeTool = _EditTool.adjust),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: _ToolButton(
                        icon: Icons.rotate_90_degrees_ccw,
                        label: 'Rotate',
                        selected: _activeTool == _EditTool.rotate,
                        onTap: () =>
                            setState(() => _activeTool = _EditTool.rotate),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                color: cs.surfaceContainerLowest,
                border: Border(top: BorderSide(color: cs.outlineVariant)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _reset,
                          icon: const Icon(Icons.refresh, size: 18),
                          label: const Text('Reset'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _confirm,
                          icon: const Icon(Icons.check, size: 18),
                          label: Text(nextLabel),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEditor(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    if (_loadFailed) {
      return Center(
        child: Text(
          'Could not load this image.',
          style: textTheme.bodyMedium?.copyWith(color: cs.error),
        ),
      );
    }
    final imageSize = _imageSize;
    if (imageSize == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        const handleExtent = 48.0;
        final availableWidth = math.max(
          1.0,
          constraints.maxWidth - handleExtent,
        );
        final availableHeight = math.max(
          1.0,
          constraints.maxHeight - handleExtent,
        );
        final displayImageSize = _quarterTurns.isOdd
            ? Size(imageSize.height, imageSize.width)
            : imageSize;
        final fitted = applyBoxFit(
          BoxFit.contain,
          displayImageSize,
          Size(availableWidth, availableHeight),
        );
        final destination = fitted.destination;
        final imageRect = Rect.fromCenter(
          center: Offset(
            constraints.maxWidth / 2,
            constraints.maxHeight / 2,
          ),
          width: destination.width,
          height: destination.height,
        );

        final displayCorners = [
          for (final corner in _corners)
            Offset(
              imageRect.left + corner.dx * imageRect.width,
              imageRect.top + corner.dy * imageRect.height,
            ),
        ];
        final localCorners = [
          for (final point in displayCorners) point - imageRect.topLeft,
        ];

        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fromRect(
              rect: imageRect,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: RotatedBox(
                  quarterTurns: _quarterTurns,
                  child: Image.file(
                    File(widget.imagePath),
                    fit: BoxFit.fill,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
              ),
            ),
            if (_activeTool == _EditTool.adjust) ...[
              Positioned.fromRect(
                rect: imageRect,
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _ScanCropPainter(
                      corners: localCorners,
                      overlayColor: Colors.black.withValues(alpha: 0.55),
                      borderColor: cs.primary,
                    ),
                  ),
                ),
              ),
              for (var i = 0; i < displayCorners.length; i++)
                Positioned(
                  left: displayCorners[i].dx - handleExtent / 2,
                  top: displayCorners[i].dy - handleExtent / 2,
                  width: handleExtent,
                  height: handleExtent,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onPanUpdate: (details) =>
                        _dragCorner(i, details.delta, imageRect),
                    child: Center(child: _CornerHandle(color: cs.primary)),
                  ),
                ),
            ],
          ],
        );
      },
    );
  }
}

class _ToolButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ToolButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final color = selected ? cs.primary : cs.onSurfaceVariant;

    return Material(
      color: selected ? cs.surfaceContainerLowest : Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 20, color: color),
              const SizedBox(width: 8),
              Text(
                label,
                style: textTheme.labelLarge?.copyWith(
                  color: color,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CornerHandle extends StatelessWidget {
  final Color color;

  const _CornerHandle({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 3),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Center(
        child: Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
      ),
    );
  }
}

class _ScanCropPainter extends CustomPainter {
  final List<Offset> corners;
  final Color overlayColor;
  final Color borderColor;

  const _ScanCropPainter({
    required this.corners,
    required this.overlayColor,
    required this.borderColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (corners.length != 4) return;
    final quad = Path()
      ..moveTo(corners[0].dx, corners[0].dy)
      ..lineTo(corners[1].dx, corners[1].dy)
      ..lineTo(corners[2].dx, corners[2].dy)
      ..lineTo(corners[3].dx, corners[3].dy)
      ..close();

    final outer = Path()..addRect(Offset.zero & size);
    final mask = Path.combine(PathOperation.difference, outer, quad);
    canvas.drawPath(mask, Paint()..color = overlayColor);

    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final fraction in const [1 / 3, 2 / 3]) {
      final top = Offset.lerp(corners[0], corners[1], fraction)!;
      final bottom = Offset.lerp(corners[3], corners[2], fraction)!;
      final left = Offset.lerp(corners[0], corners[3], fraction)!;
      final right = Offset.lerp(corners[1], corners[2], fraction)!;
      canvas.drawLine(top, bottom, gridPaint);
      canvas.drawLine(left, right, gridPaint);
    }

    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(quad, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _ScanCropPainter oldDelegate) =>
      oldDelegate.corners != corners ||
      oldDelegate.overlayColor != overlayColor ||
      oldDelegate.borderColor != borderColor;
}
