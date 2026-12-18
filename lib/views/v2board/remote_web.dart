import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/services/v2board/models.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

String panelStartupHtml(String content) {
  const bridge = '''<script>
const prismCall = (action,value) => window.flutter_inappwebview.callHandler('prismContent', {action,value});
window.PrismVPN = window.FnCloud = window.fnCloud = Object.freeze({
close:()=>prismCall('close'), copy:text=>prismCall('copy',String(text??'')), open:url=>prismCall('open',String(url??''))});
</script>''';
  final head = RegExp(r'<head[^>]*>', caseSensitive: false).firstMatch(content);
  if (head != null) return content.replaceRange(head.end, head.end, bridge);
  return '<!doctype html><html><head><meta name="viewport" content="width=device-width,initial-scale=1">$bridge</head><body>$content</body></html>';
}

Future<void> showPanelStartup(BuildContext context, Json script) =>
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        child: SizedBox(
          width:
              (numberOf(script['width']) > 0
                      ? numberOf(script['width']).toDouble()
                      : 620.0)
                  .clamp(1, MediaQuery.sizeOf(context).width),
          height:
              (numberOf(script['height']) > 0
                      ? numberOf(script['height']).toDouble()
                      : MediaQuery.sizeOf(context).height * .7)
                  .clamp(1, MediaQuery.sizeOf(context).height * .9),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  tooltip: context.appLocalizations.close,
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const GlyphIcon(AppGlyphs.close),
                ),
              ),
              Expanded(
                child: PanelHtmlWeb(
                  html: panelStartupHtml('${script['content']}'),
                  origin: 'https://prismvpn.local/',
                  handler: 'prismContent',
                  onMessage: (data) async {
                    switch (data['action']) {
                      case 'close':
                        if (context.mounted) Navigator.of(context).pop();
                      case 'copy':
                        await Clipboard.setData(
                          ClipboardData(text: '${data['value'] ?? ''}'),
                        );
                      case 'open':
                        final uri = Uri.tryParse('${data['value'] ?? ''}');
                        if (uri != null &&
                            uri.scheme == 'https' &&
                            uri.host.isNotEmpty &&
                            uri.userInfo.isEmpty) {
                          await launchUrl(
                            uri,
                            mode: LaunchMode.externalApplication,
                          );
                        }
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );

class PanelHtmlWeb extends StatefulWidget {
  const PanelHtmlWeb({
    super.key,
    required this.html,
    required this.origin,
    this.handler,
    this.onMessage,
    this.onLink,
  });
  final String html;
  final String origin;
  final String? handler;
  final Future<void> Function(Uri)? onLink;
  final FutureOr<void> Function(Json)? onMessage;
  @override
  State<PanelHtmlWeb> createState() => _PanelHtmlWebState();
}

class _PanelHtmlWebState extends State<PanelHtmlWeb> {
  WebViewEnvironment? _environment;
  bool _ready = false;
  bool _readerLoaded = false;
  bool _error = false;
  @override
  void initState() {
    super.initState();
    unawaited(_initialize());
  }

  Future<void> _initialize() async {
    try {
      WebViewEnvironment? environment;
      if (Platform.isWindows) {
        final directory = await getApplicationSupportDirectory();
        environment = await WebViewEnvironment.create(
          settings: WebViewEnvironmentSettings(
            userDataFolder: '${directory.path}/prism-content-webview',
          ),
        );
      }
      if (!mounted) {
        await environment?.dispose();
        return;
      }
      setState(() {
        _environment = environment;
        _ready = true;
      });
    } catch (_) {
      if (mounted) setState(() => _error = true);
    }
  }

  @override
  void dispose() {
    unawaited(_environment?.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_error || Platform.isLinux) {
      return Center(child: Text(context.appLocalizations.error));
    }
    if (!_ready) return const Center(child: CircularProgressIndicator());
    return InAppWebView(
      webViewEnvironment: _environment,
      initialData: InAppWebViewInitialData(
        data: widget.html,
        baseUrl: WebUri(widget.origin),
      ),
      initialSettings: InAppWebViewSettings(
        javaScriptEnabled: widget.handler != null,
        transparentBackground: true,
        useShouldOverrideUrlLoading: true,
        javaScriptCanOpenWindowsAutomatically: false,
        allowFileAccessFromFileURLs: false,
        allowUniversalAccessFromFileURLs: false,
        allowFileAccess: false,
        allowContentAccess: false,
      ),
      onWebViewCreated: widget.handler == null
          ? null
          : (controller) => controller.addJavaScriptHandler(
              handlerName: widget.handler!,
              callback: (arguments) async {
                if (arguments.isNotEmpty && arguments.first is Map) {
                  await widget.onMessage?.call(objectOf(arguments.first));
                }
                return null;
              },
            ),
      onLoadStop: (_, _) async {
        _readerLoaded = true;
      },
      shouldOverrideUrlLoading: (_, action) async {
        final uri = action.request.url;
        if (widget.onLink != null &&
            !_readerLoaded &&
            action.isForMainFrame &&
            action.navigationType != NavigationType.LINK_ACTIVATED &&
            action.hasGesture != true) {
          final initial = Uri.parse(widget.origin).normalizePath();
          if (uri == null ||
              uri.scheme == 'about' ||
              uri.scheme == 'data' ||
              ((uri.scheme == 'https' || uri.scheme == 'http') &&
                  uri.origin == initial.origin &&
                  (uri.path == initial.path ||
                      (initial.path.isEmpty && uri.path == '/')))) {
            return NavigationActionPolicy.ALLOW;
          }
        }
        if (widget.onLink != null &&
            uri != null &&
            uri.scheme == 'https' &&
            uri.host.isNotEmpty &&
            uri.userInfo.isEmpty &&
            (action.navigationType == NavigationType.LINK_ACTIVATED ||
                action.hasGesture == true)) {
          await widget.onLink!(uri);
        }
        return NavigationActionPolicy.CANCEL;
      },
      onPermissionRequest: (_, request) async => PermissionResponse(
        resources: request.resources,
        action: PermissionResponseAction.DENY,
      ),
      onReceivedError: (_, request, _) {
        if (request.isForMainFrame == true && mounted) {
          setState(() => _error = true);
        }
      },
    );
  }
}

class PanelCaptcha extends StatefulWidget {
  const PanelCaptcha({
    super.key,
    required this.endpoint,
    required this.onToken,
  });
  final String endpoint;
  final ValueChanged<String?> onToken;
  @override
  State<PanelCaptcha> createState() => _PanelCaptchaState();
}

class _PanelCaptchaState extends State<PanelCaptcha> {
  late final Future<List<String>> _assets;
  int _revision = 0;
  @override
  void initState() {
    super.initState();
    _assets = Future.wait(
      [
        'cap-widget-0.1.57.min.js',
        'cap-wasm-0.0.7.wasm.b64',
        'pako-inflate-2.1.0.min.js.b64',
      ].map((name) => rootBundle.loadString('assets/web/$name')),
    );
  }

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: SizedBox(
          height: 70,
          child: FutureBuilder<List<String>>(
            future: _assets,
            builder: (context, snapshot) {
              if (snapshot.hasError ||
                  !widget.endpoint.startsWith('https://')) {
                return Text(context.appLocalizations.error);
              }
              final assets = snapshot.data;
              if (assets == null) {
                return const Center(child: CircularProgressIndicator());
              }
              return PanelHtmlWeb(
                key: ValueKey('${widget.endpoint}:$_revision'),
                origin: widget.endpoint,
                handler: 'capCaptchaBridge',
                html: buildPanelCapHtml(
                  apiEndpoint: widget.endpoint,
                  locale: Localizations.localeOf(context).languageCode,
                  widgetScript: assets[0],
                  wasmBase64: assets[1].trim(),
                  pakoBase64: assets[2].trim(),
                ),
                onMessage: (data) {
                  if (data['type'] == 'solve') {
                    widget.onToken('${data['token'] ?? ''}');
                  }
                  if (['reset', 'error'].contains(data['type'])) {
                    widget.onToken(null);
                  }
                },
              );
            },
          ),
        ),
      ),
      IconButton(
        tooltip: context.appLocalizations.v2Refresh,
        onPressed: () {
          widget.onToken(null);
          setState(() => _revision++);
        },
        icon: const GlyphIcon(AppGlyphs.refresh),
      ),
    ],
  );
}

