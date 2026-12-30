/// User customization for a gallery scan.
class ScanAdjustment {
  /// Normalized corners in display order: top-left, top-right, bottom-right,
  /// bottom-left. Stored as `[tlx, tly, trx, try, brx, bry, blx, bly]`.
  final List<double> corners;

  /// Clockwise quarter turns applied before rectifying [corners].
  final int quarterTurns;

  const ScanAdjustment({
    required this.corners,
    this.quarterTurns = 0,
  });
}
