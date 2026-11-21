import 'auth_surface.dart';
import 'auth_form.dart';
import 'package:fl_clash/services/v2board/api.dart';
import 'benefits.dart';
import 'remote_web.dart';
import 'package:fl_clash/providers/providers.dart';
import 'remote_content.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/services/v2board/config.dart';
import 'package:fl_clash/services/v2board/controller.dart';
import 'package:fl_clash/services/v2board/vpn.dart';
import 'package:fl_clash/services/v2board/notices.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'common.dart';
import 'store.dart';
import 'launch.dart';
import 'notifications.dart';
import 'market.dart';
import 'account.dart';

class V2BoardClient extends ConsumerStatefulWidget {
  const V2BoardClient({super.key, required this.child, this.controller});

  final Widget child;
  final PanelController? controller;
  @override
  ConsumerState<V2BoardClient> createState() => _V2BoardClientState();
}

class _V2BoardClientState extends ConsumerState<V2BoardClient> {
  late final PanelController _controller;
  late final PanelNotices _notices;
  bool _busy = false;
  Object? _error;
  final _startupSeen = <String>{};
  final _popupSeen = <String>{};
  bool _celebrating = false;
  Timer? _celebrationTimer;

  @override
  void initState() {
    super.initState();
    final storage = PreferencePanelStorage();
    _controller =
        widget.controller ??
        PanelController(
          storage: storage,
          loadConfig: OssPanelConfigLoader(storage).load,
          vpn: FlClashPanelVpn(ref, config: () => _controller.config),
        );
    _controller.addListener(_changed);
    _notices = PanelNotices(_controller, storage)..addListener(_changedNotices);
    ref.listenManual(isStartProvider, (previous, next) {
      if (previous == false &&
          next &&
          (_controller.config?.uiEnabled(
                'on_celebration_on_connection',
                fallback: true,
              ) ??
              false)) {
        if (mounted) setState(() => _celebrating = true);
        _celebrationTimer?.cancel();
        _celebrationTimer = Timer(const Duration(milliseconds: 1800), () {
          if (mounted) setState(() => _celebrating = false);
        });
      }
    });
    unawaited(_run(_controller.initialize));
  }

