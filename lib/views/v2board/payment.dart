import 'package:fl_clash/ui/icons/icons.dart';
import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/services/v2board/controller.dart';
import 'package:fl_clash/services/v2board/models.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'common.dart';
import 'account_style.dart';
import 'account_widgets.dart';

class PanelPaymentPage extends StatefulWidget {
  final PanelController controller;
  final String? tradeNo;
  final PanelPlan? plan;
  final String? period;
  const PanelPaymentPage({
    super.key,
    required this.controller,
    this.tradeNo,
    this.plan,
    this.period,
  }) : assert(tradeNo != null || (plan != null && period != null));
  @override
  State<PanelPaymentPage> createState() => _PanelPaymentPageState();
}

class _PanelPaymentPageState extends State<PanelPaymentPage>
    with WidgetsBindingObserver {
  PanelOrder? _order;
  String? _tradeNo;
  final _coupon = TextEditingController();
  List<PanelPaymentMethod> _methods = [];
  PanelCheckout? _checkout;
  int? _method;
  bool _loading = true;
  bool _busy = false;
  bool _checking = false;
  Object? _error;
  String? _notice;
  Timer? _timer;
  late final PanelSession? _session;

  @override
  void initState() {
    super.initState();
    _session = widget.controller.session;
    _tradeNo = widget.tradeNo;
    WidgetsBinding.instance.addObserver(this);
    unawaited(_load());
  }

  bool get _current =>
      mounted && identical(_session, widget.controller.session);
  void _startPolling() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) => _poll());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _order?.status == 0) {
      _startPolling();
      unawaited(_poll());
    } else {
      _timer?.cancel();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _coupon.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      if (_tradeNo != null) _order = null;
    });
    try {
      if (_tradeNo == null) {
        setState(() {
          _order = PanelOrder(
            '',
            widget.plan!.name,
            widget.period!,
            widget.plan!.prices[widget.period]!,
            0,
          );
          _loading = false;
        });
        return;
      }
      final order = await widget.controller.order(_tradeNo!);
      if (!_current) return;
      final methods = order.status == 0 && order.amount > 0
          ? await widget.controller.paymentMethods()
          : <PanelPaymentMethod>[];
      if (!_current) return;
      setState(() {
        _order = order;
        _methods = methods;
        _method = methods.firstOrNull?.id;
      });
      if (order.status == 0 || order.status == 1) _startPolling();
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy || !_current) return;
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      await action();
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openPayment() async {
    final uri = Uri.tryParse(_checkout?.payload ?? '');
    if (uri == null ||
        !['https', 'http'].contains(uri.scheme) ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      throw const PanelFailure('invalidResponse');
    }
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw const PanelFailure('request');
    }
  }

  Future<void> _create() => _run(() async {
    final tradeNo = await widget.controller.createOrder(
      widget.plan!.id,
      widget.period!,
      _coupon.text,
    );
    if (!_current) return;
    _tradeNo = tradeNo;
    _checkout = null;
    await _load();
  });

  Future<void> _pay() => _run(() async {
    final result = await widget.controller.checkout(
      _tradeNo!,
      _order!.amount == 0 ? 0 : _method!,
    );
    if (!_current) return;
    setState(() => _checkout = result);
    if (result.kind == PanelCheckoutKind.url) await _openPayment();
    _startPolling();
  });

  Future<void> _poll({bool manual = false}) async {
    if (_tradeNo == null || _checking || _busy || _loading || !_current) return;
    _checking = true;
    try {
      final status = await widget.controller.orderStatus(_tradeNo!);
      if (!_current) return;
      if (status == 1 || status == 3) {
        _timer?.cancel();
        setState(() {
          _busy = true;
          _notice = context.appLocalizations.v2Provisioning;
        });
        try {
          await widget.controller.completeOrder(_tradeNo!);
          if (!_current) return;
          final order = await widget.controller.order(_tradeNo!);
          if (!_current) return;
          setState(() {
            _order = order;
            _checkout = null;
            _notice = order.period == 'deposit'
                ? context.appLocalizations.v2DepositPaid
                : context.appLocalizations.v2Paid;
            _error = null;
          });
        } finally {
          if (mounted) setState(() => _busy = false);
        }
      } else if (status == 2 || status == 4) {
        _timer?.cancel();
        await _load();
      } else if (manual) {
        setState(() => _notice = context.appLocalizations.v2Pending);
      }
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      _checking = false;
    }
  }

  Future<void> _cancel() => _run(() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.appLocalizations.cancel),
        content: Text(_tradeNo!),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.appLocalizations.v2Later),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(context.appLocalizations.confirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !_current) return;
    await widget.controller.cancelOrder(_tradeNo!);
    if (_current) {
      _timer?.cancel();
      await _load();
    }
  });

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final order = _order;
    final method = _methods.where((e) => e.id == _method).firstOrNull;
    final total = method?.total(order?.amount ?? 0) ?? order?.amount ?? 0;
    return PrismAccountScaffold(
      title: l.v2Payment,
      primaryAction: IconButtonData(
        glyph: AppGlyphs.refresh,
        tooltip: l.v2Refresh,
        onPressed: _busy ? null : _load,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : order == null
          ? PanelErrorView(
              error: _error ?? const PanelFailure('request'),
              retry: _load,
            )
          : LayoutBuilder(
              builder: (context, room) {
                final summary = PrismAccountCard(
                  spectral: true,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        spacing: 12,
                        children: [
                          const PrismAccountIcon(AppGlyphs.resources),
                          Expanded(
                            child: Text(
                              order.planName,
                              style: AppTextStyle.title1.of(
                                context,
                                emphasized: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          PrismAccountStatus(
                            panelPeriod(context, order.period),
                          ),
                          if (widget.plan case final plan?
                              when plan.trafficGb > 0)
                            PrismAccountStatus(
                              '${plan.trafficGb} GB',
                              success: true,
                            ),
                        ],
                      ),
                      if (_tradeNo != null) ...[
                        const SizedBox(height: 12),
                        SelectableText(order.tradeNo),
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: PrismAccountStatus(
                            panelOrderStatus(context, order.status),
                            success: order.status == 3,
                            pending: order.status == 0 || order.status == 1,
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                    ],
                  ),
                );
                final checkout = PrismAccountCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(l.total, style: AppTextStyle.footnote.of(context)),
                      Text(
                        panelMoney(total),
                        style: AppTextStyle.largeTitle.of(
                          context,
                          emphasized: true,
                        ),
                      ),
                      if (_tradeNo == null) ...[
                        const SizedBox(height: 20),
                        TextField(
                          controller: _coupon,
                          enabled: !_busy,
                          decoration: InputDecoration(labelText: l.v2Coupon),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          l.v2OrderDraftHint,
                          style: AppTextStyle.footnote.of(context),
                        ),
                      ],
                      if (_tradeNo == null) ...[
                        const SizedBox(height: 24),
                        FilledButton(
                          onPressed: _busy ? null : _create,
                          child: Text(_busy ? l.loading : l.v2CreateOrder),
                        ),
                      ],
                      if (_tradeNo != null &&
                          order.status == 0 &&
                          _checkout == null) ...[
                        const SizedBox(height: 24),
                        if (order.amount == 0)
                          Text(l.v2Free)
                        else if (_methods.isEmpty)
                          Text(l.v2NoMethods)
                        else
                          DropdownButtonFormField<int>(
                            initialValue: _method,
                            items: [
                              for (final method in _methods)
                                DropdownMenuItem(
                                  value: method.id,
                                  child: Text(method.name),
                                ),
                            ],
                            onChanged: _busy
                                ? null
                                : (value) => setState(() => _method = value),
                          ),
                        const SizedBox(height: 24),
                        FilledButton(
                          onPressed:
                              _busy || order.amount > 0 && _method == null
                              ? null
                              : _pay,
                          child: Text(_busy ? l.loading : l.v2Pay),
                        ),
                      ],
                      if (_checkout?.kind == PanelCheckoutKind.qr) ...[
                        const SizedBox(height: 24),
                        Center(child: QrCodeView(data: _checkout!.payload!)),
                        const SizedBox(height: 12),
                        Text(l.v2ScanPay, textAlign: TextAlign.center),
                      ],
                      if (_checkout?.kind == PanelCheckoutKind.url)
                        TextButton(
                          onPressed: _busy ? null : () => _run(_openPayment),
                          child: Text(l.v2OpenPayment),
                        ),
                      if (_tradeNo != null &&
                          (order.status == 0 || order.status == 1)) ...[
                        const SizedBox(height: 16),
                        OutlinedButton(
                          onPressed: _busy ? null : () => _poll(manual: true),
                          child: Text(l.v2CheckPayment),
                        ),
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => Navigator.of(context).pop(),
                          child: Text(l.v2Later),
                        ),
                        if (order.status == 0)
                          TextButton(
                            onPressed: _busy ? null : _cancel,
                            child: Text(l.cancel),
                          ),
                      ],
                      if (_busy) const LinearProgressIndicator(),
                      if (_notice != null)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Text(_notice!),
                        ),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Text(
                            panelError(context, _error!),
                            style: TextStyle(color: context.colorScheme.error),
                          ),
                        ),
                    ],
                  ),
                );
                return PanelContent(
                  children: [
                    if (room.maxWidth >=
                        MediaQuery.textScalerOf(context).scale(740))
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 20,
                        children: [
                          Expanded(flex: 3, child: summary),
                          Expanded(flex: 2, child: checkout),
                        ],
                      )
                    else ...[
                      summary,
                      const SizedBox(height: 16),
                      checkout,
                    ],
                  ],
                );
              },
            ),
    );
  }
}
