import 'ai_models.dart';
import 'client.dart' show PanelShopView;
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class PrismAiView extends ConsumerStatefulWidget {
  const PrismAiView({super.key});
  @override
  ConsumerState<PrismAiView> createState() => _PrismAiViewState();
}

class _PrismAiViewState extends ConsumerState<PrismAiView> {
  String _model = 'GPT-6 Luna';
  final _draft = TextEditingController();
  final _focus = FocusNode();
  @override
  void dispose() {
    _draft.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _info(String title, String content) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(content),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.appLocalizations.close),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final scheme = context.colorScheme;
    final ink = scheme.onSurface;
    final muted = scheme.onSurfaceVariant;
    final page = scheme.surface;
    final hour = DateTime.now().hour;
    final greeting = hour < 6 || hour >= 22
        ? l.v2AiNight
        : hour < 12
        ? l.v2AiMorning
        : hour < 18
        ? l.v2AiAfternoon
        : l.v2AiEvening;
    Widget suggestion(String value) => OutlinedButton(
      style: OutlinedButton.styleFrom(
        foregroundColor: muted,
        side: BorderSide(color: ink.withValues(alpha: .12)),
        shape: AppShape.full,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      ),
      onPressed: () {
        _draft.text = value;
        _focus.requestFocus();
      },
      child: Text(value, textAlign: TextAlign.center),
    );
    return Scaffold(
      backgroundColor: page,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 16, 20, 16 + context.bottomInset),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: l.v2AiHistory,
                    onPressed: () => _info(l.v2AiHistory, l.v2Empty),
                    icon: GlyphIcon(AppGlyphs.profiles, color: muted),
                  ),
                  Expanded(
                    child: Center(
                      child: TextButton(
                        style: TextButton.styleFrom(foregroundColor: ink),
                        onPressed: () async {
                          final selected = await showSheet<String>(
                            context: context,
                            builder: (_) => PrismAiModels(selected: _model),
                          );
                          if (mounted && selected != null) {
                            setState(() => _model = selected);
                          }
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                _model,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyle.headline.of(context),
                              ),
                            ),
                            const SizedBox(width: 8),
                            GlyphIcon(
                              AppGlyphs.chevronDown,
                              size: 18,
                              color: muted,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: l.v2AiNewChat,
                    onPressed: _draft.clear,
                    icon: GlyphIcon(AppGlyphs.compose, color: muted),
                  ),
                  IconButton(
                    tooltip: l.reset,
                    onPressed: () {
                      _draft.clear();
                      _focus.unfocus();
                      setState(() {});
                    },
                    icon: GlyphIcon(AppGlyphs.refresh, color: muted),
                  ),
                ],
              ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 820),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            greeting,
                            textAlign: TextAlign.center,
                            style: AppTextStyle.largeTitle
                                .of(context)
                                .copyWith(color: ink),
                          ),
                          const SizedBox(height: 38),
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              suggestion(l.v2AiExampleWrite),
                              suggestion(l.v2AiExampleExplain),
                            ],
                          ),
                          const SizedBox(height: 12),
                          suggestion(l.v2AiExampleTravel),
                          const SizedBox(height: 12),
                          suggestion(l.v2AiExampleTranslate),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1180),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        l.v2AiPending,
                        style: AppTextStyle.caption1
                            .of(context)
                            .copyWith(color: muted),
                      ),
                    ),
                    Material(
                      color: scheme.surfaceContainerLow,
                      shape: AppShape.full.copyWith(
                        side: BorderSide(color: ink.withValues(alpha: .16)),
                      ),
                      elevation: 1,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _draft,
                                focusNode: _focus,
                                minLines: 1,
                                maxLines: 3,
                                style: AppTextStyle.body
                                    .of(context)
                                    .copyWith(color: ink),
                                decoration: InputDecoration(
                                  hintText: l.v2AiWelcome,
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  isDense: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: ink,
                                foregroundColor: page,
                                shape: AppShape.full,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 18,
                                ),
                              ),
                              onPressed: () {
                                if (ref.read(isMobileViewProvider)) {
                                  BaseNavigator.push<void>(
                                    context,
                                    const PanelShopView(),
                                  );
                                } else {
                                  ref
                                      .read(currentPageLabelProvider.notifier)
                                      .toPage(PageLabel.shop);
                                }
                              },
                              child: Text(l.v2Plans),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
