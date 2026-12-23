import 'package:fl_clash/ui/prism_mark.dart';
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
                        const PrismMark(size: 100),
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
