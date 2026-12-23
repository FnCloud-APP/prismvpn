import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/services/v2board/controller.dart';
import 'package:fl_clash/services/v2board/models.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:material_ui/material_ui.dart';

import 'common.dart';
import 'account_style.dart';
import 'payment.dart';
import 'nodes.dart';

class PanelStore extends StatefulWidget {
  final PanelController controller;
  const PanelStore({super.key, required this.controller});
  @override
  State<PanelStore> createState() => _PanelStoreState();
}

class _PanelStoreState extends State<PanelStore> {
  late Future<List<PanelPlan>> _plans;
  String? _selectedPeriod;
  bool _purchasing = false;

  void _purchaseChanged(bool value) {
    if (mounted) setState(() => _purchasing = value);
  }

  @override
  void initState() {
    super.initState();
    _plans = widget.controller.plans();
  }

  void _reload() => setState(() {
    _plans = widget.controller.plans();
  });
  @override
  Widget build(BuildContext context) => PrismAccountScaffold(
    title: context.appLocalizations.v2Store,
    primaryAction: IconButtonData(
      glyph: AppGlyphs.refresh,
      tooltip: context.appLocalizations.v2Refresh,
      onPressed: _purchasing ? null : _reload,
    ),
    iconActions: [
      IconButtonData(
        glyph: AppGlyphs.profiles,
        tooltip: context.appLocalizations.v2Orders,
        onPressed: () => Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => PanelOrders(controller: widget.controller),
          ),
        ),
      ),
    ],
    body: FutureBuilder<List<PanelPlan>>(
      future: _plans,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return PanelErrorView(error: snapshot.error!, retry: _reload);
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final plans = snapshot.data!;
        final palettes =
            widget.controller.config?.shopCardColors ?? const <List<int>>[];
        if (plans.isEmpty) {
          return Center(child: Text(context.appLocalizations.v2Empty));
        }
        final periods = PanelPlan.periods
            .where(
              (period) => plans.any((plan) => plan.prices.containsKey(period)),
            )
            .toList();
        final selected = periods.contains(_selectedPeriod)
            ? _selectedPeriod
            : periods.firstOrNull;
        final available = plans
            .where((plan) => plan.prices.containsKey(selected))
            .toList();
        return LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth - 32;
            final columns = width >= 850
                ? 3
                : width >= 550
                ? 2
                : 1;
            final cardWidth = (width - 16 * (columns - 1)) / columns;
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
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.appLocalizations.v2Plans,
                          style: AppTextStyle.headline.of(
                            context,
                            emphasized: true,
                          ),
                        ),
                      ),
                      if (widget.controller.session case final session?)
                        Flexible(
                          child: Text(
                            session.email,
                            overflow: TextOverflow.ellipsis,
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
                  Wrap(
                    alignment: WrapAlignment.start,
                    spacing: 8,
                    runSpacing: 12,
                    children: [
                      for (final period in periods)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Stack(
                            clipBehavior: Clip.none,
                            alignment: Alignment.topCenter,
                            children: [
                              ChoiceChip(
                                shape: const StadiumBorder(),
                                showCheckmark: false,
                                selectedColor: context.colorScheme.primary,
                                side: BorderSide(
                                  color: selected == period
                                      ? context.colorScheme.primary
                                      : context.colorScheme.outlineVariant,
                                  width: 1,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 2,
                                  horizontal: 4,
                                ),
                                label: SizedBox(
                                  width: 76,
                                  child: Text(
                                    panelPeriod(context, period),
                                    textAlign: TextAlign.center,
                                    style: AppTextStyle.subheadline
                                        .of(context, emphasized: true)
                                        .copyWith(
                                          color: selected == period
                                              ? context.colorScheme.onPrimary
                                              : context.colorScheme.onSurface,
                                        ),
                                  ),
                                ),
                                selected: selected == period,
                                onSelected: _purchasing
                                    ? null
                                    : (_) => setState(
                                        () => _selectedPeriod = period,
                                      ),
                              ),
                              if (_maxSaving(plans, period) case final saving?
                                  when saving > 0)
                                Positioned(
                                  top: -10,
                                  child: IgnorePointer(
                                    child: _StoreBadge(
                                      label:
                                          '${context.appLocalizations.v2SavingUpTo} $saving%',
                                      color: context.colorScheme.primary,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (available.isEmpty) Text(context.appLocalizations.v2Empty),
                  Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    children: [
                      for (final plan in available)
                        SizedBox(
                          width: cardWidth,
                          child: _PlanCard(
                            key: ValueKey('${plan.id}-$selected'),
                            plan: plan,
                            colors: palettes.isEmpty
                                ? null
                                : palettes[plans.indexOf(plan) %
                                          palettes.length]
                                      .map(Color.new)
                                      .toList(),
                            featured:
                                available.length > 1 &&
                                plan.id == available[1].id,
                            period: selected!,
                            onPeriodChanged: (period) =>
                                setState(() => _selectedPeriod = period),
                            controller: widget.controller,
                            onBusyChanged: _purchaseChanged,
                            purchaseEnabled: !_purchasing,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 32),
                  const ShopNodes(),
                ],
              ),
            );
          },
        );
      },
    ),
  );
}

class _PlanCard extends StatefulWidget {
  final PanelPlan plan;
  final List<Color>? colors;
  final bool featured;
  final String period;
  final ValueChanged<String> onPeriodChanged;
  final ValueChanged<bool> onBusyChanged;
  final bool purchaseEnabled;
  final PanelController controller;
  const _PlanCard({
    super.key,
    required this.plan,
    this.colors,
    required this.featured,
    required this.period,
    required this.onPeriodChanged,
    required this.onBusyChanged,
    required this.purchaseEnabled,
    required this.controller,
  });
  @override
  State<_PlanCard> createState() => _PlanCardState();
}

class _PlanCardState extends State<_PlanCard> {
  bool _busy = false;
  Object? _error;

  Future<void> _buy() async {
    if (_busy || !widget.purchaseEnabled || widget.period.isEmpty) return;
    widget.onBusyChanged(true);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => PanelPaymentPage(
            controller: widget.controller,
            plan: widget.plan,
            period: widget.period,
          ),
        ),
      );
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _busy = false);
      widget.onBusyChanged(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final blue = context.colorScheme.primary;
    final colors = widget.colors;
    final onCard = context.colorScheme.onSurface;
    final accent = blue;
    final surface = context.colorScheme.surface;
    final tones = colors != null && colors.length >= 2 ? colors : [blue, blue];
    final months = _months(widget.period);
    final saving = _maxSaving([widget.plan], widget.period) ?? 0;
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: ShapeDecoration(
              gradient: RadialGradient(
                center: const Alignment(.88, -.42),
                radius: .92,
                colors: [
                  for (final tone in tones)
                    Color.alphaBlend(
                      tone.withValues(alpha: widget.featured ? .15 : .045),
                      surface,
                    ),
                  surface,
                ],
              ),
              shape: AppShape.all(22).copyWith(
                side: BorderSide(
                  color: widget.featured
                      ? blue.withValues(alpha: .42)
                      : context.colorScheme.outlineVariant.withValues(
                          alpha: .6,
                        ),
                ),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 48 * MediaQuery.textScalerOf(context).scale(1),
                  child: Text(
                    widget.plan.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyle.headline
                        .of(context, emphasized: true)
                        .copyWith(color: onCard),
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        panelMoney(widget.plan.prices[widget.period]!),
                        style: AppTextStyle.largeTitle
                            .of(context, emphasized: true)
                            .copyWith(color: onCard),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '/ ${panelPeriod(context, widget.period)}',
                        style: AppTextStyle.footnote
                            .of(context)
                            .copyWith(color: onCard.withValues(alpha: .75)),
                      ),
                    ],
                  ),
                ),
                if (widget.plan.prices.length > 1) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final period in PanelPlan.periods)
                        if (widget.plan.prices[period] case final price?)
                          TextButton(
                            onPressed: widget.purchaseEnabled && !_busy
                                ? () => widget.onPeriodChanged(period)
                                : null,
                            style: TextButton.styleFrom(
                              backgroundColor: period == widget.period
                                  ? blue
                                  : context.colorScheme.surface,
                              foregroundColor: period == widget.period
                                  ? context.colorScheme.onPrimary
                                  : onCard,
                              side: BorderSide(
                                color: onCard.withValues(alpha: .09),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              minimumSize: const Size(0, 34),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: const StadiumBorder(),
                            ),
                            child: Text(
                              '${panelPeriod(context, period)} ${panelMoney(price)}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                    ],
                  ),
                ],
                if (months != null && months > 1) ...[
                  const SizedBox(height: 6),
                  Text(
                    '${l.v2MonthlyAverage} ${panelMoney((widget.plan.prices[widget.period]! / months).round())}',
                    style: AppTextStyle.caption1
                        .of(context, emphasized: true)
                        .copyWith(color: accent),
                  ),
                  Text(
                    saving > 0 ? '${l.v2Saving} $saving%' : '',
                    style: AppTextStyle.caption1
                        .of(context)
                        .copyWith(color: accent),
                  ),
                ],
                const SizedBox(height: 14),
                Divider(color: onCard.withValues(alpha: .1)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    GlyphIcon(AppGlyphs.checkCircle, size: 16, color: accent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${l.totalTraffic} · ${widget.plan.trafficGb} GB',
                        style: AppTextStyle.subheadline.of(context),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                FilledButton.icon(
                  icon: const GlyphIcon(AppGlyphs.resources, size: 17),
                  style: FilledButton.styleFrom(
                    shape: AppShape.full,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: blue,
                    foregroundColor: context.colorScheme.onPrimary,
                  ),
                  onPressed: _busy || !widget.purchaseEnabled ? null : _buy,
                  label: Text(
                    _busy ? l.loading : l.v2Buy,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      panelError(context, _error!),
                      style: TextStyle(color: context.colorScheme.error),
                    ),
                  ),
              ],
            ),
          ),
          if (widget.featured)
            Positioned(
              top: -14,
              child: _StoreBadge(label: l.recommendedIcons, color: blue),
            ),
        ],
      ),
    );
  }
}

