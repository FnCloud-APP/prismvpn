import 'dart:math' as math;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/common/service_probe.dart' show routedOutbound;
import 'package:fl_clash/providers/outbound_ip.dart';
import 'package:fl_clash/core/core.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/prism_heading.dart';
import 'package:fl_clash/views/proxies/card.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:fl_clash/models/models.dart';
import 'widgets/profile_detail.dart';
import 'edit.dart';
import 'layout.dart';
import 'style.dart';
import 'widget_registry.dart';
import 'widgets/core_status_button.dart';
import 'package:fl_clash/views/profiles/add.dart';
import 'package:fl_clash/views/proxies/proxies.dart';
import 'package:fl_clash/views/v2board/client.dart';
import 'widgets/widgets.dart';

part 'connection_home.dart';
part 'region_points.dart';

// Narrower columns leave a pair of service cells too tight for a status, so
// the grid stacks them in one.
const _servicePairColumnMin = 290.0;

const _maxColumnWidth = 440.0;

class DashboardView extends ConsumerStatefulWidget {
  const DashboardView({super.key, this.platform});

  /// The host's platform when null.
  final SupportPlatform? platform;

  @override
  ConsumerState<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends ConsumerState<DashboardView> {
  final _scroll = ScrollController();
  final _overviewKey = GlobalKey();
  var _editing = false;
  var _advanced = false;
  final _cardKeys = <DashboardWidget, GlobalKey>{};

  void _setEditing(bool editing) {
    setState(() => _editing = editing);
    if (!editing) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_editing || !_scroll.hasClients) return;
      final end = _overviewKey.currentContext?.size?.height;
      if (end == null ||
          end - _scroll.offset < _scroll.position.viewportDimension * .55) {
        return;
      }
      _scroll.jumpTo(math.min(end, _scroll.position.maxScrollExtent));
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  GlobalKey _cardKeyOf(DashboardWidget widget) =>
      _cardKeys.putIfAbsent(widget, GlobalKey.new);

  @override
  Widget build(BuildContext context) {
    final platform = widget.platform ?? SupportPlatform.currentPlatform;
    final scale = math.max(1.0, MediaQuery.textScalerOf(context).scale(1));
    final gap = cardSpacingOf(context, ref.watch(viewModeProvider));
    return LayoutBuilder(
      builder: (context, bounds) {
        final room = bounds.biggest / scale;
        final density = DashboardDensity.of(room);
        if (density.isDesktop) _editing = false;
        return DashboardDensityScope(
          density: density,
          scale: scale,
          child: _ConnectionHome(
            platform: platform,
            scroll: _scroll,
            overviewKey: _overviewKey,
            onExpand: () {
              if (_advanced && _scroll.hasClients) _scroll.jumpTo(0);
              setState(() => _advanced = !_advanced);
            },
            onEdit: density.isDesktop ? null : () => _setEditing(!_editing),
            editing: _editing,
            details: !_advanced
                ? null
                : density.isDesktop
                ? _DesktopDetails(
                    columns: dashboardColumnsOf(room.width),
                    gap: gap,
                  )
                : _MobileDetails(
                    platform: platform,
                    gap: gap,
                    editing: _editing,
                    cardKeyOf: _cardKeyOf,
                    onDone: () => _setEditing(false),
                  ),
          ),
        );
      },
    );
  }
}

class _DesktopDetails extends StatelessWidget {
  const _DesktopDetails({required this.columns, required this.gap});

  final int columns;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final density = DashboardDensityScope.of(context);
    final compact = density.isCompact;
    final scale = DashboardDensityScope.scaleOf(context);
    final base = EdgeInsetsDirectional.fromSTEB(
      16,
      10,
      24,
      24 + context.bottomInset,
    );
    final topHeight = (compact ? 176 : 208) * scale;

    final middleHeight = (compact ? 152 : 176) * scale;
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final room =
            constraints.crossAxisExtent - base.horizontal - gap * (columns - 1);
        final column = math.min(room / columns, _maxColumnWidth * scale);
        final inset = (room - column * columns) / 2;
        final padding = base.copyWith(
          start: base.start + inset,
          end: base.end + inset,
        );
        double span(int columns) => column * columns + gap * (columns - 1);
        Widget row(List<(int, Widget)> cards) => Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: gap,
          children: [
            for (final (columns, card) in cards)
              SizedBox(
                width: span(columns),
                child: RepaintBoundary(child: card),
              ),
          ],
        );
        Widget sized(double height, Widget child) =>
            SizedBox(height: height, child: child);
        final wide = columns == 4;
        final rates = sized(
          topHeight,
          row([
            for (final direction in TrafficDirection.values)
              (wide ? 2 : 1, SpeedCard(direction: direction)),
          ]),
        );
        final details = [
          if (wide)
            sized(
              middleHeight,
              row([
                (1, const IntranetIpCard()),
                (1, const ProfilesCard()),
                (
                  2,
                  ServiceStatusCard(
                    columns: column >= _servicePairColumnMin * scale ? 2 : 1,
                  ),
                ),
              ]),
            )
          else ...[
            sized(
              middleHeight,
              row(const [(1, IntranetIpCard()), (1, ProfilesCard())]),
            ),
            sized(middleHeight, const ServiceStatusCard()),
          ],
        ];
        return SliverPadding(
          padding: padding,
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: gap,
              children: [
                _QuickNodes(gap: gap, scale: scale),
                rates,
                ...details,
                const PanelHomeContent(remoteOnly: true),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MobileDetails extends ConsumerWidget {
  const _MobileDetails({
    required this.platform,
    required this.gap,
    required this.editing,
    required this.cardKeyOf,
    required this.onDone,
  });

  final SupportPlatform platform;
  final double gap;
  final bool editing;
  final GlobalKey Function(DashboardWidget widget) cardKeyOf;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(
      dashboardStateProvider.select((state) => state.dashboardWidgets),
    );
    const top = 10.0;
    final bottom = 16 + context.bottomInset;
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final side = dashboardMobileSideOf(constraints.crossAxisExtent);
        final widgets = [
          for (final widget in saved)
            if (widget.platforms.contains(platform) &&
                widget.visibleOnDashboard)
              widget,
        ];
        if (editing) {
          return DashboardEditor(
            platform: platform,
            widgets: widgets,
            cardKeyOf: cardKeyOf,
            padding: EdgeInsets.fromLTRB(side, top, side, bottom),
            gap: gap,
            onDone: onDone,
          );
        }
        return SliverPadding(
          padding: EdgeInsets.fromLTRB(side, top, side, bottom),
          // A lazy list estimates the cards it has not laid out from the
          // ones it has; cards this uneven move the scroll end as it goes.
          sliver: SliverToBoxAdapter(
            child: Column(
              spacing: gap,
              children: [
                for (final widget in widgets)
                  RepaintBoundary(key: cardKeyOf(widget), child: widget.card),
                const PanelHomeContent(remoteOnly: true),
              ],
            ),
          ),
        );
      },
    );
  }
}
