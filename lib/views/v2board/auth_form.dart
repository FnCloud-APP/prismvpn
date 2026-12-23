import 'auth_surface.dart';
import 'dart:async';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/services/v2board/api.dart';
import 'package:fl_clash/services/v2board/models.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'common.dart';

class PanelAuthForm extends StatefulWidget {
  const PanelAuthForm({super.key, required this.api, required this.register});
  final PanelApi api;
  final bool register;
  @override
  State<PanelAuthForm> createState() => _PanelAuthFormState();
}

class _PanelAuthFormState extends State<PanelAuthForm> {
  final email = TextEditingController(),
      password = TextEditingController(),
      confirm = TextEditingController(),
      code = TextEditingController(),
      invite = TextEditingController();
  final form = GlobalKey<FormState>();
  Json? config;
  Object? error;
  bool busy = false, agreed = false;
  int cooldown = 0;
  Timer? timer;
  bool get needsCode =>
      !widget.register || numberOf(config?['is_email_verify']) == 1;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      error = null;
      busy = true;
    });
    try {
      final value = objectOf(await widget.api.request('guest/comm/config'));
      if (mounted) setState(() => config = value);
    } catch (e) {
      if (mounted) setState(() => error = e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    for (final c in [email, password, confirm, code, invite]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get validEmail =>
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email.text.trim());
  Future<void> send() async {
    if (busy || cooldown > 0) return;
    if (!validEmail) {
      setState(
        () => error = PanelFailure(
          'validation',
          message: context.appLocalizations.v2Email,
        ),
      );
      return;
    }
    await run(() async {
      await widget.api.request(
        'passport/comm/sendEmailVerify',
        data: {'email': email.text.trim(), 'isforget': widget.register ? 0 : 1},
      );
      if (!mounted) return;
      setState(() => cooldown = 60);
      timer?.cancel();
      timer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) {
          t.cancel();
          return;
        }
        setState(() => cooldown--);
        if (cooldown <= 0) t.cancel();
      });
    });
  }

  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } catch (e) {
      if (mounted) setState(() => error = e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> submit() async {
    if (busy || !(form.currentState?.validate() ?? false)) return;
    if (widget.register &&
        '${config?['tos_url'] ?? ''}'.isNotEmpty &&
        !agreed) {
      return;
    }
    await run(() async {
      await widget.api.request(
        widget.register ? 'passport/auth/register' : 'passport/auth/forget',
        data: {
          'email': email.text.trim(),
          'password': password.text,
          if (needsCode) 'email_code': code.text.trim(),
          if (widget.register && invite.text.trim().isNotEmpty)
            'invite_code': invite.text.trim(),
        },
      );
      if (mounted) Navigator.of(context).pop(email.text.trim());
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final title = widget.register ? l.v2CreateAccount : l.v2ForgotPassword;
    return Scaffold(
      body: SafeArea(
        child: PrismAuthSurface(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Form(
                key: form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(Icons.arrow_back, size: 16),
                        label: Text(l.back),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      title,
                      style: AppTextStyle.largeTitle.of(
                        context,
                        emphasized: true,
                      ),
                    ),
                    const SizedBox(height: 32),
                    if (busy) const LinearProgressIndicator(),
                    if (error != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                          panelError(context, error!),
                          style: TextStyle(color: context.colorScheme.error),
                        ),
                      ),
                    if (config == null)
                      TextButton(
                        onPressed: busy ? null : load,
                        child: Text(l.retry),
                      ),
                    if (config != null) ...[
                      TextFormField(
                        controller: email,
                        enabled: !busy,
                        keyboardType: TextInputType.emailAddress,
                        autocorrect: false,
                        decoration: InputDecoration(
                          labelText: l.v2Email,
                          prefixIcon: const Icon(
                            Icons.mail_outline_rounded,
                            size: 18,
                          ),
                        ),
                        validator: (_) => validEmail ? null : l.v2Email,
                      ),
                      const SizedBox(height: 16),
                      SecretTextFormField(
                        controller: password,
                        decoration: InputDecoration(
                          prefixIcon: const Icon(
                            Icons.lock_outline_rounded,
                            size: 18,
                          ),
                          labelText: l.password,
                          helperText: widget.register ? l.v2PasswordRule : null,
                        ),
                        validator: (v) => widget.register
                            ? (RegExp(
                                    r'^(?=.*[A-Za-z])(?=.*[0-9])[\x21-\x7E]{8,64}$',
                                  ).hasMatch(v ?? '')
                                  ? null
                                  : l.v2PasswordRule)
                            : ((v?.length ?? 0) >= 8 ? null : l.v2PasswordRule),
                      ),
                      const SizedBox(height: 16),
                      SecretTextFormField(
                        controller: confirm,
                        decoration: InputDecoration(
                          prefixIcon: const Icon(
                            Icons.lock_outline_rounded,
                            size: 18,
                          ),
                          labelText: l.v2ConfirmPassword,
                        ),
                        validator: (v) =>
                            v == password.text ? null : l.v2PasswordMismatch,
                      ),
                      if (needsCode) ...[
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: code,
                          decoration: InputDecoration(labelText: l.v2EmailCode),
                          validator: (v) => (v?.trim().isNotEmpty ?? false)
                              ? null
                              : l.v2EmailCode,
                        ),
                        TextButton(
                          onPressed:
                              busy ||
                                  cooldown > 0 ||
                                  numberOf(config!['is_recaptcha']) == 1
                              ? null
                              : send,
                          child: Text(
                            cooldown > 0 ? '${cooldown}s' : l.v2SendCode,
                          ),
                        ),
                      ],
                      if (widget.register) ...[
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: invite,
                          decoration: InputDecoration(
                            labelText: l.v2InviteCode,
                          ),
                          validator: (v) =>
                              numberOf(config!['is_invite_force']) == 1 &&
                                  (v?.trim().isEmpty ?? true)
                              ? l.v2InviteCode
                              : null,
                        ),
                        if ('${config!['tos_url'] ?? ''}'.isNotEmpty)
                          CheckboxListTile(
                            value: agreed,
                            onChanged: busy
                                ? null
                                : (v) => setState(() => agreed = v ?? false),
                            title: TextButton(
                              onPressed: () async {
                                final uri = Uri.tryParse(
                                  '${config!['tos_url']}',
                                );
                                if (uri != null &&
                                    ['https', 'http'].contains(uri.scheme)) {
                                  await launchUrl(
                                    uri,
                                    mode: LaunchMode.externalApplication,
                                  );
                                }
                              },
                              child: Text(l.v2AgreeTerms),
                            ),
                          ),
                      ],
                      const SizedBox(height: 24),
                      if (numberOf(config!['is_recaptcha']) == 1)
                        Column(
                          children: [
                            Text(l.v2WebCaptchaRequired),
                            TextButton(
                              onPressed: () async {
                                final uri = Uri.tryParse(
                                  '${config!['app_url'] ?? ''}',
                                );
                                if (uri != null &&
                                    uri.scheme == 'https' &&
                                    uri.host.isNotEmpty) {
                                  await launchUrl(
                                    uri.replace(
                                      fragment: widget.register
                                          ? '/register'
                                          : '/forget',
                                    ),
                                    mode: LaunchMode.externalApplication,
                                  );
                                }
                              },
                              child: Text(l.v2Official),
                            ),
                          ],
                        )
                      else
                        FilledButton(
                          onPressed:
                              busy ||
                                  (widget.register &&
                                      '${config!['tos_url'] ?? ''}'
                                          .isNotEmpty &&
                                      !agreed)
                              ? null
                              : submit,
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text(busy ? l.loading : title),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