class _StoreBadge extends StatelessWidget {
  const _StoreBadge({required this.label, required this.color});
  final String label;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: ShapeDecoration(color: color, shape: AppShape.full),
    child: Text(
      label,
      style: AppTextStyle.caption1
          .of(context, emphasized: true)
          .copyWith(color: context.colorScheme.onPrimary),
    ),
  );
}

int? _maxSaving(List<PanelPlan> plans, String period) {
  final months = _months(period);
  if (months == null || months <= 1) return null;
  var best = 0;
  for (final plan in plans) {
    final monthly = plan.prices['month_price'];
    final price = plan.prices[period];
    if (monthly == null || monthly <= 0 || price == null) continue;
    final saving = ((1 - price / (monthly * months)) * 100).floor();
    if (saving > best) best = saving;
  }
  return best;
}

int? _months(String period) => const {
  'month_price': 1,
  'quarter_price': 3,
  'half_year_price': 6,
  'year_price': 12,
  'two_year_price': 24,
  'three_year_price': 36,
}[period];

class PanelOrders extends StatefulWidget {
  final PanelController controller;
  const PanelOrders({super.key, required this.controller});
  @override
  State<PanelOrders> createState() => _PanelOrdersState();
}

class _PanelOrdersState extends State<PanelOrders> {
  late Future<List<PanelOrder>> _orders;
  String _query = '';
  @override
  void initState() {
    super.initState();
    _orders = widget.controller.orders();
  }

