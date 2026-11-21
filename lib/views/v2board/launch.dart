import 'package:material_ui/material_ui.dart';
import 'package:fl_clash/ui/ui.dart';

class PrismLaunch extends StatefulWidget {
  const PrismLaunch({super.key, required this.child});
  final Widget child;
  @override
  State<PrismLaunch> createState() => _PrismLaunchState();
}

class _PrismLaunchState extends State<PrismLaunch>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..forward();
  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      widget.child,
      AnimatedBuilder(
        animation: _animation,
        builder: (context, _) {
          if (_animation.isCompleted) return const SizedBox.shrink();
          final value = _animation.value;
          return Positioned.fill(
            child: Opacity(
              opacity: value < .75 ? 1 : ((1 - value) * 4).clamp(0.0, 1.0),
              child: ColoredBox(
                color: Theme.of(context).colorScheme.surface,
                child: Center(
                  child: Transform.scale(
                    scale:
                        .85 +
                        .15 *
                            Curves.easeOut.transform(
                              (value * 2).clamp(0.0, 1.0),
                            ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CustomPaint(
                          size: const Size(100, 100),
                          painter: _PrismPainter(
                            Theme.of(context).colorScheme.primary,
                            Theme.of(context).colorScheme.tertiary,
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'PrismVPN',
                          style: AppTextStyle.largeTitle.of(
                            context,
                            emphasized: true,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text('棱镜', style: AppTextStyle.title3.of(context)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ],
  );
}

class _PrismPainter extends CustomPainter {
  const _PrismPainter(this.primary, this.secondary);
  final Color primary;
  final Color secondary;
  @override
  void paint(Canvas canvas, Size size) {
    final left = Path()
      ..moveTo(50, 4)
      ..lineTo(6, 84)
      ..lineTo(50, 66)
      ..close();
    final right = Path()
      ..moveTo(50, 4)
      ..lineTo(94, 84)
      ..lineTo(50, 66)
      ..close();
    final base = Path()
      ..moveTo(6, 84)
      ..lineTo(50, 66)
      ..lineTo(94, 84)
      ..lineTo(50, 98)
      ..close();
    canvas.drawPath(left, Paint()..color = primary);
    canvas.drawPath(right, Paint()..color = secondary);
    canvas.drawPath(base, Paint()..color = primary.withValues(alpha: .5));
  }

  @override
  bool shouldRepaint(_PrismPainter oldDelegate) =>
      oldDelegate.primary != primary || oldDelegate.secondary != secondary;
}
