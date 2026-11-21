import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:material_ui/material_ui.dart';

class PrismAuthSurface extends StatelessWidget {
  const PrismAuthSurface({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final ink = dark ? const Color(0xFFF5F5F7) : const Color(0xFF171719);
    final background = dark ? const Color(0xFF171719) : Colors.white;
    return Theme(
      data: theme.copyWith(
        inputDecorationTheme: theme.inputDecorationTheme.copyWith(
          filled: true,
          fillColor: dark ? const Color(0xFF242427) : const Color(0xFFF5F5F7),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 22,
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: ink,
            foregroundColor: background,
            minimumSize: const Size(0, 56),
            shape: AppShape.full,
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: ink,
            minimumSize: const Size(0, 52),
            shape: AppShape.full,
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(foregroundColor: ink),
        ),
      ),
      child: ColoredBox(
        color: background,
        child: LayoutBuilder(
          builder: (context, c) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (c.maxWidth >= 1000 && c.maxHeight >= 520)
                  Expanded(
                    flex: 4,
                    child: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFF17172B),
                            Color(0xFF31417A),
                            Color(0xFF715AA5),
                          ],
                        ),
                      ),
                      padding: const EdgeInsets.all(40),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'PrismVPN',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1,
                            ),
                          ),
                          const Spacer(),
                          const Center(child: PrismAuthMark(size: 160)),
                          const SizedBox(height: 40),
                          Text(
                            context.appLocalizations.v2Welcome,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 30,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '© ${DateTime.now().year} PrismVPN',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                Expanded(flex: 6, child: Center(child: child)),
              ],
            );
          },
        ),
      ),
    );
  }
}

class PrismAuthMark extends StatelessWidget {
  const PrismAuthMark({super.key, this.size = 48});
  final double size;
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: const _PrismMarkPainter());
}

class _PrismMarkPainter extends CustomPainter {
  const _PrismMarkPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final triangle = Path()
      ..moveTo(size.width * .5, 0)
      ..lineTo(size.width, size.height * .9)
      ..lineTo(0, size.height * .9)
      ..close();
    canvas.drawPath(
      triangle,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFEAF8FF),
            Color(0xFF6CD9FF),
            Color(0xFF7760FF),
            Color(0xFFFF66B0),
            Color(0xFFFFCF74),
          ],
        ).createShader(bounds),
    );
    canvas.drawPath(
      Path()
        ..moveTo(size.width * .5, 0)
        ..lineTo(size.width * .5, size.height * .62)
        ..lineTo(0, size.height * .9)
        ..close(),
      Paint()..color = Colors.white.withValues(alpha: .55),
    );
    canvas.drawPath(
      Path()
        ..moveTo(size.width * .5, size.height * .62)
        ..lineTo(size.width, size.height * .9)
        ..lineTo(size.width * .5, 0)
        ..close(),
      Paint()..color = Colors.white.withValues(alpha: .16),
    );
  }

  @override
  bool shouldRepaint(_PrismMarkPainter oldDelegate) => false;
}