  void _reload() => setState(() {
    _orders = widget.controller.orders();
  });
  @override
  Widget build(BuildContext context) => PrismAccountScaffold(
    title: context.appLocalizations.v2Orders,
    primaryAction: IconButtonData(
      glyph: AppGlyphs.refresh,
      tooltip: context.appLocalizations.v2Refresh,
      onPressed: _reload,
    ),
    body: FutureBuilder<List<PanelOrder>>(
      future: _orders,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return PanelErrorView(error: snapshot.error!, retry: _reload);
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.data!.isEmpty) {
          return Center(child: Text(context.appLocalizations.v2Empty));
        }
        final filtered = snapshot.data!.where((order) {
          return [
            order.tradeNo,
            order.planName,
            panelPeriod(context, order.period),
            panelOrderStatus(context, order.status),
            panelMoney(order.amount),
          ].any((value) => value.toLowerCase().contains(_query));
        }).toList();
        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 760 ? 2 : 1;
                return ListView.separated(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.fromLTRB(
                    20,
                    context.sectionsTopPadding + 12,
                    20,
                    24 + context.bottomInset,
                  ),
                  itemCount:
                      1 +
                      (filtered.isEmpty
                          ? 1
                          : (filtered.length / columns).ceil()),
                  separatorBuilder: (_, _) => const SizedBox(height: 16),
                  itemBuilder: (context, row) {
                    if (row == 0) {
                      return Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 380),
                          child: SearchField(
                            fill: context.colorScheme.onSurface.withValues(
                              alpha: .045,
                            ),
                            onChanged: (value) => setState(
                              () => _query = value.trim().toLowerCase(),
                            ),
                          ),
                        ),
                      );
                    }
                    if (filtered.isEmpty) {
                      return Center(
                        child: Text(context.appLocalizations.v2Empty),
                      );
                    }
                    final start = (row - 1) * columns;
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 16,
                      children: [
                        for (
                          int index = start;
                          index < start + columns;
                          index++
                        )
                          Expanded(
                            child: index < filtered.length
                                ? _orderCard(context, filtered[index])
                                : const SizedBox.shrink(),
                          ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        );
      },
    ),
  );

  Widget _orderCard(BuildContext context, PanelOrder order) {
    return PrismAccountCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.planName,
                      style: AppTextStyle.headline.of(
                        context,
                        emphasized: true,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      panelPeriod(context, order.period),
                      style: AppTextStyle.footnote.of(context),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SelectableText(
            order.tradeNo,
            style: AppTextStyle.caption1
                .of(context)
                .copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1),
          ),
          Wrap(
            spacing: 20,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                panelMoney(order.amount),
                style: AppTextStyle.title2.of(context, emphasized: true),
              ),
              PrismAccountStatus(
                panelOrderStatus(context, order.status),
                success: order.status == 3,
                pending: order.status == 0 || order.status == 1,
              ),
              OutlinedButton(
                onPressed: () async {
                  await Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => PanelPaymentPage(
                        controller: widget.controller,
                        tradeNo: order.tradeNo,
                      ),
                    ),
                  );
                  if (mounted) _reload();
                },
                child: Text(
                  order.status == 0
                      ? context.appLocalizations.v2Pay
                      : context.appLocalizations.view,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
