import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:material_ui/material_ui.dart';

// Mirrors EZ-Theme's monochrome.scss and prism-surfaces.scss tokens.
class PrismAccountScaffold extends StatelessWidget {
  const PrismAccountScaffold({
    super.key,
    required this.title,
    required this.body,
    this.primaryAction,
  });
  final String title;
  final Widget body;
  final IconButtonData? primaryAction;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    final dark = base.brightness == Brightness.dark;
    final ink = dark ? const Color(0xFFF4F4F5) : const Color(0xFF171717);
    final page = dark ? const Color(0xFF111112) : const Color(0xFFFCFCFC);
    final surface = dark ? const Color(0xFF1A1A1C) : Colors.white;
    final soft = dark ? const Color(0xFF232326) : const Color(0xFFF5F5F5);
    final muted = dark ? const Color(0xFFA1A1A8) : const Color(0xFF737373);
    final line = dark ? const Color(0xFF303034) : const Color(0xFFE8E8E8);
    final scheme = base.colorScheme.copyWith(
      primary: ink,
      onPrimary: surface,
      secondary: ink,
      onSecondary: surface,
      primaryContainer: soft,
      onPrimaryContainer: ink,
      secondaryContainer: soft,
      onSecondaryContainer: ink,
      surface: page,
      onSurface: ink,
      onSurfaceVariant: muted,
      surfaceContainerLowest: surface,
      surfaceContainerLow: surface,
      surfaceContainer: soft,
      surfaceContainerHigh: soft,
      surfaceContainerHighest: soft,
      outline: line,
      outlineVariant: line,
      error: dark ? const Color(0xFFE69A9A) : const Color(0xFFB74B4B),
    );
    final theme = base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: page,
      dividerColor: line,
      iconTheme: base.iconTheme.copyWith(color: ink),
      filledButtonTheme: FilledButtonThemeData(
        style: (base.filledButtonTheme.style ?? const ButtonStyle()).copyWith(
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled) ? soft : ink,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled) ? muted : surface,
          ),
          minimumSize: const WidgetStatePropertyAll(Size(0, 46)),
          shape: const WidgetStatePropertyAll(AppShape.full),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: (base.outlinedButtonTheme.style ?? const ButtonStyle()).copyWith(
          foregroundColor: WidgetStatePropertyAll(ink),
          side: WidgetStatePropertyAll(BorderSide(color: line)),
          minimumSize: const WidgetStatePropertyAll(Size(0, 46)),
          shape: const WidgetStatePropertyAll(AppShape.full),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: (base.textButtonTheme.style ?? const ButtonStyle()).copyWith(
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled) ? muted : ink,
          ),
        ),
      ),
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        enabledBorder: AppShape.input.copyWith(
          borderSide: BorderSide(color: line),
        ),
        focusedBorder: AppShape.input.copyWith(
          borderSide: BorderSide(color: ink.withValues(alpha: .5)),
        ),
        filled: true,
        fillColor: soft,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 18,
        ),
        labelStyle: AppTextStyle.subheadline.of(context).copyWith(color: muted),
      ),
    );
    return Theme(
      data: theme,
      child: CommonScaffold(
        title: title,
        primaryAction: primaryAction,
        backgroundColor: page,
        body: DefaultTextStyle.merge(
          style: AppTextStyle.body.of(context).copyWith(color: ink),
          child: body,
        ),
      ),
    );
  }
}

class PrismAccountCard extends StatelessWidget {
  const PrismAccountCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(24),
    this.spectral = false,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool spectral;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final surface = dark ? const Color(0xFF1A1A1C) : Colors.white;
    final line = dark ? const Color(0xFF303034) : const Color(0xFFE8E8E8);
    return Container(
      decoration: ShapeDecoration(
        shape: AppShape.xl,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: spectral
              ? [
                  const Color(0xFFAE97E3).withValues(alpha: .48),
                  const Color(0xFF79B9E1).withValues(alpha: .2),
                  line,
                  const Color(0xFFEBA4C1).withValues(alpha: .32),
                  const Color(0xFFEBCF99).withValues(alpha: .48),
                ]
              : [line, line],
        ),
        shadows: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? .08 : .025),
            blurRadius: 28,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.all(1),
      child: Container(
        decoration: ShapeDecoration(
          shape: AppShape.all(AppCorner.xl - 1),
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [
              Color.alphaBlend(
                const Color(0xFF79B9E1).withValues(alpha: .07),
                surface,
              ),
              surface,
              Color.alphaBlend(
                const Color(0xFFEBA4C1).withValues(alpha: .05),
                surface,
              ),
            ],
          ),
        ),
        padding: padding,
        child: child,
      ),
    );
  }
}

class PrismAccountIcon extends StatelessWidget {
  const PrismAccountIcon(this.glyph, {super.key});
  final Glyph glyph;

  @override
  Widget build(BuildContext context) => Container(
    width: 48,
    height: 48,
    decoration: const ShapeDecoration(
      shape: AppShape.md,
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0x30AE97E3),
          Color(0x3079B9E1),
          Color(0x248DCEB5),
          Color(0x30EBA4C1),
        ],
      ),
    ),
    child: Center(child: GlyphIcon(glyph, size: 23)),
  );
}

class PrismAccountMetrics extends StatelessWidget {
  const PrismAccountMetrics({super.key, required this.values});
  final List<({String label, String value, Glyph glyph})> values;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final capacity = constraints.maxWidth >= 780
          ? 4
          : constraints.maxWidth >= 480
          ? 2
          : 1;
      final columns = capacity.clamp(1, values.length.clamp(1, 4));
      final width = (constraints.maxWidth - (columns - 1) * 16) / columns;
      return Wrap(
        spacing: 16,
        runSpacing: 16,
        children: [
          for (final item in values)
            SizedBox(
              width: width,
              child: PrismAccountCard(
                spectral: true,
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PrismAccountIcon(item.glyph),
                    const SizedBox(height: 16),
                    Text(
                      item.label,
                      style: AppTextStyle.footnote
                          .of(context)
                          .copyWith(
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.value,
                      style: AppTextStyle.title2.of(context, emphasized: true),
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );
}

class PrismAccountStatus extends StatelessWidget {
  const PrismAccountStatus(
    this.label, {
    super.key,
    this.success = false,
    this.pending = false,
  });
  final String label;
  final bool success;
  final bool pending;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final color = success
        ? (dark ? const Color(0xFF8DC5A2) : const Color(0xFF327C56))
        : pending
        ? (dark ? const Color(0xFFD8B171) : const Color(0xFFA16C24))
        : Theme.of(context).colorScheme.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: ShapeDecoration(
        shape: AppShape.full,
        color: color.withValues(alpha: .1),
      ),
      child: Text(
        label,
        style: AppTextStyle.caption1
            .of(context, emphasized: true)
            .copyWith(color: color),
      ),
    );
  }
}
