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
    this.iconActions = const [],
  });
  final String title;
  final Widget body;
  final IconButtonData? primaryAction;
  final List<IconButtonData> iconActions;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    final scheme = base.colorScheme;
    final ink = scheme.onSurface;
    final page = scheme.surface;
    final soft = scheme.surfaceContainerHighest;
    final muted = scheme.onSurfaceVariant;
    final line = scheme.outlineVariant;
    final theme = base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: page,
      dividerColor: line,
      iconTheme: base.iconTheme.copyWith(color: ink),
      filledButtonTheme: FilledButtonThemeData(
        style: (base.filledButtonTheme.style ?? const ButtonStyle()).copyWith(
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) =>
                states.contains(WidgetState.disabled) ? soft : scheme.primary,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled)
                ? muted
                : scheme.onPrimary,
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
        iconActions: iconActions,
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
    final scheme = Theme.of(context).colorScheme;
    return Material(
      shape: AppShape.xl.copyWith(
        side: BorderSide(
          color: spectral
              ? Color.alphaBlend(
                  scheme.primary.withValues(alpha: .16),
                  scheme.outlineVariant,
                )
              : scheme.outlineVariant,
        ),
      ),
      color: spectral
          ? Color.alphaBlend(
              scheme.primary.withValues(alpha: .035),
              scheme.surfaceContainerLow,
            )
          : scheme.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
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
    decoration: ShapeDecoration(
      shape: AppShape.md,
      color: Theme.of(context).colorScheme.primaryContainer,
    ),
    child: Center(
      child: GlyphIcon(
        glyph,
        size: 23,
        color: Theme.of(context).colorScheme.onPrimaryContainer,
      ),
    ),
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
          : constraints.maxWidth >= 330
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
                    Row(
                      children: [
                        GlyphIcon(
                          item.glyph,
                          size: 19,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            item.label,
                            style: AppTextStyle.footnote
                                .of(context)
                                .copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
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
