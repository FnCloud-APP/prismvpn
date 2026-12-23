import 'account_style.dart';
import 'package:fl_clash/ui/ui.dart';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fl_clash/services/v2board/controller.dart';
import 'package:fl_clash/services/v2board/models.dart';
import 'common.dart';

class PanelBenefitsPage extends StatefulWidget {
  const PanelBenefitsPage({super.key, required this.controller});
  final PanelController controller;
  @override
  State<PanelBenefitsPage> createState() => _PanelBenefitsPageState();
}

class _PanelBenefitsPageState extends State<PanelBenefitsPage> {
  Json status = {}, info = {}, coupons = {}, records = {};
  bool busy = false;
  Object? error;
  int couponPage = 1, recordPage = 1;
  late final identity = widget.controller.session;
  bool get active => mounted && identical(identity, widget.controller.session);
  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> run(Future<void> Function() action) async {
    if (busy || !active) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } catch (e) {
      if (active) setState(() => error = e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> load() async {
    final c = widget.controller;
    final data = await Future.wait([
      c.benefitsStatus(),
      c.userInfo(),
      c.publicCoupons(couponPage),
      c.planRecords(recordPage),
    ]);
    if (active) {
      setState(() {
        status = data[0];
        info = data[1];
        coupons = data[2];
        records = data[3];
      });
    }
  }

  Future<void> reload() => run(load);
  Future<void> checkin() => run(() async {
    final result = await widget.controller.claimCheckin();
    if (!mounted || !active) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result['already_claimed'] == true
              ? '今日已签到'
              : '签到成功，获得 ${numberOf(result['reward_bytes']) / 1048576} MB',
        ),
      ),
    );
    await widget.controller.refresh();
    await load();
  });
  Future<void> renew() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('提前续期'),
        content: const Text('提前续期会扣减剩余套餐天数，并重置本期流量。是否继续？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('确认续期'),
          ),
        ],
      ),
    );
    if (confirmed == true && active) {
      await run(() async {
        await widget.controller.renewPeriod();
        await widget.controller.refresh();
        await load();
      });
    }
  }

  String stateText(dynamic value) {
    try {
      final data = value is String ? jsonDecode(value) : value;
      return const JsonEncoder.withIndent('  ').convert(data);
    } catch (_) {
      return '记录格式不可用';
    }
  }

  String time(dynamic value) {
    final seconds = numberOf(value);
    return seconds > 0
        ? DateTime.fromMillisecondsSinceEpoch(
            seconds * 1000,
          ).toLocal().toString().split('.').first
        : '—';
  }

  Widget pagination(Json data, int page, void Function(int) update) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      TextButton(
        onPressed: busy || page <= 1
            ? null
            : () {
                update(page - 1);
                reload();
              },
        child: const Text('上一页'),
      ),
      Text('$page / ${numberOf(data['last_page']).clamp(1, 1000000)}'),
      TextButton(
        onPressed: busy || page >= numberOf(data['last_page'])
            ? null
            : () {
                update(page + 1);
                reload();
              },
        child: const Text('下一页'),
      ),
    ],
  );
  @override
  Widget build(BuildContext context) => PrismAccountScaffold(
    title: '福利与套餐管理',
    body: !active
        ? const Center(child: Text('请重新登录'))
        : ListView(
            padding: EdgeInsets.fromLTRB(
              20,
              context.sectionsTopPadding,
              20,
              20 + context.bottomInset,
            ),
            children: [
              if (busy) const LinearProgressIndicator(),
              if (error != null) PanelErrorView(error: error!, retry: reload),
              if (status['enabled'] == true)
                Card(
                  child: ListTile(
                    title: const Text('每日签到'),
                    subtitle: Text(
                      '${status['min_mb']}–${status['max_mb']} MB · ${status['today']} · ${status['timezone']}',
                    ),
                    trailing: FilledButton(
                      onPressed: busy || status['record'] != null
                          ? null
                          : checkin,
                      child: Text(status['record'] != null ? '今日已签到' : '领取奖励'),
                    ),
                  ),
                ),
              SwitchListTile(
                title: const Text('套餐到期邮件提醒'),
                value: numberOf(info['remind_expire']) == 1,
                onChanged: busy
                    ? null
                    : (value) => run(() async {
                        await widget.controller.updateReminders(
                          expire: value,
                          traffic: numberOf(info['remind_traffic']) == 1,
                        );
                        await load();
                      }),
              ),
              SwitchListTile(
                title: const Text('流量邮件提醒'),
                value: numberOf(info['remind_traffic']) == 1,
                onChanged: busy
                    ? null
                    : (value) => run(() async {
                        await widget.controller.updateReminders(
                          expire: numberOf(info['remind_expire']) == 1,
                          traffic: value,
                        );
                        await load();
                      }),
              ),
              OutlinedButton(
                onPressed: busy ? null : renew,
                child: const Text('提前续期'),
              ),
              const SizedBox(height: 24),
              const Text('公开优惠券'),
              if ((coupons['data'] as List? ?? []).isEmpty) const Text('暂无优惠券'),
              for (final raw in coupons['data'] as List? ?? [])
                Builder(
                  builder: (context) {
                    final item = objectOf(raw);
                    return Card(
                      child: ListTile(
                        title: Text(
                          '${item['name'] ?? ''} · ${item['code'] ?? ''}',
                        ),
                        subtitle: Text(
                          '${numberOf(item['type']) == 1 ? panelMoney(numberOf(item['value'])) : '减免 ${item['value']}%'}\n有效期至 ${time(item['ended_at'])}',
                        ),
                        trailing: TextButton(
                          onPressed: () async {
                            await Clipboard.setData(
                              ClipboardData(text: '${item['code'] ?? ''}'),
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('优惠码已复制，可在订单中使用')),
                              );
                            }
                          },
                          child: const Text('复制'),
                        ),
                      ),
                    );
                  },
                ),
              pagination(coupons, couponPage, (value) => couponPage = value),
              const SizedBox(height: 24),
              const Text('套餐操作记录'),
              if ((records['data'] as List? ?? []).isEmpty)
                const Text('暂无操作记录'),
              for (final raw in records['data'] as List? ?? [])
                Builder(
                  builder: (context) {
                    final item = objectOf(raw);
                    return Card(
                      child: ExpansionTile(
                        title: Text(
                          item['type'] == 'early_renewal' ? '提前续期' : '套餐变更',
                        ),
                        subtitle: Text(
                          '${time(item['created_at'])} · 扣减 ${item['deducted_days'] ?? 0} 天',
                        ),
                        children: [
                          SelectableText(
                            '变更前\n${stateText(item['before_state'])}\n变更后\n${stateText(item['after_state'])}',
                          ),
                        ],
                      ),
                    );
                  },
                ),
              pagination(records, recordPage, (value) => recordPage = value),
            ],
          ),
  );
}

