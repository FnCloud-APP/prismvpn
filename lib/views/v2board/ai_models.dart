import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

const _models = {
  'GPT': ['GPT-6 Luna', 'GPT-6.1 Terra', 'GPT-6.1 Sol', 'GPT-6 Astra'],
  'Claude': [
    'Claude Haiku 5.5',
    'Claude Sonnet 5.5',
    'Claude Opus 5.5',
    'Claude Fable 5.1',
  ],
};

class PrismAiModels extends StatefulWidget {
  const PrismAiModels({super.key, required this.selected});
  final String selected;
  @override
  State<PrismAiModels> createState() => _PrismAiModelsState();
}

class _PrismAiModelsState extends State<PrismAiModels> {
  String _query = '';
  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final groups = {
      for (final group in _models.entries)
        group.key: group.value
            .where(
              (name) =>
                  name.toLowerCase().contains(_query.trim().toLowerCase()),
            )
            .toList(),
    };
    return Scaffold(
      appBar: AppBar(
        title: Text(l.v2Ai),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            tooltip: l.close,
            onPressed: () => Navigator.of(context).pop(),
            icon: const GlyphIcon(AppGlyphs.close),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          children: [
            TextField(
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: '${l.search} · Claude, GPT',
                prefixIcon: const GlyphIcon(AppGlyphs.search),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView(
                padding: EdgeInsets.only(bottom: 16 + context.bottomInset),
                children: [
                  for (final group in groups.entries)
                    if (group.value.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 20, 12, 8),
                        child: Text(
                          group.key,
                          style: AppTextStyle.subheadline
                              .of(context)
                              .copyWith(
                                color: context.colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ),
                      for (final model in group.value)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Material(
                            color: model == widget.selected
                                ? context.colorScheme.surfaceContainerHigh
                                : Colors.transparent,
                            shape: AppShape.lg,
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              leading: SvgPicture.asset(
                                'assets/images/services/${group.key == 'GPT' ? 'openai' : 'claude'}.svg',
                                width: 30,
                                height: 30,
                                colorFilter: group.key == 'GPT'
                                    ? ColorFilter.mode(
                                        context.colorScheme.onSurface,
                                        BlendMode.srcIn,
                                      )
                                    : null,
                              ),
                              title: Text(
                                model,
                                style: AppTextStyle.headline.of(context),
                              ),
                              subtitle: model == 'GPT-6 Luna'
                                  ? Text(l.defaultText)
                                  : null,
                              trailing: model == widget.selected
                                  ? const GlyphIcon(AppGlyphs.check)
                                  : null,
                              onTap: () => Navigator.of(context).pop(model),
                            ),
                          ),
                        ),
                    ],
                  if (groups.values.every((items) => items.isEmpty))
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(l.v2Empty),
                    ),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      l.v2AiPending,
                      style: AppTextStyle.footnote.of(context),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
