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
  Widget build(BuildContext context) => CommonScaffold(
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
            final columns = width >= 900
                ? 4
                : width >= 650
                ? 3
                : width >= 420
                ? 2
                : 1;
            final cardWidth = (width - 24 * (columns - 1)) / columns;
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
                  Text(
                    context.appLocalizations.v2Plans,
                    style: AppTextStyle.title1.of(context, emphasized: true),
                  ),
                  if (widget.controller.session case final session?) ...[
                    const SizedBox(height: 8),
                    Text(
                      session.email,
                      style: AppTextStyle.subheadline
                          .of(context)
                          .copyWith(color: context.colorScheme.primary),
                    ),
                  ],
                  const SizedBox(height: 24),
                  Wrap(
                    alignment: WrapAlignment.center,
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
                                showCheckmark: false,
                                selectedColor: const Color(
                                  0xFF0085FF,
                                ).withValues(alpha: .18),
                                side: BorderSide(
                                  color: selected == period
                                      ? const Color(0xFF0085FF)
                                      : context.colorScheme.outlineVariant,
                                  width: selected == period ? 2 : 1.5,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                  horizontal: 10,
                                ),
                                label: SizedBox(
                                  width: 76,
                                  child: Text(
                                    panelPeriod(context, period),
                                    textAlign: TextAlign.center,
                                    style: AppTextStyle.headline
                                        .of(context)
                                        .copyWith(
                                          color: selected == period
                                              ? const Color(0xFF0085FF)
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
                                      color: const [
                                        Color(0xFF8B5CF6),
                                        Color(0xFF0DBB8A),
                                        Color(0xFF06B6D4),
                                        Color(0xFFEC4899),
                                      ][periods.indexOf(period) % 4],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  if (available.isEmpty) Text(context.appLocalizations.v2Empty),
                  Wrap(
                    spacing: 24,
                    runSpacing: 24,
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
  final ValueChanged<bool> onBusyChanged;
  final bool purchaseEnabled;
  final PanelController controller;
  const _PlanCard({
    super.key,
    required this.plan,
    this.colors,
    required this.featured,
    required this.period,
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
    const blue = Color(0xFF0085FF);
    final dark = context.colorScheme.brightness == Brightness.dark;
    final colors = widget.colors;
    final onCard = colors == null
        ? context.colorScheme.onSurface
        : colors
                      .map((color) => color.computeLuminance())
                      .reduce((a, b) => a + b) /
                  colors.length <
              .45
        ? Colors.white
        : const Color(0xFF171717);
    final accent = colors == null ? blue : onCard;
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
              gradient: colors == null
                  ? null
                  : LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: colors,
                    ),
              color: colors != null
                  ? null
                  : dark
                  ? context.colorScheme.surfaceContainer
                  : const Color(0xFFF4F3FB),
              shape: AppShape.xl.copyWith(
                side: BorderSide(
                  color: widget.featured
                      ? blue
                      : context.colorScheme.outlineVariant,
                  width: 2.5,
                ),
              ),
              shadows: [
                BoxShadow(
                  color: const Color(0xFF000000).withValues(alpha: .10),
                  offset: const Offset(0, 3),
                  blurRadius: 4,
                ),
              ],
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
                Text(
                  '${widget.plan.trafficGb} GB',
                  style: AppTextStyle.title2
                      .of(context, emphasized: true)
                      .copyWith(color: accent),
                ),
                const SizedBox(height: 4),
                Text(
                  l.v2Usage,
                  style: AppTextStyle.footnote
                      .of(context)
                      .copyWith(color: onCard.withValues(alpha: .75)),
                ),
                const SizedBox(height: 8),
                Divider(color: onCard.withValues(alpha: .18)),
                const SizedBox(height: 8),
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
                        .copyWith(
                          color: colors == null
                              ? const Color(0xFF0AA975)
                              : onCard,
                        ),
                  ),
                ],
                const SizedBox(height: 12),
                FilledButton(
                  style: FilledButton.styleFrom(
                    shape: AppShape.md,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: colors == null
                        ? const Color(0xFF7565EE)
                        : onCard,
                    foregroundColor: colors == null
                        ? Colors.white
                        : (onCard == Colors.white
                              ? const Color(0xFF171717)
                              : Colors.white),
                  ),
                  onPressed: _busy || !widget.purchaseEnabled ? null : _buy,
                  child: Text(
                    _busy ? l.loading : l.v2Buy,
                    style: AppTextStyle.headline.of(context),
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
          .copyWith(color: const Color(0xFFFFFFFF)),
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
        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: ListView.separated(
              padding: EdgeInsets.fromLTRB(
                20,
                context.sectionsTopPadding + 12,
                20,
                24 + context.bottomInset,
              ),
              itemCount: snapshot.data!.length,
              separatorBuilder: (_, _) => const SizedBox(height: 16),
              itemBuilder: (context, index) {
                final order = snapshot.data![index];
                return PrismAccountCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const PrismAccountIcon(AppGlyphs.profiles),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  order.planName,
                                  style: AppTextStyle.headline.of(context),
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
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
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
                            style: AppTextStyle.title2.of(
                              context,
                              emphasized: true,
                            ),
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
              },
            ),
          ),
        );
      },
    ),
  );
}
