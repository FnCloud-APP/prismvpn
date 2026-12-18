import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/services/v2board/account_api.dart';
import 'package:fl_clash/services/v2board/controller.dart';
import 'package:fl_clash/services/v2board/models.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'account_widgets.dart';
import 'account_style.dart';
import 'common.dart';
import 'payment.dart';

class PanelWalletPage extends StatelessWidget {
  const PanelWalletPage({super.key, required this.controller});
  final PanelController controller;
  @override
  Widget build(BuildContext context) => PanelDataPage<Json>(
    controller: controller,
    title: context.appLocalizations.v2Balance,
    load: controller.userInfo,
    builder: (context, info, reload) {
      final l = context.appLocalizations;
      return PanelContent(
        children: [
          PrismAccountCard(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const PrismAccountIcon(AppGlyphs.resources),
                const SizedBox(height: 20),
                Text(l.v2Balance, style: AppTextStyle.subheadline.of(context)),
                const SizedBox(height: 12),
                Text(
                  panelMoney(numberOf(info['balance'])),
                  style: AppTextStyle.largeTitle.of(context, emphasized: true),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          PanelActionButton(
            label: l.v2Deposit,
            action: () async {
              final tradeNo = await panelPush<String>(
                context,
                PanelFormPage(
                  controller: controller,
                  title: l.v2Deposit,
                  glyph: AppGlyphs.resources,
                  hint: l.v2OrderDraftHint,
                  fields: [
                    PanelField(
                      l.v2Amount,
                      money: true,
                      validate: (value) {
                        final cents = panelAmountCents(value);
                        return cents == null || cents >= 9999999
                            ? l.v2InvalidAmount
                            : null;
                      },
                    ),
                  ],
                  submit: (values) =>
                      controller.deposit(panelAmountCents(values[0])!),
                ),
              );
              if (tradeNo != null && context.mounted) {
                await panelPush<void>(
                  context,
                  PanelPaymentPage(controller: controller, tradeNo: tradeNo),
                );
                if (context.mounted) reload();
              }
            },
          ),
        ],
      );
    },
  );
}

class PanelInvitePage extends StatefulWidget {
  const PanelInvitePage({super.key, required this.controller});
  final PanelController controller;
  @override
  State<PanelInvitePage> createState() => _PanelInvitePageState();
}

class _PanelInvitePageState extends State<PanelInvitePage> {
  int _page = 1;
  bool _records = false;
  String? _link(Json code) {
    final base = widget.controller.session?.domain;
    if (base == null) return null;
    final codeValue = '${code['code'] ?? ''}';
    return widget.controller.config?.inviteLink(codeValue, base) ??
        Uri.parse(base)
            .replace(
              fragment: '/register?code=${Uri.encodeComponent(codeValue)}',
            )
            .toString();
  }

  Future<Json> _load() async {
    final data = await widget.controller.inviteInfo();
    final config = await widget.controller.accountConfig();
    final details = await widget.controller.inviteDetails(_page);
    return {
      'invite': data,
      'config': config,
      'details': details,
      'account': await widget.controller.userInfo(),
    };
  }

  @override
  Widget build(BuildContext context) => PanelDataPage<Json>(
    key: ValueKey(_page),
    controller: widget.controller,
    title: context.appLocalizations.v2Invite,
    load: _load,
    builder: (context, data, reload) {
      final l = context.appLocalizations;
      final invite = objectOf(data['invite']);
      final config = objectOf(data['config']);
      final details = objectOf(data['details']);
      final stats = invite['stat'] is List ? invite['stat'] as List : const [];
      int stat(int index) => index < stats.length ? numberOf(stats[index]) : 0;
      final codes = panelRows(invite['codes'] ?? []);
      final rows = panelRows(details['data'] ?? []);
      final methods = config['withdraw_methods'] is List
          ? (config['withdraw_methods'] as List).whereType<String>().toList()
          : <String>[];
      return PanelContent(
        children: [
          PrismAccountCard(
            padding: const EdgeInsets.all(28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.v2Balance,
                  style: AppTextStyle.headline.of(context, emphasized: true),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _InviteBalance(
                      label: l.v2Balance,
                      value: panelMoney(
                        numberOf(objectOf(data['account'])['balance']),
                      ),
                      prominent: true,
                    ),
                    _InviteBalance(
                      label: l.v2CommissionAvailable,
                      value: panelMoney(stat(4)),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    PanelActionButton(
                      label: l.v2Transfer,
                      action: () async {
                        final result = await panelPush<bool>(
                          context,
                          PanelFormPage(
                            controller: widget.controller,
                            title: l.v2Transfer,
                            glyph: AppGlyphs.sync,
                            hint:
                                '${l.v2CommissionAvailable}: ${panelMoney(stat(4))}',
                            fields: [
                              PanelField(
                                l.v2Amount,
                                money: true,
                                validate: (value) {
                                  final amount = panelAmountCents(value);
                                  return amount == null || amount > stat(4)
                                      ? l.v2InvalidAmount
                                      : null;
                                },
                              ),
                            ],
                            submit: (values) async {
                              await widget.controller.transferCommission(
                                panelAmountCents(values[0])!,
                              );
                              return true;
                            },
                          ),
                        );
                        if (result == true && context.mounted) reload();
                      },
                    ),
                    if (numberOf(config['withdraw_close']) == 0 &&
                        methods.isNotEmpty)
                      PanelActionButton(
                        label: l.v2Withdraw,
                        secondary: true,
                        action: () async {
                          final result = await panelPush<bool>(
                            context,
                            PanelFormPage(
                              controller: widget.controller,
                              title: l.v2Withdraw,
                              glyph: AppGlyphs.resources,
                              hint: l.v2WithdrawHint,
                              fields: [
                                PanelField(
                                  l.v2WithdrawMethod,
                                  options: methods,
                                ),
                                PanelField(l.v2WithdrawAccount),
                              ],
                              submit: (values) async {
                                await widget.controller.withdrawCommission(
                                  values[0],
                                  values[1].trim(),
                                );
                                return true;
                              },
                            ),
                          );
                          if (result == true && context.mounted) {
                            reload();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(l.v2Submitted)),
                            );
                          }
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          PrismAccountMetrics(
            values: [
              (
                label: l.v2InvitedUsers,
                value: '${stat(0)}',
                glyph: AppGlyphs.account,
              ),
              (
                label: l.v2CommissionTotal,
                value: panelMoney(stat(1)),
                glyph: AppGlyphs.resources,
              ),
              (
                label: l.v2CommissionPending,
                value: panelMoney(stat(2)),
                glyph: AppGlyphs.clock,
              ),
              (
                label: l.v2CommissionRate,
                value: '${stat(3)}%',
                glyph: AppGlyphs.profiles,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: Text('${l.v2InviteCodes} (${codes.length})'),
                selected: !_records,
                onSelected: (_) => setState(() => _records = false),
              ),
              ChoiceChip(
                label: Text(l.v2CommissionRecords),
                selected: _records,
                onSelected: (_) => setState(() => _records = true),
              ),
            ],
          ),
          if (!_records) ...[
            const SizedBox(height: 24),
            Text(l.v2InviteCodes, style: AppTextStyle.headline.of(context)),
            const SizedBox(height: 12),
            for (final code in codes) ...[
              PrismAccountCard(
                spectral: true,
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 14,
                ),
                child: ListTile(
                  leading: const PrismAccountIcon(AppGlyphs.link),
                  title: SelectableText(
                    '${code['code'] ?? ''}',
                    style: AppTextStyle.title2
                        .of(context, emphasized: true)
                        .copyWith(
                          fontFamily: 'JetBrainsMono',
                          letterSpacing: 2,
                        ),
                  ),
                  subtitle: Text(panelDate(code['created_at'])),
                  trailing: Wrap(
                    children: [
                      IconButton(
                        tooltip: l.qrcode,
                        icon: const GlyphIcon(AppGlyphs.qrCode),
                        onPressed: () async {
                          final link = _link(code);
                          if (link != null) await _showInviteQr(context, link);
                        },
                      ),
                      IconButton(
                        tooltip: l.copy,
                        icon: const GlyphIcon(AppGlyphs.copy),
                        onPressed: () async {
                          final link = _link(code);
                          if (link == null) return;
                          await Clipboard.setData(ClipboardData(text: link));
                          if (context.mounted) {
                            ScaffoldMessenger.of(
                              context,
                            ).showSnackBar(SnackBar(content: Text(l.v2Copied)));
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (codes.isEmpty) Text(l.v2Empty),
            const SizedBox(height: 12),
            PanelActionButton(
              label: l.v2GenerateInvite,
              action: () async {
                await widget.controller.createInvite();
                if (context.mounted) reload();
              },
            ),
            const SizedBox(height: 24),
          ] else ...[
            Text(
              l.v2CommissionRecords,
              style: AppTextStyle.headline.of(context),
            ),
            const SizedBox(height: 12),
            for (final row in rows) ...[
              PrismAccountCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: ListTile(
                  title: Text(panelMoney(numberOf(row['get_amount']))),
                  subtitle: Text(
                    '${row['trade_no'] ?? ''}\n${panelDate(row['created_at'])}',
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            if (rows.isEmpty) Text(l.v2Empty),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: _page <= 1 ? null : () => setState(() => _page--),
                  child: Text(l.v2Previous),
                ),
                Text('$_page'),
                TextButton(
                  onPressed: details['total'] != null
                      ? (_page * 20 < numberOf(details['total'])
                            ? () => setState(() => _page++)
                            : null)
                      : (rows.length == 20
                            ? () => setState(() => _page++)
                            : null),
                  child: Text(l.v2Next),
                ),
              ],
            ),
          ],
        ],
      );
    },
  );
}

Widget panelGiftForm(BuildContext context, PanelController controller) {
  final l = context.appLocalizations;
  return PanelFormPage(
    controller: controller,
    title: l.v2Gift,
    glyph: AppGlyphs.resources,
    fields: [PanelField(l.v2GiftCode)],
    submit: (values) async {
      await controller.redeemGift(values[0].trim());
      return true;
    },
  );
}

Widget panelPasswordForm(BuildContext context, PanelController controller) {
  final l = context.appLocalizations;
  return PanelFormPage(
    controller: controller,
    title: l.v2ChangePassword,
    hint: l.v2PasswordHint,
    fields: [
      PanelField(l.v2OldPassword, secret: true),
      PanelField(
        l.v2NewPassword,
        secret: true,
        validate: (value) => value.length < 8 ? l.v2PasswordLength : null,
      ),
      PanelField(l.v2ConfirmPassword, secret: true),
    ],
    validate: (values) => values[1] != values[2] ? l.v2PasswordMismatch : null,
    submit: (values) async {
      await controller.changePassword(values[0], values[1]);
      return true;
    },
  );
}

class _InviteBalance extends StatelessWidget {
  const _InviteBalance({
    required this.label,
    required this.value,
    this.prominent = false,
  });
  final String label, value;
  final bool prominent;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = prominent ? scheme.onPrimary : scheme.onSurface;
    return Container(
      constraints: const BoxConstraints(minWidth: 165),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: ShapeDecoration(
        shape: AppShape.lg,
        color: prominent ? scheme.primary : scheme.surfaceContainerHighest,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTextStyle.footnote.of(context).copyWith(color: ink),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: AppTextStyle.title1
                .of(context, emphasized: true)
                .copyWith(color: ink),
          ),
        ],
      ),
    );
  }
}

Future<void> _showInviteQr(BuildContext context, String link) {
  final imageKey = GlobalKey();
  final l = context.appLocalizations;
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l.qrcode),
      content: SingleChildScrollView(
        child: RepaintBoundary(
          key: imageKey,
          child: QrCodeView(data: link, size: 224),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.close),
        ),
        PanelActionButton(
          label: l.save,
          action: () async {
            final boundary =
                imageKey.currentContext!.findRenderObject()
                    as RenderRepaintBoundary;
            final image = await boundary.toImage(pixelRatio: 3);
            try {
              final bytes = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              if (bytes != null) {
                await picker.saveFile(
                  'PrismVPN-invite.png',
                  bytes.buffer.asUint8List(),
                );
              }
            } finally {
              image.dispose();
            }
          },
        ),
      ],
    ),
  );
}
