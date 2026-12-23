import 'package:material_ui/material_ui.dart';
import 'context.dart';
import 'icons/icons.dart';

class PrismHeading extends StatelessWidget {
  const PrismHeading(this.title, this.glyph, {super.key});
  final String title;
  final Glyph glyph;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (MediaQuery.sizeOf(context).width >= 360) ...[
          Container(
            width: MediaQuery.sizeOf(context).width < 480 ? 32 : 42,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  scheme.primary.withValues(alpha: .05),
                  scheme.primary.withValues(alpha: .13),
                ],
              ),
            ),
            child: Transform.rotate(
              angle: .10,
              child: GlyphIcon(glyph, size: 20, color: scheme.primary),
            ),
          ),
          const SizedBox(width: 12),
        ],
        Flexible(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: MediaQuery.sizeOf(context).width < 600 ? 19 : 23,
              fontWeight: FontWeight.w700,
              letterSpacing: -.45,
              color: scheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}
