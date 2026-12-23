part of 'dashboard.dart';

class _ConnectionHome extends StatelessWidget {
  const _ConnectionHome({
    required this.platform,
    required this.scroll,
    required this.overviewKey,
    required this.onExpand,
    required this.onEdit,
    required this.editing,
    required this.details,
  });
  final SupportPlatform platform;
  final VoidCallback? onEdit;
  final bool editing;
  final Widget? details;
  final VoidCallback onExpand;
  final ScrollController scroll;
  final GlobalKey overviewKey;

  @override
  Widget build(BuildContext context) {
    final expanded = details != null;
    final scale = DashboardDensityScope.scaleOf(context);
    return Scaffold(
      backgroundColor: DashboardColors.of(context).page,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const RepaintBoundary(
            key: ValueKey('prism-connection-map'),
            child: _PacificMap(),
          ),
          SafeArea(
            child: Column(
              children: [
                _toolbar(context),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, area) {
                      final wide = area.maxWidth >= 740 * scale;
                      final margin = wide ? 24.0 : 16.0;
                      final bottom = margin + context.bottomInset;
                      final height = math.max(
                        0.0,
                        area.maxHeight - 12 - bottom,
                      );
                      return CustomScrollView(
                        controller: scroll,
                        physics: const AlwaysScrollableScrollPhysics(),
                        scrollCacheExtent: editing
                            ? ScrollCacheExtent.viewport(
                                DashboardWidget.values.length.toDouble(),
                              )
                            : expanded
                            ? const ScrollCacheExtent.viewport(2)
                            : null,
                        slivers: [
                          SliverToBoxAdapter(
                            child: Padding(
                              key: overviewKey,
                              padding: EdgeInsets.fromLTRB(
                                margin,
                                12,
                                margin,
                                expanded ? 4 : bottom,
                              ),
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  minHeight: expanded
                                      ? math.min(height, wide ? 460 : 570)
                                      : height,
                                ),
                                child: AbsorbPointer(
                                  absorbing: editing,
                                  child: ExcludeFocus(
                                    excluding: editing,
                                    child: _overview(context, wide, scale),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          ?details,
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _overview(BuildContext context, bool wide, double scale) {
    final density = DashboardDensityScope.of(context);
    final expanded = details != null;
    final panel = SizedBox(
      width: wide ? 350 * scale : 560,
      child: _ConnectionPanel(
        key: const ValueKey('prism-connection-panel'),
        compact: !wide,
        platform: expanded ? platform : null,
      ),
    );
    final outbound = SizedBox(
      height: (density.isCompact ? 176 : 208) * scale,
      child: const CurrentOutboundCard(detailsOnly: true),
    );
    if (!wide) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const _ConstrainedHomeCheckin(),
          Padding(
            padding: EdgeInsets.only(top: expanded ? 6 : 80),
            child: panel,
          ),
          if (expanded && density.isDesktop)
            Padding(padding: const EdgeInsets.only(top: 12), child: outbound),
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: 22,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              const _ConstrainedHomeCheckin(),
              if (expanded) outbound else const _RateStrip(),
            ],
          ),
        ),
        panel,
      ],
    );
  }

  Widget _toolbar(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final expanded = details != null;
    final palette = DashboardColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
      child: IconButtonTheme(
        data: IconButtonThemeData(
          style: IconButton.styleFrom(
            backgroundColor: palette.card,
            foregroundColor: colors.onSurface,
            side: BorderSide(
              color: colors.outlineVariant.withValues(alpha: .55),
            ),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          spacing: 8,
          children: [
            if (editing) ...[
              Expanded(child: PrismHeading(l.editDashboard, AppGlyphs.speed)),
              IconButton(
                tooltip: l.done,
                onPressed: onEdit,
                icon: const GlyphIcon(AppGlyphs.check),
              ),
            ] else ...[
              if (expanded && onEdit != null)
                IconButton(
                  tooltip: l.editDashboard,
                  onPressed: onEdit,
                  icon: const GlyphIcon(AppGlyphs.edit, size: 19),
                ),
              if (expanded && coreLib == null)
                const CoreStatusButton(compact: true),
              const Spacer(),
              IconButton(
                tooltip: l.profiles,
                onPressed: () => showProfilesSheet(context),
                icon: const GlyphIcon(AppGlyphs.profiles, size: 19),
              ),
              const PanelNotificationBell(),
              IconButton(
                tooltip: expanded ? l.connection : l.advancedConfig,
                isSelected: expanded,
                style: expanded
                    ? IconButton.styleFrom(
                        backgroundColor: colors.primary,
                        foregroundColor: colors.onPrimary,
                        side: BorderSide.none,
                      )
                    : null,
                onPressed: onExpand,
                icon: const GlyphIcon(AppGlyphs.layers, size: 19),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ConstrainedHomeCheckin extends StatelessWidget {
  const _ConstrainedHomeCheckin();
  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 420),
    child: const PanelHomeContent(checkinOnly: true),
  );
}

// Wrap the two halves of the land mask at the date line.
class _PacificMap extends ConsumerStatefulWidget {
  const _PacificMap();
  @override
  ConsumerState<_PacificMap> createState() => _PacificMapState();
}

class _PacificMapState extends ConsumerState<_PacificMap> {
  late final OutboundIpProbe _probe;

  @override
  void initState() {
    super.initState();
    _probe = ref.read(outboundIpProbeProvider.notifier)..watch(routedOutbound);
  }

  @override
  void dispose() {
    _probe.unwatch(routedOutbound);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final code = ref.watch(
      outboundIpProbeProvider.select(
        (state) => state.entryOf(routedOutbound).value?.countryCode,
      ),
    );
    final point = _regionPoints[code?.toUpperCase()];
    final active = ref.watch(
      connectionPhaseProvider.select((phase) => phase.active),
    );
    final color = active
        ? const Color(0xff00bc82)
        : context.colorScheme.primary;
    return LayoutBuilder(
      builder: (context, c) {
        final narrow = c.maxWidth < 780;
        final width = math.max(c.maxWidth * 1.35, c.maxHeight * 2.05);
        final x = c.maxWidth * (narrow ? .51 : .30);
        final y = c.maxHeight * (narrow ? .22 : .34);
        final seam = point == null
            ? c.maxWidth * (narrow ? .97 : .49)
            : (x + width * (180 - point.$1) / 360) % width;
        final top = point == null
            ? 0.0
            : y - width * (83 - point.$2) * 7 / 2400;
        return Stack(
          children: [
            for (final left in [seam - width, seam])
              Positioned(
                left: left,
                top: top,
                width: width,
                height: width * .42,
                child: Image.asset(
                  'assets/images/prism_land.png',
                  fit: BoxFit.fill,
                  excludeFromSemantics: true,
                  color: context.colorScheme.primary.withValues(
                    alpha: context.colorScheme.brightness == Brightness.dark
                        ? .40
                        : .38,
                  ),
                ),
              ),
            if (point != null)
              Positioned(
                left: x - 18,
                top: y - 18,
                child: Tooltip(
                  message: code!,
                  child: Container(
                    width: 36,
                    height: 36,
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: color.withValues(alpha: .14),
                      border: Border.all(color: color.withValues(alpha: .42)),
                    ),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: color,
                        border: Border.all(
                          color: context.colorScheme.surface,
                          width: 2,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ConnectionPanel extends ConsumerWidget {
  const _ConnectionPanel({
    super.key,
    required this.compact,
    required this.platform,
  });
  final SupportPlatform? platform;
  final bool compact;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.appLocalizations;
    final s = context.colorScheme;
    final phase = ref.watch(connectionPhaseProvider);
    final active = phase.active;
    final direct = ref.watch(
      patchClashConfigProvider.select((state) => state.mode == Mode.direct),
    );
    final status = active && direct
        ? '${phase.statusText(context)} · ${Mode.direct.label}'
        : phase.statusText(context);
    final accent = phase.color(context);
    final profile = ref.watch(currentProfileProvider);
    final tabs = ref.watch(proxiesTabControllerStateProvider);
    final group = tabs.currentGroupName ?? tabs.groupNames.firstOrNull;
    final node = group == null
        ? null
        : ref.watch(selectedProxyNameProvider(group));
    final (flag, nodeLabel) = splitNodeLabel(node ?? l.v2ChooseNode);
    final mode = ref.watch(
      patchClashConfigProvider.select((state) => state.mode),
    );
    final sub = PanelHomeContent.subscriptionOf(context);
    final info = profile?.subscriptionInfo;
    final total = sub?.total ?? info?.total ?? 0;
    final used = sub?.used ?? ((info?.upload ?? 0) + (info?.download ?? 0));
    final expiry = sub == null ? info?.expire : sub.expiresAt;
    final days = expiry == null || expiry <= 0
        ? null
        : ((expiry - DateTime.now().millisecondsSinceEpoch ~/ 1000) / 86400)
              .ceil();
    final dense =
        compact && platform != null && MediaQuery.sizeOf(context).height < 750;
    Widget metric(String label, String value) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: dense ? 2 : 4,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 12, color: s.onSurfaceVariant),
          ),
          Text(
            value,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
    return _FloatSurface(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: dense ? 5 : 10,
        children: [
          Container(
            padding: EdgeInsets.all(dense ? 8 : 11),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: .105),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              spacing: 10,
              children: [
                CircleAvatar(
                  radius: 17,
                  backgroundColor: s.surface,
                  child: GlyphIcon(
                    active ? AppGlyphs.checkCircle : AppGlyphs.status,
                    color: accent,
                    size: 19,
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.status,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        status,
                        style: TextStyle(
                          color: Color.lerp(accent, s.onSurface, .24),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: l.switchProfile,
                  onPressed: () => showProfilesSheet(context),
                  icon: const GlyphIcon(AppGlyphs.sync, size: 17),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: 10,
              vertical: dense ? 0 : 3,
            ),
            child: Row(
              children: [
                metric(
                  l.v2TrafficRemaining,
                  total <= 0
                      ? '—'
                      : '${((total - used).clamp(0, total) / 1073741824).toStringAsFixed(2)} GB',
                ),
                metric(
                  l.v2TimeRemaining,
                  days == null
                      ? (sub == null && info == null ? '—' : l.v2Unlimited)
                      : days <= 0
                      ? l.v2Expired
                      : '$days ${l.v2Days}',
                ),
              ],
            ),
          ),
          Container(
            key: const ValueKey('prism-outbound-modes'),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: s.onSurface.withValues(alpha: .05),
              borderRadius: BorderRadius.circular(28),
            ),
            child: Row(
              children: [
                for (final item in Mode.values)
                  Expanded(
                    child: TextButton(
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        foregroundColor: item == mode
                            ? s.onSurface
                            : s.onSurfaceVariant,
                        backgroundColor: item == mode
                            ? s.surface
                            : Colors.transparent,
                        minimumSize: const Size(0, 36),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: () {
                        if (item != mode) {
                          ref
                              .read(setupActionProvider.notifier)
                              .changeMode(item);
                        }
                      },
                      child: Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (platform case final platform?)
            _AdvancedControls(
              platform: platform,
              showImport: profile != null || active,
            )
          else if (compact && active)
            const _RateStrip(embedded: true),
          Material(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: s.outlineVariant.withValues(alpha: .6)),
            ),
            color: DashboardColors.of(context).card,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => showSheet<void>(
                context: context,
                bottom: true,
                builder: (_) => const ProxiesView(picker: true),
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: dense ? 9 : 13,
                ),
                child: Row(
                  spacing: 12,
                  children: [
                    if (flag != null)
                      NodeFlag(flag)
                    else
                      GlyphIcon(AppGlyphs.proxies, color: s.primary, size: 22),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          EmojiText(
                            nodeLabel,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          if (group != null)
                            Text(
                              group,
                              style: TextStyle(
                                color: s.onSurfaceVariant,
                                fontSize: 12,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const GlyphIcon(AppGlyphs.chevronForward, size: 17),
                  ],
                ),
              ),
            ),
          ),
          const _ConnectionAction(),
        ],
      ),
    );
  }
}

class _AdvancedControls extends StatelessWidget {
  const _AdvancedControls({required this.platform, required this.showImport});
  final bool showImport;
  final SupportPlatform platform;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final theme = context.colorScheme;
    final scale = DashboardDensityScope.scaleOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Row(
          children: [
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                l.advancedConfig,
                style: AppTextStyle.subheadline.of(context, emphasized: true),
              ),
            ),
            if (showImport)
              Flexible(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: AddProfileMenu(
                    builder: (open) => TextButton.icon(
                      onPressed: open,
                      icon: GlyphIcon(
                        AppGlyphs.addCircle,
                        size: 16,
                        color: theme.primary,
                      ),
                      label: Text(l.addProfile),
                    ),
                  ),
                ),
              ),
          ],
        ),
        if (DashboardWidget.networkTakeover.platforms.contains(platform))
          const NetworkTakeoverControls()
        else if (DashboardWidget.vpnButton.platforms.contains(platform))
          SizedBox(height: 54 * scale, child: const VpnTile()),
      ],
    );
  }
}

class _FloatSurface extends StatelessWidget {
  const _FloatSurface({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final s = context.colorScheme;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: DashboardColors.of(context).card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: s.outlineVariant.withValues(alpha: .5)),
        boxShadow: [
          BoxShadow(
            color: s.shadow.withValues(alpha: .08),
            blurRadius: 22,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _RateStrip extends ConsumerWidget {
  const _RateStrip({this.embedded = false});
  final bool embedded;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(connectionPhaseProvider.select((phase) => phase.active))) {
      return const SizedBox.shrink();
    }
    final history = ref.watch(trafficsProvider);
    final s = context.colorScheme;
    final row = Row(
      spacing: 8,
      children: [
        for (final direction in TrafficDirection.values)
          Expanded(
            child: Builder(
              builder: (context) {
                final speed = direction
                    .of(history.list.safeLast(const Traffic()))
                    .traffic;
                final color = direction == TrafficDirection.upload
                    ? s.primary
                    : const Color(0xff13ad82);
                return Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: .075),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Row(
                    spacing: 6,
                    children: [
                      GlyphIcon(direction.glyph, color: color, size: 16),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              direction.labelOf(context),
                              style: TextStyle(
                                fontSize: 12,
                                color: s.onSurfaceVariant,
                              ),
                            ),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                '${speed.value} ${speed.unit}/s',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!embedded)
                        Expanded(
                          child: SizedBox(
                            height: 32,
                            child: LineChart(
                              values: [
                                for (final t in history.list)
                                  direction.of(t).toDouble(),
                              ],
                              revision: history.revision,
                              capacity: history.maxLength,
                              minScale: 8192,
                              baselineRatio: .92,
                              color: color,
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
      ],
    );
    return embedded ? row : _FloatSurface(child: row);
  }
}

extension _PhaseStyle on ConnectionPhase {
  String statusText(BuildContext context) {
    final l = context.appLocalizations;
    return switch (this) {
      ConnectionPhase.off => l.disconnected,
      ConnectionPhase.paused => l.suspended,
      ConnectionPhase.starting => l.connecting,
      ConnectionPhase.preview => l.prismPreviewOnly,
      ConnectionPhase.local => l.prismListenerOnly,
      ConnectionPhase.listenerFailed => l.prismListenerFailed,
      ConnectionPhase.coreUnavailable => '${l.core} · ${l.disconnected}',
      ConnectionPhase.proxyFailed => l.prismProxyFailed,
      ConnectionPhase.systemProxy => '${l.connected} · ${l.systemProxy}',
      ConnectionPhase.tunnel => '${l.connected} · ${l.tun}',
    };
  }

  Color color(BuildContext context) {
    final s = context.colorScheme;
    return switch (this) {
      ConnectionPhase.systemProxy ||
      ConnectionPhase.tunnel => const Color(0xff00b887),
      ConnectionPhase.preview || ConnectionPhase.starting => s.primary,
      ConnectionPhase.paused || ConnectionPhase.local => s.tertiary,
      _ => const Color(0xffff6067),
    };
  }
}

class _ConnectionAction extends ConsumerWidget {
  const _ConnectionAction();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final phase = ref.watch(connectionPhaseProvider);
    final preview = phase == ConnectionPhase.preview;
    final l = context.appLocalizations;
    final accent = phase.color(context);
    final profile = ref.watch(currentProfileProvider);
    final started = ref.watch(isStartProvider);
    if (profile == null && !started) {
      return AddProfileMenu(
        builder: (open) => FilledButton.icon(
          onPressed: open,
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 48),
            shape: AppShape.full,
          ),
          icon: const GlyphIcon(AppGlyphs.addCircle, size: 19),
          label: Text(l.addProfile),
        ),
      );
    }
    return FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: accent,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 48),
        shape: AppShape.full,
      ),
      onPressed: preview && !started
          ? null
          : () {
              ref.read(commonActionProvider.notifier).toggleRunning();
            },
      icon: const GlyphIcon(AppGlyphs.bolt, size: 19),
      label: Text(
        started
            ? l.v2Disconnect
            : preview
            ? l.safeMode
            : l.v2Connect,
      ),
    );
  }
}

/// Use the same selectors, pinning and delay actions as the full node sheet.
class _QuickNodes extends ConsumerWidget {
  const _QuickNodes({required this.gap, required this.scale});
  final double gap;
  final double scale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groups = ref.watch(visibleGroupsStateProvider).value;
    final selected = ref
        .watch(proxiesTabControllerStateProvider)
        .currentGroupName;
    final group =
        groups.where((g) => g.name == selected).firstOrNull ??
        groups.firstOrNull;
    if (group == null || group.all.isEmpty) return const SizedBox.shrink();
    final current = ref.watch(selectedProxyNameProvider(group.name));
    final nodes = [
      ...group.all.where((node) => node.name == current),
      ...group.all.where((node) => node.name != current),
    ];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 10, bottom: 4),
          child: Row(
            children: [
              Expanded(
                child: EmojiText(
                  group.name,
                  style: AppTextStyle.headline.of(context, emphasized: true),
                ),
              ),
              TextButton.icon(
                onPressed: () => showSheet<void>(
                  context: context,
                  bottom: true,
                  builder: (_) => const ProxiesView(picker: true),
                ),
                label: Text(context.appLocalizations.v2ChooseNode),
                icon: const GlyphIcon(AppGlyphs.chevronForward, size: 16),
                iconAlignment: IconAlignment.end,
              ),
            ],
          ),
        ),
        LayoutBuilder(
          builder: (context, c) {
            final count = math.min(
              nodes.length,
              (c.maxWidth / (200 * scale)).floor().clamp(1, 5),
            );
            return SizedBox(
              height: 104 * scale,
              child: Row(
                spacing: gap,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final node in nodes.take(count))
                    Expanded(
                      child: ProxyCard(
                        key: ValueKey((group.name, node.name)),
                        groupName: group.name,
                        groupType: group.type,
                        testUrl: group.testUrl,
                        proxy: node,
                        type: ProxyCardType.standard,
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}