String buildPanelCapHtml({
  required String apiEndpoint,
  required String locale,
  required String widgetScript,
  required String wasmBase64,
  required String pakoBase64,
}) {
  final endpointJson = jsonEncode(apiEndpoint);
  final stringsJson = jsonEncode(_capStrings(locale));
  final wasmDataUrl = jsonEncode('data:application/wasm;base64,$wasmBase64');
  final pakoDataUrl = jsonEncode('data:text/javascript;base64,$pakoBase64');
  return '''<!doctype html>
<html>
<head>
  <meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no">
  <style>
    html,body { margin:0; width:100%; height:100%; overflow:hidden; background:transparent; }
    body { display:flex; align-items:center; justify-content:center; font-family:-apple-system,BlinkMacSystemFont,"Segoe UI",sans-serif; }
    body.cap-validation-required cap-widget {
      outline:2px solid #c62828;
      outline-offset:-2px;
      border-radius:14px;
    }
  </style>
  <script>
    window.CAP_CUSTOM_WASM_URL = $wasmDataUrl;
    window.CAP_PAKO_URL = $pakoDataUrl;
    window.CAP_DISABLE_HAPTICS = true;
    $widgetScript
  </script>
</head>
<body>
  <cap-widget id="cap-widget"></cap-widget>
  <script>
    const cap = document.getElementById('cap-widget');
    cap.setAttribute('data-cap-api-endpoint', $endpointJson);
    const strings = $stringsJson;
    Object.entries(strings).forEach(([key, value]) => cap.setAttribute(key, value));
    const pendingBridgeEvents = [];
    const flushBridgeEvents = () => {
      const bridge = window.flutter_inappwebview;
      if (!bridge) return;
      while (pendingBridgeEvents.length) {
        bridge.callHandler('capCaptchaBridge', pendingBridgeEvents.shift());
      }
    };
    const send = payload => {
      pendingBridgeEvents.push(payload);
      flushBridgeEvents();
    };
    window.addEventListener('flutterInAppWebViewPlatformReady', flushBridgeEvents);
    cap.addEventListener('solve', event => send({type:'solve', token:event.detail?.token || ''}));
    cap.addEventListener('progress', event => send({type:'progress', progress:event.detail?.progress || 0}));
    cap.addEventListener('error', event => send({type:'error', message:event.detail?.message || 'Cap error'}));
    cap.addEventListener('reset', () => send({type:'reset'}));
    customElements.whenDefined('cap-widget').then(() => send({type:'ready'}));
  </script>
</body>
</html>''';
}

