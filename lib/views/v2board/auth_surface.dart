import 'dart:math' as math;
import 'package:fl_clash/ui/prism_mark.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:material_ui/material_ui.dart';

class PrismAuthSurface extends StatelessWidget {
  const PrismAuthSurface({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ink = scheme.onSurface;
    final background = scheme.surface;
    final outline = OutlineInputBorder(
      borderRadius: BorderRadius.circular(24),
      borderSide: BorderSide(
        color: scheme.outlineVariant.withValues(alpha: .58),
      ),
    );
    final brand = DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: .5)),
        borderRadius: BorderRadius.circular(26),
      ),
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            PrismMark(size: 23),
            Text(
              'PrismVPN',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            ),
          ],
        ),
      ),
    );
    return Theme(
      data: theme.copyWith(
        inputDecorationTheme: theme.inputDecorationTheme.copyWith(
          filled: true,
          fillColor: ink.withValues(alpha: .028),
          enabledBorder: outline,
          focusedBorder: outline.copyWith(
            borderSide: BorderSide(color: scheme.primary, width: 1.4),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 15,
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: scheme.primary,
            foregroundColor: scheme.onPrimary,
            minimumSize: const Size(0, 46),
            shape: AppShape.full,
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: ink,
            side: BorderSide(
              color: scheme.outlineVariant.withValues(alpha: .65),
            ),
            minimumSize: const Size(0, 46),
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
            final split = c.maxWidth >= 760 && c.maxHeight >= 470;
            return SafeArea(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (split)
                    Expanded(
                      child: Container(
                        margin: const EdgeInsets.all(12),
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: scheme.primary.withValues(alpha: .048),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            brand,
                            Expanded(
                              child: Center(
                                child: AspectRatio(
                                  aspectRatio: 1,
                                  child: RepaintBoundary(
                                    child: CustomPaint(
                                      painter: _GlassOrbit(
                                        Color.lerp(
                                          scheme.primary,
                                          const Color(0xff525cab),
                                          .52,
                                        )!,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(18),
                              child: Text(
                                Localizations.localeOf(context).languageCode ==
                                        'zh'
                                    ? switch (DateTime.now().hour) {
                                        < 12 => '早上好',
                                        < 18 => '下午好',
                                        _ => '晚上好',
                                      }
                                    : context.appLocalizations.v2Welcome,
                                style: TextStyle(
                                  color: ink,
                                  fontSize: 34,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (!split && c.maxHeight > 370)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                            child: brand,
                          ),
                        Expanded(child: Center(child: child)),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _GlassOrbit extends CustomPainter {
  const _GlassOrbit(this.tint);
  final Color tint;
  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide;
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(r);
    for (var i = 0; i < 8; i++) {
      final angle = (i + .5) * math.pi / 4;
      final tilt = math.sin(angle);
      canvas.save();
      canvas.translate(.367 * math.cos(angle), .367 * tilt);
      canvas.rotate(angle);
      final face = Rect.fromCenter(
        center: Offset.zero,
        width: .217,
        height: .138 + .060 * tilt,
      );
      final paint = Paint();
      for (var layer = 8; layer >= 0; layer--) {
        final rim = face.shift(
          Offset(-.002 * layer, .004 * layer * math.cos(angle)),
        );
        paint.shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: layer == 0
              ? [
                  Color.lerp(Colors.white, tint, .085)!,
                  Color.lerp(Colors.white, tint, .245)!,
                ]
              : [
                  tint,
                  Colors.white,
                  tint,
                  Color.lerp(tint, Colors.black, .42)!,
                  Colors.white,
                ],
        ).createShader(rim);
        canvas.drawOval(rim, paint);
      }
      canvas.drawOval(
        face,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .003
          ..color = tint.withValues(alpha: .55),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_GlassOrbit old) => tint != old.tint;
}
