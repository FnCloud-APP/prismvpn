import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/common/service_probe.dart';
import 'package:fl_clash/providers/routed_probe.dart';
import 'package:fl_clash/providers/service_status.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:fl_clash/ui/prism_heading.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

class ServiceTestView extends ConsumerStatefulWidget {
  const ServiceTestView({super.key});
  @override
  ConsumerState<ServiceTestView> createState() => _ServiceTestViewState();
}

class _ServiceTestViewState extends ConsumerState<ServiceTestView> {
  @override
  Widget build(BuildContext context) {
    final connected = ref.watch(
      connectionPhaseProvider.select((phase) => phase.active),
    );
    final state = ref.watch(serviceStatusProvider);
    final busy = ServiceTarget.values.any(state.isLoading);
    final results = {
      for (final target in ServiceTarget.values)
        target:
            state.valueOf(target) ??
            (state.entryOf(target).phase == ProbePhase.failed
                ? const ServiceCheck(ServiceProbeStatus.failed)
                : null),
    };
    void test(List<ServiceTarget> targets) {
      ref.read(serviceStatusProvider.notifier).refresh(targets);
    }

    final strings = context.appLocalizations;
    return CommonScaffold(
      title: strings.v2Test,
      titleWidget: PrismHeading(strings.v2Test, AppGlyphs.speed),
      backgroundColor: context.colorScheme.surface,
      primaryAction: IconButtonData(
        glyph: AppGlyphs.refresh,
        tooltip: strings.v2TestAll,
        onPressed: !busy ? () => test(ServiceTarget.values) : null,
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth - 32;
          final columns = (width / MediaQuery.textScalerOf(context).scale(285))
              .floor()
              .clamp(1, 4);
          final cardWidth = (width - (columns - 1) * 12) / columns;
          final border = AppShape.all(16).copyWith(
            side: BorderSide(
              color: context.colorScheme.outlineVariant.withValues(alpha: .56),
            ),
          );
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              16,
              context.sectionsTopPadding,
              16,
              20 + context.bottomInset,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: connected
                      ? WrapAlignment.end
                      : WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  runSpacing: 10,
                  spacing: 12,
                  children: [
                    if (!connected)
                      Text(
                        strings.v2TestConnectFirst,
                        style: AppTextStyle.footnote
                            .of(context)
                            .copyWith(
                              color: context.colorScheme.onSurfaceVariant,
                            ),
                      ),
                    FilledButton.icon(
                      onPressed: !busy
                          ? () => test(ServiceTarget.values)
                          : null,
                      icon: const GlyphIcon(AppGlyphs.refresh),
                      label: Text(strings.v2TestAll),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final target in ServiceTarget.values)
                      SizedBox(
                        width: cardWidth,
                        child: Material(
                          color: context.colorScheme.surface,
                          shape: border,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
                            child: Row(
                              children: [
                                SvgPicture.asset(
                                  'assets/images/services/${target.icon}.svg',
                                  width: 24,
                                  height: 24,
                                  colorFilter: ColorFilter.mode(
                                    _brandColor(target),
                                    BlendMode.srcIn,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        target.label,
                                        style: AppTextStyle.headline.of(
                                          context,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 4,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 4,
                                            ),
                                            decoration: ShapeDecoration(
                                              color: _statusColor(
                                                results[target],
                                              ).withValues(alpha: .12),
                                              shape: AppShape.full,
                                            ),
                                            child: Text(
                                              state.isLoading(target)
                                                  ? strings.loading
                                                  : _label(
                                                      strings,
                                                      results[target],
                                                    ),
                                              style: AppTextStyle.footnote
                                                  .of(context, emphasized: true)
                                                  .copyWith(
                                                    color: _statusColor(
                                                      results[target],
                                                    ),
                                                  ),
                                            ),
                                          ),
                                          if (results[target]?.region
                                              case final region?
                                              when region.isNotEmpty)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 10,
                                                    vertical: 4,
                                                  ),
                                              decoration: ShapeDecoration(
                                                color: context
                                                    .colorScheme
                                                    .surfaceContainerHighest,
                                                shape: AppShape.full,
                                              ),
                                              child: Text(
                                                region,
                                                style: AppTextStyle.footnote.of(
                                                  context,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: strings.v2Test,
                                  onPressed: !state.isLoading(target)
                                      ? () => test([target])
                                      : null,
                                  icon: const GlyphIcon(AppGlyphs.refresh),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  String _label(AppLocalizations strings, ServiceCheck? result) =>
      switch (result?.status) {
        null => strings.servicePending,
        ServiceProbeStatus.available => strings.serviceAvailable,
        ServiceProbeStatus.restricted => strings.serviceRestricted,
        ServiceProbeStatus.unavailable => strings.serviceUnavailable,
        ServiceProbeStatus.disallowedIsp => strings.serviceDisallowedIsp,
        ServiceProbeStatus.blocked => strings.serviceBlocked,
        ServiceProbeStatus.unsupportedRegion =>
          strings.serviceUnsupportedRegion,
        ServiceProbeStatus.originalsOnly => strings.serviceOriginalsOnly,
        ServiceProbeStatus.comingSoon => strings.serviceComingSoon,
        ServiceProbeStatus.timeout => strings.timeout,
        ServiceProbeStatus.failed => strings.serviceFailed,
      };

  Color _statusColor(ServiceCheck? check) => switch (check?.status) {
    ServiceProbeStatus.available => const Color(0xFF0AA975),
    ServiceProbeStatus.unavailable ||
    ServiceProbeStatus.blocked ||
    ServiceProbeStatus.failed ||
    ServiceProbeStatus.timeout => context.colorScheme.error,
    _ => context.colorScheme.onSurfaceVariant,
  };

  Color _brandColor(ServiceTarget target) => switch (target) {
    ServiceTarget.youtube => const Color(0xFFFF0000),
    ServiceTarget.netflix => const Color(0xFFE50914),
    ServiceTarget.claude => const Color(0xFFD97757),
    ServiceTarget.gemini => const Color(0xFF4285F4),
    ServiceTarget.primeVideo => const Color(0xFF00A8E1),
    ServiceTarget.spotify => const Color(0xFF1DB954),
    ServiceTarget.discord => const Color(0xFF5865F2),
    ServiceTarget.bilibili => const Color(0xFF00AEEC),
    ServiceTarget.google => const Color(0xFF4285F4),
    _ => context.colorScheme.onSurface,
  };
}