Map<String, String> _capStrings(String locale) {
  return switch (locale.toLowerCase()) {
    'zh' => const {
      'data-cap-i18n-initial-state': '确认你是真人',
      'data-cap-i18n-verifying-label': '正在验证...',
      'data-cap-i18n-solved-label': '验证成功',
      'data-cap-i18n-error-label': '验证失败',
      'data-cap-i18n-troubleshooting-label': '故障排查',
      'data-cap-i18n-wasm-disabled': '启用 WASM 可显著加快验证',
      'data-cap-i18n-verify-aria-label': '点击开始人机验证',
      'data-cap-i18n-verifying-aria-label': '正在验证，请稍候',
      'data-cap-i18n-verified-aria-label': '验证成功',
      'data-cap-i18n-required-label': '请先完成人机验证',
      'data-cap-i18n-error-aria-label': '验证出现错误，请重试',
    },
    'ja' => const {
      'data-cap-i18n-initial-state': '人間であることを確認',
      'data-cap-i18n-verifying-label': '確認中...',
      'data-cap-i18n-solved-label': '確認済み',
      'data-cap-i18n-error-label': 'エラー',
      'data-cap-i18n-troubleshooting-label': 'トラブルシューティング',
      'data-cap-i18n-wasm-disabled': 'WASM を有効にすると高速になります',
      'data-cap-i18n-verify-aria-label': 'クリックして確認を開始',
      'data-cap-i18n-verifying-aria-label': '確認中です。お待ちください',
      'data-cap-i18n-verified-aria-label': '確認済み',
      'data-cap-i18n-required-label': '先に人間確認を完了してください',
      'data-cap-i18n-error-aria-label': 'エラーが発生しました。再試行してください',
    },
    'ru' => const {
      'data-cap-i18n-initial-state': 'Подтвердите, что вы человек',
      'data-cap-i18n-verifying-label': 'Проверка...',
      'data-cap-i18n-solved-label': 'Проверено',
      'data-cap-i18n-error-label': 'Ошибка',
      'data-cap-i18n-troubleshooting-label': 'Устранение неполадок',
      'data-cap-i18n-wasm-disabled': 'Включите WASM для ускорения',
      'data-cap-i18n-verify-aria-label': 'Нажмите, чтобы начать проверку',
      'data-cap-i18n-verifying-aria-label': 'Идёт проверка, подождите',
      'data-cap-i18n-verified-aria-label': 'Проверено',
      'data-cap-i18n-required-label': 'Сначала пройдите проверку',
      'data-cap-i18n-error-aria-label': 'Произошла ошибка. Повторите попытку',
    },
    _ => const {
      'data-cap-i18n-initial-state': "Verify you're human",
      'data-cap-i18n-verifying-label': 'Verifying...',
      'data-cap-i18n-solved-label': "You're human",
      'data-cap-i18n-error-label': 'Error',
      'data-cap-i18n-troubleshooting-label': 'Troubleshooting',
      'data-cap-i18n-wasm-disabled': 'Enable WASM for faster solving',
      'data-cap-i18n-verify-aria-label': "Click to verify you're a human",
      'data-cap-i18n-verifying-aria-label': 'Verifying, please wait',
      'data-cap-i18n-verified-aria-label': 'Verified',
      'data-cap-i18n-required-label': "Please verify you're human",
      'data-cap-i18n-error-aria-label': 'An error occurred, please try again',
    },
  };
}
