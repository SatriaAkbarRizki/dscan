import 'package:flutter/material.dart';

class LoadingDialogController {
  BuildContext? _dialogContext;
  RawDialogRoute<void>? _route;
  Future<void>? _pushFuture;
  bool _visible = false;

  bool get isVisible => _visible;

  Future<void> show(
    BuildContext context, {
    String title = 'Processing scan...',
    String subtitle = 'Converting and saving pages in the background',
  }) async {
    if (_visible || !context.mounted) return;
    _visible = true;
    final route = RawDialogRoute<void>(
      barrierDismissible: false,
      barrierLabel: title,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        _dialogContext = dialogContext;
        return _LoadingDialog(title: title, subtitle: subtitle);
      },
      transitionBuilder:
          (dialogContext, animation, secondaryAnimation, child) {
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
    _route = route;
    _pushFuture = Navigator.of(context, rootNavigator: true).push(route);
    await WidgetsBinding.instance.endOfFrame;
  }

  Future<void> hide() async {
    if (!_visible) return;
    _visible = false;
    final route = _route;
    final dialogContext = _dialogContext;
    final pushed = _pushFuture;
    _route = null;
    _dialogContext = null;
    _pushFuture = null;
    if (dialogContext != null && dialogContext.mounted) {
      Navigator.of(dialogContext, rootNavigator: true).pop();
    }
    if (pushed != null) {
      await pushed;
    }
    if (route != null) {
      await route.completed;
    }
  }
}

class _LoadingDialog extends StatefulWidget {
  final String title;
  final String subtitle;

  const _LoadingDialog({required this.title, required this.subtitle});

  @override
  State<_LoadingDialog> createState() => _LoadingDialogState();
}

class _LoadingDialogState extends State<_LoadingDialog>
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
                        color: cs.primary.withValues(alpha: 0.08 + 0.08 * pulse),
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
                  widget.title,
                  textAlign: TextAlign.center,
                  style: textTheme.titleMedium?.copyWith(color: cs.onSurface),
                ),
                const SizedBox(height: 6),
                Text(
                  widget.subtitle,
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
