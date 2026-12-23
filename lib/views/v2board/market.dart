import 'package:fl_clash/ui/prism_heading.dart';
import 'dart:async';
import 'dart:io';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

@visibleForTesting
Uri? parseMarketUrl(String source) {
  final url = Uri.tryParse(source.trim());
  if (url == null ||
      url.scheme != 'https' ||
      url.host.isEmpty ||
      url.userInfo.isNotEmpty ||
      url.hasQuery ||
      url.hasFragment) {
    return null;
  }
  final cleanPath = url.path
      .replaceFirst(RegExp(r'/api/v1/?$', caseSensitive: false), '')
      .replaceFirst(RegExp(r'/+$'), '');
  return url.replace(path: cleanPath);
}

@visibleForTesting
enum MarketNavigation { web, externalApp, blocked }

@visibleForTesting
MarketNavigation marketNavigation(Uri? uri) {
  if (uri == null) return MarketNavigation.blocked;
  if ((uri.scheme == 'https' && uri.host.isNotEmpty && uri.userInfo.isEmpty) ||
      uri.toString() == 'about:blank') {
    return MarketNavigation.web;
  }
  if (const {'alipays', 'alipay', 'weixin'}.contains(uri.scheme)) {
    return MarketNavigation.externalApp;
  }
  return MarketNavigation.blocked;
}

class FnMarketView extends StatefulWidget {
  const FnMarketView({
    super.key,
    required this.baseUrl,
    this.title,
    this.allowUrlParameters = false,
  });
  final String baseUrl;
  final String? title;
  final bool allowUrlParameters;
  @override
  State<FnMarketView> createState() => _FnMarketViewState();
}

class _FnMarketViewState extends State<FnMarketView> {
  InAppWebViewController? _controller;
  WebViewEnvironment? _environment;
  bool _ready = false;
  bool _loading = false;
  bool _canGoBack = false;
  bool _failed = false;
  int _generation = 0;
  Uri? get _url {
    if (!widget.allowUrlParameters) return parseMarketUrl(widget.baseUrl);
    final uri = Uri.tryParse(widget.baseUrl);
    return uri != null &&
            uri.scheme == 'https' &&
            uri.host.isNotEmpty &&
            uri.userInfo.isEmpty
        ? uri
        : null;
  }

  @override
  void initState() {
    super.initState();
    unawaited(_initialize());
  }