  void _changed() {
    _notices.sessionChanged();
    final script = _controller.config?.startupScript;
    if (script != null &&
        _startupSeen.add('${script['revision']}:${script['content']}')) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final target = rootNavigatorKey.currentContext;
        if (target != null) unawaited(showPanelStartup(target, script));
      });
    }
    if (mounted) setState(() {});
  }

  void _changedNotices() {
    if (mounted) setState(() {});
    if (_notices.loading ||
        _controller.config?.uiEnabled('notice_popup', fallback: true) != true) {
      return;
    }
    final unread = _notices.items
        .where(
          (item) =>
              item.sourceKey == null &&
              !_notices.isRead(item) &&
              !_popupSeen.contains(item.readKey),
        )
        .toList();
    if (unread.isEmpty) return;
    _popupSeen.addAll(unread.map((item) => item.readKey));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final target = rootNavigatorKey.currentContext;
      if (target != null) {
        showSheet<void>(
          context: target,
          builder: (_) =>
              PanelNotifications(notices: _notices, controller: _controller),
        );
      }
    });
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _celebrationTimer?.cancel();
    _controller.removeListener(_changed);
    _notices.removeListener(_changedNotices);
    _notices.dispose();
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _PanelScope(
    state: this,
    child: PrismLaunch(
      child: Stack(
        children: [
          widget.child,
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                child: !_celebrating
                    ? const SizedBox.shrink()
                    : Center(
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(28),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              spacing: 16,
                              children: [
                                TweenAnimationBuilder<double>(
                                  tween: Tween(begin: .6, end: 1),
                                  duration: const Duration(milliseconds: 550),
                                  curve: Curves.easeOutBack,
                                  builder: (context, value, child) =>
                                      Transform.scale(
                                        scale: value,
                                        child: child,
                                      ),
                                  child: GlyphIcon(
                                    AppGlyphs.check,
                                    size: 56,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.primary,
                                  ),
                                ),
                                Text(
                                  context.appLocalizations.v2Connected,
                                  style: AppTextStyle.headline.of(context),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _PanelScope extends InheritedWidget {
  const _PanelScope({required this.state, required super.child});

  final _V2BoardClientState state;

  static _V2BoardClientState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_PanelScope>()!.state;

  @override
  bool updateShouldNotify(_PanelScope oldWidget) => true;
}

class PanelNotificationBell extends StatelessWidget {
  const PanelNotificationBell({super.key});
  @override
  Widget build(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_PanelScope>();
    if (scope == null) return const SizedBox.shrink();
    final notices = scope.state._notices;
    return IconButton(
      tooltip: context.appLocalizations.v2Notifications,
      onPressed: () => Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => PanelNotifications(
            notices: notices,
            controller: scope.state._controller,
          ),
        ),
      ),
      icon: Badge(
        isLabelVisible: notices.unread > 0,
        label: Text(notices.unread > 99 ? '99+' : '${notices.unread}'),
        child: const GlyphIcon(AppGlyphs.notification),
      ),
    );
  }
}

class PanelShopView extends StatelessWidget {
  const PanelShopView({super.key});
  @override
  Widget build(BuildContext context) {
    final state = _PanelScope.of(context);
    if (!state._controller.initialized) {
      return const PanelAccountView();
    }
    if (state._controller.session == null) {
      return CommonScaffold(
        title: context.appLocalizations.v2Store,
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            generateSection(
              items: [
                ListItem.open(
                  leading: const GlyphIcon(AppGlyphs.account),
                  title: Text(context.appLocalizations.v2Login),
                  subtitle: Text(context.appLocalizations.v2Plans),
                  widget: const PanelAccountView(),
                ),
              ],
            ),
          ],
        ),
      );
    }
    return PanelStore(
      key: ValueKey(state._controller.session),
      controller: state._controller,
    );
  }
}

class PanelMarketEntry extends StatelessWidget {
  const PanelMarketEntry({super.key});
  @override
  Widget build(BuildContext context) {
    final state = _PanelScope.of(context);
    if (!state._controller.initialized) {
      return CommonScaffold(
        title: context.appLocalizations.v2Market,
        body: state._error == null
            ? const Center(child: CircularProgressIndicator())
            : PanelErrorView(
                error: state._error!,
                retry: () => state._run(state._controller.initialize),
              ),
      );
    }
    const override = String.fromEnvironment('FNSHOP_URL');
    const fallback = 'https://shop.fnyun.us';
    final configured = state._controller.config?.shopUrl ?? '';
    final url = override.isNotEmpty
        ? override
        : configured.isNotEmpty
        ? configured
        : fallback;
    return FnMarketView(baseUrl: url);
  }
}

class PanelAccountView extends StatelessWidget {
  const PanelAccountView({super.key});

  @override
  Widget build(BuildContext context) {
    final state = _PanelScope.of(context);
    final controller = state._controller;
    final l = context.appLocalizations;
    if (!controller.initialized) {
      return CommonScaffold(
        title: l.account,
        body: state._error == null
            ? const Center(child: CircularProgressIndicator())
            : PanelErrorView(
                error: state._error!,
                retry: () => state._run(controller.initialize),
              ),
      );
    }
    if (controller.session == null) {
      return PanelLoginView(
        publicApi: controller.apiFactory(
          controller.domain ?? controller.config!.domains.first,
          controller.config!.apiPath,
          null,
        ),
        busy: state._busy,
        error: state._error,
        captchaEndpoint:
            controller.config?.uiEnabled('cap_captcha', fallback: true) == true
            ? controller.config?.link('cap_api_endpoint') ?? ''
            : null,
        onLogin: (email, password) => state._run(() async {
          await controller.login(email, password);
          await controller.refresh();
          if (controller.subscription?.usable == true) {
            await controller.sync();
          }
        }),
      );
    }
    return PrismAccountPage(
      controller: controller,
      busy: state._busy,
      error: state._error,
      run: state._run,
    );
  }
}

class PanelLoginView extends StatefulWidget {
  final PanelApi? publicApi;
  final bool busy;
  final Object? error;
  final Future<void> Function(String, String) onLogin;
  final String? captchaEndpoint;
  const PanelLoginView({
    super.key,
    required this.busy,
    this.error,
    required this.onLogin,
    this.publicApi,
    this.captchaEndpoint,
  });
  @override
  State<PanelLoginView> createState() => _PanelLoginViewState();
}

class _PanelLoginViewState extends State<PanelLoginView> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _form = GlobalKey<FormState>();
  String? _captchaToken;
  bool _captchaMissing = false;
  int _captchaAttempt = 0;
  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (widget.busy || !_form.currentState!.validate()) return;
    if (widget.captchaEndpoint != null && (_captchaToken?.isNotEmpty != true)) {
      setState(() => _captchaMissing = true);
      return;
    }
    try {
      await widget.onLogin(_email.text.trim(), _password.text);
    } finally {
      if (mounted) {
        setState(() {
          _captchaToken = null;
          _captchaAttempt++;
        });
      }
    }
  }

  Future<void> _auth(bool register) async {
    final value = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) =>
            PanelAuthForm(api: widget.publicApi!, register: register),
      ),
    );
    if (!mounted || value == null) return;
    _email.text = value;
    _password.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.appLocalizations.v2AuthCompleted)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    return Scaffold(
      appBar: AppBar(title: Text(l.account)),
      body: PrismAuthSurface(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: PrismAuthMark(),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    l.v2Login,
                    textAlign: TextAlign.left,
                    style: AppTextStyle.largeTitle.of(
                      context,
                      emphasized: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l.v2Welcome,
                    style: AppTextStyle.body
                        .of(context)
                        .copyWith(color: context.colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 32),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    autocorrect: false,
                    autofillHints: const [AutofillHints.username],
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(labelText: l.v2Email),
                    validator: (value) =>
                        value != null &&
                            RegExp(
                              r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                            ).hasMatch(value.trim())
                        ? null
                        : l.v2Email,
                  ),
                  const SizedBox(height: 16),
                  SecretTextFormField(
                    controller: _password,
                    decoration: InputDecoration(labelText: l.password),
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _submit(),
                    validator: (value) =>
                        value != null && value.isNotEmpty ? null : l.password,
                  ),
                  if (widget.captchaEndpoint != null) ...[
                    const SizedBox(height: 16),
                    PanelCaptcha(
                      key: ValueKey(_captchaAttempt),
                      endpoint: widget.captchaEndpoint!,
                      onToken: (token) {
                        if (mounted) {
                          setState(() {
                            _captchaToken = token;
                            _captchaMissing = false;
                          });
                        }
                      },
                    ),
                    if (_captchaMissing)
                      Text(
                        l.v2CaptchaRequired,
                        style: TextStyle(color: context.colorScheme.error),
                      ),
                  ],
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: widget.busy ? null : _submit,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(widget.busy ? l.loading : l.v2Login),
                    ),
                  ),
                  if (widget.publicApi != null)
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        TextButton(
                          onPressed: widget.busy ? null : () => _auth(false),
                          child: Text(l.v2ForgotPassword),
                        ),
                        TextButton(
                          onPressed: widget.busy ? null : () => _auth(true),
                          child: Text(l.v2CreateAccount),
                        ),
                      ],
                    ),
                  const SizedBox(height: 20),
                  const Divider(),
                  const Text('其他登录方式'),
                  const SizedBox(height: 12),
                  const Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      OutlinedButton(onPressed: null, child: Text('Google')),
                      OutlinedButton(onPressed: null, child: Text('GitHub')),
                      OutlinedButton(onPressed: null, child: Text('Telegram')),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text('第三方登录暂未开放'),
                  if (widget.error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Text(
                        panelError(context, widget.error!),
                        style: TextStyle(color: context.colorScheme.error),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PanelHomeContent extends StatelessWidget {
  const PanelHomeContent({super.key});
  @override
  Widget build(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_PanelScope>();
    return scope == null
        ? const SizedBox.shrink()
        : Column(
            children: [
              PanelCheckinCard(
                key: ValueKey(scope.state._controller.session),
                controller: scope.state._controller,
              ),
              PanelRemoteHome(
                controller: scope.state._controller,
                showNotices: false,
              ),
            ],
          );
  }
}
