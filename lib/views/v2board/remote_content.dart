import 'dart:async';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/services/v2board/controller.dart';
import 'package:fl_clash/services/v2board/models.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:material_ui/material_ui.dart';
import 'account_support.dart';
import 'account_finance.dart';
import 'account_style.dart';
import 'market.dart';
import 'store.dart';

Future<void> openPanelContent(
  BuildContext context,
  PanelController controller,
  String action,
) async {
  Widget? page;
  if (action == 'page:crisp' &&
      (controller.config?.uiEnabled('go_crisp') ?? true)) {
    page = PanelSupportPage(controller: controller);
  } else if (controller.session != null) {
    page = switch (action) {
      'page:shop' || 'page:plan' => PanelStore(controller: controller),
      'page:ticket' => PanelTicketsPage(controller: controller),
      'page:knowledge' => PanelDocumentsPage(controller: controller),
      'page:invite' => PanelInvitePage(controller: controller),
      _ => null,
    };
  }
  final uri = Uri.tryParse(action);
  if (page == null &&
      uri != null &&
      uri.scheme == 'https' &&
      uri.host.isNotEmpty &&
      uri.userInfo.isEmpty) {
    page = FnMarketView(baseUrl: action, allowUrlParameters: true);
  }
  if (page != null && context.mounted) {
    await Navigator.of(
      context,
    ).push<void>(MaterialPageRoute(builder: (_) => page!));
  }
}

class PanelRemoteHome extends StatelessWidget {
  const PanelRemoteHome({
    super.key,
    required this.controller,
    this.showNotices = true,
  });
  final PanelController controller;
  final bool showNotices;
  @override
  Widget build(BuildContext context) {
    final config = controller.config;
    if (config == null) return const SizedBox.shrink();
    final items = [
      ...config.content('home_notices'),
      ...config.content('home_banners'),
    ];
    final text = items.where((e) => e['type'] != 'image').toList();
    final images = items.where((e) => e['type'] == 'image').toList();
    final subscription = controller.subscription;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        if (subscription != null)
          CommonCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                Text(
                  subscription.planName,
                  style: AppTextStyle.headline.of(context),
                ),
                Wrap(
                  spacing: 28,
                  runSpacing: 12,
                  children: [
                    Text(
                      '${context.appLocalizations.v2TrafficRemaining}  ${((subscription.total - subscription.used).clamp(0, subscription.total > 0 ? subscription.total : 0) / 1073741824).toStringAsFixed(2)} GB',
                      style: AppTextStyle.headline.of(context),
                    ),
                    Text(
                      '${context.appLocalizations.v2TimeRemaining}  ${subscription.expired
                          ? context.appLocalizations.v2Expired
                          : subscription.expiresAt == null || subscription.expiresAt! <= 0
                          ? context.appLocalizations.v2Unlimited
                          : '${((subscription.expiresAt! - DateTime.now().millisecondsSinceEpoch ~/ 1000) / 86400).ceil().clamp(0, 999999)} ${context.appLocalizations.v2Days}'}',
                      style: AppTextStyle.headline.of(context),
                    ),
                  ],
                ),
                LinearProgressIndicator(
                  value: subscription.total > 0
                      ? (subscription.used / subscription.total).clamp(0, 1)
                      : 0,
                ),
                Text(
                  '${(subscription.used / 1073741824).toStringAsFixed(1)} / ${(subscription.total / 1073741824).toStringAsFixed(1)} GB',
                ),
              ],
            ),
          ),
        for (final item in showNotices ? text : <Json>[])
          CommonCard(
            onPressed: () => openPanelContent(
              context,
              controller,
              '${item['action'] ?? ''}',
            ),
            padding: const EdgeInsets.all(12),
            child: item['type'] == 'html'
                ? HtmlWidget(
                    '${item['content'] ?? ''}',
                    onTapUrl: (url) async {
                      await openPanelContent(context, controller, url);
                      return true;
                    },
                  )
                : _NoticeTicker(
                    text: '${item['content'] ?? ''}',
                    animate: item['type'] == 'marquee',
                  ),
          ),
        if (showNotices && text.isEmpty && config.announcement.isNotEmpty)
          CommonCard(
            padding: const EdgeInsets.all(12),
            child: _NoticeTicker(text: config.announcement),
          ),
        if (showNotices && config.homeHero == 'ads' && images.isNotEmpty)
          _BannerCarousel(items: images, controller: controller),
      ],
    );
  }
}