  @override
  void didUpdateWidget(FnMarketView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.baseUrl != widget.baseUrl) {
      _generation++;
      _controller = null;
      _ready = false;
      _failed = false;
      _canGoBack = false;
      unawaited(_initialize());
    }
  }

  Future<void> _initialize() async {
    final generation = _generation;
    if (_url == null || system.isLinux) return;
    try {
      WebViewEnvironment? environment = _environment;
      if (system.isWindows && environment == null) {
        final support = await getApplicationSupportDirectory();
        final directory = await Directory(
          path.join(support.path, 'fnshop-webview'),
        ).create(recursive: true);
        environment = await WebViewEnvironment.create(
          settings: WebViewEnvironmentSettings(userDataFolder: directory.path),
        );
      }
      if (!mounted || generation != _generation) {
        if (environment != null && !identical(environment, _environment)) {
          await environment.dispose();
        }
        return;
      }
      setState(() {
        _environment = environment;
        _ready = true;
      });
    } catch (_) {
      if (mounted && generation == _generation) setState(() => _failed = true);
    }
  }

  Future<void> _openExternal(Uri uri) async {
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        throw StateError('launch');
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.appLocalizations.v2MarketOpenError)),
        );
      }
    }
  }

  Future<NavigationActionPolicy> _navigate(NavigationAction action) async {
    if (!action.isForMainFrame) return NavigationActionPolicy.ALLOW;
    final uri = Uri.tryParse(action.request.url?.toString() ?? '');
    switch (marketNavigation(uri)) {
      case MarketNavigation.web:
        return NavigationActionPolicy.ALLOW;
      case MarketNavigation.externalApp:
        await _openExternal(uri!);
      case MarketNavigation.blocked:
        break;
    }
    return NavigationActionPolicy.CANCEL;
  }

  Future<bool> _newWindow(
    InAppWebViewController controller,
    CreateWindowAction action,
  ) async {
    final uri = Uri.tryParse(action.request.url?.toString() ?? '');
    if (uri == null) return false;
    if (uri.scheme == 'https' && uri.host.isNotEmpty && uri.userInfo.isEmpty) {
      await controller.loadUrl(
        urlRequest: URLRequest(url: WebUri(uri.toString())),
      );
    } else if (const {'alipays', 'alipay', 'weixin'}.contains(uri.scheme)) {
      await _openExternal(uri);
    }
    return false;
  }

  Future<void> _updateBack(InAppWebViewController controller) async {
    final canGoBack = await controller.canGoBack();
    if (mounted && identical(_controller, controller)) {
      setState(() => _canGoBack = canGoBack);
    }
  }

  @override
  void dispose() {
    _generation++;
    _controller = null;
    final environment = _environment;
    if (environment != null) unawaited(environment.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.appLocalizations;
    final url = _url;
    return PopScope(
      canPop: !_canGoBack,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _canGoBack) _controller?.goBack();
      },
      child: CommonScaffold(
        title: widget.title ?? strings.v2Market,
        titleWidget: PrismHeading(
          widget.title ?? strings.v2Market,
          AppGlyphs.resources,
        ),
        primaryAction: IconButtonData(
          glyph: AppGlyphs.refresh,
          tooltip: strings.v2Refresh,
          onPressed: _ready ? () => _controller?.reload() : null,
        ),
        iconActions: [
          IconButtonData(
            glyph: AppGlyphs.arrowBack,
            tooltip: strings.v2Previous,
            onPressed: _canGoBack ? () => _controller?.goBack() : null,
          ),
          IconButtonData(
            glyph: AppGlyphs.openExternal,
            tooltip: strings.v2MarketOpenBrowser,
            onPressed: url == null ? null : () => _openExternal(url),
          ),
        ],
        body: url == null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    strings.v2MarketSetup,
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : system.isLinux
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      strings.v2MarketBrowserFallback,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => _openExternal(url),
                      child: Text(strings.v2MarketOpenBrowser),
                    ),
                  ],
                ),
              )
            : _failed && !_ready
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      strings.v2MarketLoadError,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () {
                        setState(() => _failed = false);
                        unawaited(_initialize());
                      },
                      child: Text(strings.retry),
                    ),
                    TextButton(
                      onPressed: () => _openExternal(url),
                      child: Text(strings.v2MarketOpenBrowser),
                    ),
                  ],
                ),
              )
            : !_ready
            ? const Center(child: CircularProgressIndicator())
            : AppBarClearance(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    12,
                    8,
                    12,
                    context.bottomInset + 12,
                  ),
                  child: Column(
                    children: [
                      SizedBox(
                        height: 2,
                        child: _loading
                            ? const LinearProgressIndicator(minHeight: 2)
                            : null,
                      ),
                      if (_failed)
                        MaterialBanner(
                          content: Text(strings.v2MarketLoadError),
                          actions: [
                            TextButton(
                              onPressed: () => _controller?.reload(),
                              child: Text(strings.retry),
                            ),
                            TextButton(
                              onPressed: () => _openExternal(url),
                              child: Text(strings.v2MarketOpenBrowser),
                            ),
                          ],
                        ),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: InAppWebView(
                            key: ValueKey('${url.toString()}-$_generation'),
                            webViewEnvironment: _environment,
                            initialUrlRequest: URLRequest(
                              url: WebUri(url.toString()),
                            ),
                            initialSettings: InAppWebViewSettings(
                              javaScriptEnabled: true,
                              useWideViewPort: true,
                              loadWithOverviewMode: true,
                              supportZoom: true,
                              isInspectable: false,
                              useShouldOverrideUrlLoading: true,
                              supportMultipleWindows: true,
                              javaScriptCanOpenWindowsAutomatically: true,
                            ),
                            onWebViewCreated: (controller) =>
                                _controller = controller,
                            shouldOverrideUrlLoading: (_, action) =>
                                _navigate(action),
                            onCreateWindow: _newWindow,
                            onLoadStart: (_, _) {
                              if (mounted) {
                                setState(() {
                                  _loading = true;
                                  _failed = false;
                                });
                              }
                            },
                            onLoadStop: (controller, _) async {
                              if (mounted) setState(() => _loading = false);
                              await _updateBack(controller);
                            },
                            onUpdateVisitedHistory: (controller, _, _) =>
                                _updateBack(controller),
                            onReceivedError: (_, request, _) {
                              if (mounted && request.isForMainFrame != false) {
                                setState(() {
                                  _loading = false;
                                  _failed = true;
                                });
                              }
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