class PanelCheckinCard extends StatefulWidget {
  const PanelCheckinCard({super.key, required this.controller});
  final PanelController controller;
  @override
  State<PanelCheckinCard> createState() => _PanelCheckinCardState();
}

class _PanelCheckinCardState extends State<PanelCheckinCard> {
  Json? status;
  Object? error;
  bool busy = false;
  late final identity = widget.controller.session;
  bool get active => mounted && identical(identity, widget.controller.session);
  @override
  void initState() {
    super.initState();
    refresh();
  }

  Future<void> refresh() async {
    try {
      final value = await widget.controller.benefitsStatus();
      if (active) {
        setState(() {
          status = value;
          error = null;
        });
      }
    } catch (e) {
      if (active) setState(() => error = e);
    }
  }

  Future<void> claim() async {
    if (busy || !active) return;
    setState(() => busy = true);
    try {
      final result = await widget.controller.claimCheckin();
      if (!mounted || !active) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result['already_claimed'] == true
                ? '今日已签到'
                : '获得 ${numberOf(result['reward_bytes']) / 1048576} MB 流量',
          ),
        ),
      );
      await refresh();
      if (active) await widget.controller.refresh();
    } catch (e) {
      if (active) setState(() => error = e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (identity == null || !active || status?['enabled'] == false) {
      return const SizedBox.shrink();
    }
    if (error != null) {
      return ListTile(
        title: const Text('签到暂时不可用'),
        subtitle: Text(panelError(context, error!)),
        trailing: TextButton(
          onPressed: busy ? null : refresh,
          child: const Text('重试'),
        ),
      );
    }
    if (status == null) return const SizedBox.shrink();
    return Card(
      margin: EdgeInsets.zero,
      color: context.colorScheme.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: context.colorScheme.outlineVariant.withValues(alpha: .52),
        ),
      ),
      child: ListTile(
        leading: MediaQuery.sizeOf(context).width < 365
            ? null
            : CircleAvatar(
                radius: 17,
                backgroundColor: context.colorScheme.primary.withValues(
                  alpha: .09,
                ),
                child: Icon(
                  Icons.event_available_outlined,
                  color: context.colorScheme.primary,
                  size: 18,
                ),
              ),
        title: const Text('每日签到'),
        subtitle: Text(
          '${status!['min_mb']}–${status!['max_mb']} MB · ${status!['today']}',
        ),
        trailing: FilledButton(
          onPressed: busy || status!['record'] != null ? null : claim,
          child: Text(
            busy
                ? '领取中…'
                : status!['record'] != null
                ? '今日已签到'
                : '签到领取',
          ),
        ),
      ),
    );
  }
}