class _NoticeTicker extends StatefulWidget {
  const _NoticeTicker({required this.text, this.animate = true});
  final String text;
  final bool animate;
  @override
  State<_NoticeTicker> createState() => _NoticeTickerState();
}

class _NoticeTickerState extends State<_NoticeTicker> {
  final _scroll = ScrollController();
  Timer? _timer;
  bool _forward = true;
  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted ||
          !widget.animate ||
          !_scroll.hasClients ||
          MediaQuery.disableAnimationsOf(context)) {
        return;
      }
      if (_scroll.position.maxScrollExtent <= 0) return;
      unawaited(
        _scroll.animateTo(
          _forward ? _scroll.position.maxScrollExtent : 0,
          duration: const Duration(seconds: 4),
          curve: Curves.linear,
        ),
      );
      _forward = !_forward;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    controller: _scroll,
    child: Text(widget.text),
  );
}

class _BannerCarousel extends StatefulWidget {
  const _BannerCarousel({required this.items, required this.controller});
  final List<Json> items;
  final PanelController controller;
  @override
  State<_BannerCarousel> createState() => _BannerCarouselState();
}

class _BannerCarouselState extends State<_BannerCarousel> {
  final _pages = PageController();
  Timer? _timer;
  int _index = 0;
  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (!_pages.hasClients ||
          widget.items.length < 2 ||
          MediaQuery.disableAnimationsOf(context)) {
        return;
      }
      unawaited(
        _pages.animateToPage(
          (_index + 1) % widget.items.length,
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeInOut,
        ),
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final first = widget.items.first;
      final ratio =
          numberOf(first['height']).clamp(1, 1000) /
          numberOf(first['width']).clamp(1, 2000);
      return SizedBox(
        height: (constraints.maxWidth * ratio).clamp(80, 200),
        child: PageView.builder(
          controller: _pages,
          itemCount: widget.items.length,
          onPageChanged: (index) => _index = index,
          itemBuilder: (context, index) {
            final item = widget.items[index];
            return CommonCard(
              onPressed: () => openPanelContent(
                context,
                widget.controller,
                '${item['action'] ?? item['url'] ?? ''}',
              ),
              child: Image.network(
                '${item['image'] ?? ''}',
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) =>
                    const Center(child: GlyphIcon(AppGlyphs.info)),
              ),
            );
          },
        ),
      );
    },
  );
}

class PanelEcosystemPage extends StatelessWidget {
  const PanelEcosystemPage({super.key, required this.controller});
  final PanelController controller;
  @override
  Widget build(BuildContext context) {
    final data = objectOf(controller.config?.update['more_conf']);
    final banners = (data['banners'] as List? ?? []).map(objectOf).toList();
    final categories = (data['categories'] as List? ?? [])
        .map(objectOf)
        .toList();
    return PrismAccountScaffold(
      title: context.appLocalizations.v2Ecosystem,
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (banners.isNotEmpty)
            _BannerCarousel(items: banners, controller: controller),
          for (final category in categories) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Text(
                '${category['title'] ?? ''}',
                style: AppTextStyle.headline.of(context),
              ),
            ),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final raw in (category['apps'] as List? ?? []))
                  SizedBox(
                    width: 220,
                    child: CommonCard(
                      onPressed: () => openPanelContent(
                        context,
                        controller,
                        '${objectOf(raw)['url'] ?? ''}',
                      ),
                      child: ListTile(
                        leading: Image.network(
                          '${objectOf(raw)['icon'] ?? ''}',
                          width: 36,
                          height: 36,
                          errorBuilder: (_, _, _) =>
                              const GlyphIcon(AppGlyphs.link),
                        ),
                        title: Text('${objectOf(raw)['name'] ?? ''}'),
                      ),
                    ),
                  ),
              ],
            ),
          ],
          SizedBox(height: context.bottomInset),
        ],
      ),
    );
  }
}
