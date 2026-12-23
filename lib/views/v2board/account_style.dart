import 'package:fl_clash/ui/prism_heading.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:material_ui/material_ui.dart';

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
    final line = scheme.outlineVariant.withValues(alpha: .55);
    final l = context.appLocalizations;
    final glyph = title == l.v2My || title == l.v2Invite
        ? AppGlyphs.account
        : title == l.v2Tickets
        ? AppGlyphs.compose
        : title == l.v2Store || title == l.v2Market
        ? AppGlyphs.resources
        : title == l.v2Usage || title == l.trafficUsage
        ? AppGlyphs.speed
        : AppGlyphs.profiles;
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
        fillColor: ink.withValues(alpha: .035),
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
        titleWidget: PrismHeading(title, glyph),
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
    this.padding = const EdgeInsets.all(18),
    this.spectral = false,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool spectral;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      shape: AppShape.all(20).copyWith(
        side: BorderSide(
          color: spectral
              ? Color.alphaBlend(
                  scheme.primary.withValues(alpha: .16),
                  scheme.outlineVariant,
                )
              : scheme.outlineVariant.withValues(alpha: .56),
        ),
      ),
      color: spectral
          ? Color.alphaBlend(
              scheme.primary.withValues(alpha: .035),
              scheme.surfaceContainerLow,
            )
          : scheme.surface,
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: spectral
            ? BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(.55, -.9),
                  radius: 1.5,
                  colors: [
                    scheme.primary.withValues(alpha: .095),
                    scheme.primary.withValues(alpha: 0),
                  ],
                ),
              )
            : null,
        child: Padding(padding: padding, child: child),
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
    decoration: ShapeDecoration(
      shape: AppShape.md,
      color: context.colorScheme.primary.withValues(alpha: .09),
    ),
    child: Center(
      child: GlyphIcon(glyph, size: 23, color: context.colorScheme.primary),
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
      if (constraints.maxWidth >= MediaQuery.textScalerOf(context).scale(660) &&
          values.length <= 4) {
        return PrismAccountCard(
          child: Row(
            children: [
              for (final (index, item) in values.indexed) ...[
                if (index > 0)
                  Container(
                    width: 1,
                    height: 46,
                    margin: const EdgeInsets.symmetric(horizontal: 18),
                    color: context.colorScheme.outlineVariant.withValues(
                      alpha: .56,
                    ),
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          GlyphIcon(
                            item.glyph,
                            size: 16,
                            color: context.colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              item.label,
                              style: AppTextStyle.footnote
                                  .of(context)
                                  .copyWith(
                                    color: context.colorScheme.onSurfaceVariant,
                                  ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          item.value,
                          style: AppTextStyle.title2.of(
                            context,
                            emphasized: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      }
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
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(shape: BoxShape.circle, color: color),
            child: const SizedBox.square(dimension: 5),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: AppTextStyle.caption1
                  .of(context, emphasized: true)
                  .copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
