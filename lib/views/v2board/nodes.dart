import 'package:fl_clash/common/common.dart';
import 'dart:async';
import 'package:fl_clash/ui/ui.dart';
import 'package:material_ui/material_ui.dart';

class ShopNodes extends StatefulWidget {
  const ShopNodes({super.key});
  @override
  State<ShopNodes> createState() => _ShopNodesState();
}

class _ShopNodesState extends State<ShopNodes> {
  bool _expanded = false;
  int _tick = 0;
  late final Timer _timer;
  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (mounted &&
          TickerMode.valuesOf(context).enabled &&
          !MediaQuery.disableAnimationsOf(context)) {
        setState(() => _tick++);
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const regions = [
      ('🇺🇸', '美国', 'USA'),
      ('🇯🇵', '日本', 'Japan'),
      ('🇹🇼', '台湾', 'Taiwan'),
      ('🇭🇰', '香港', 'Hong Kong'),
      ('🇰🇷', '韩国', 'Korea'),
      ('🇸🇬', '新加坡', 'Singapore'),
      ('🇲🇴', '澳门', 'Macao'),
      ('🇲🇾', '马来西亚', 'Malaysia'),
      ('🇹🇭', '泰国', 'Thailand'),
      ('🇮🇩', '印尼', 'Indonesia'),
      ('🇻🇳', '越南', 'Vietnam'),
      ('🇮🇳', '印度', 'India'),
      ('🇵🇭', '菲律宾', 'Philippines'),
      ('🇰🇭', '柬埔寨', 'Cambodia'),
      ('🇲🇲', '缅甸', 'Myanmar'),
      ('🇧🇩', '孟加拉国', 'Bangladesh'),
      ('🇳🇵', '尼泊尔', 'Nepal'),
      ('🇵🇰', '巴基斯坦', 'Pakistan'),
      ('🇦🇺', '澳大利亚', 'Australia'),
      ('🇳🇿', '新西兰', 'New Zealand'),
      ('🇨🇦', '加拿大', 'Canada'),
      ('🇬🇧', '英国', 'UK'),
      ('🇩🇪', '德国', 'Germany'),
      ('🇫🇷', '法国', 'France'),
      ('🇳🇱', '荷兰', 'Netherlands'),
      ('🇨🇭', '瑞士', 'Switzerland'),
      ('🇸🇪', '瑞典', 'Sweden'),
      ('🇫🇮', '芬兰', 'Finland'),
      ('🇮🇹', '意大利', 'Italy'),
      ('🇪🇸', '西班牙', 'Spain'),
      ('🇧🇷', '巴西', 'Brazil'),
      ('🇲🇽', '墨西哥', 'Mexico'),
      ('🇿🇦', '南非', 'South Africa'),
      ('🇦🇪', '阿联酋', 'UAE'),
      ('🇹🇷', '土耳其', 'Turkey'),
      ('🇮🇸', '冰岛', 'Iceland'),
      ('🇪🇪', '爱沙尼亚', 'Estonia'),
      ('🇱🇻', '拉脱维亚', 'Latvia'),
      ('🇱🇹', '立陶宛', 'Lithuania'),
      ('🇱🇺', '卢森堡', 'Luxembourg'),
      ('🇲🇹', '马耳他', 'Malta'),
      ('🇨🇾', '塞浦路斯', 'Cyprus'),
      ('🇬🇪', '格鲁吉亚', 'Georgia'),
      ('🇦🇲', '亚美尼亚', 'Armenia'),
      ('🇰🇿', '哈萨克斯坦', 'Kazakhstan'),
      ('🇺🇿', '乌兹别克斯坦', 'Uzbekistan'),
      ('🇲🇳', '蒙古', 'Mongolia'),
      ('🇧🇹', '不丹', 'Bhutan'),
      ('🇲🇺', '毛里求斯', 'Mauritius'),
      ('🇸🇨', '塞舌尔', 'Seychelles'),
      ('🇰🇪', '肯尼亚', 'Kenya'),
      ('🇲🇦', '摩洛哥', 'Morocco'),
      ('🇺🇾', '乌拉圭', 'Uruguay'),
      ('🇨🇷', '哥斯达黎加', 'Costa Rica'),
      ('🇵🇦', '巴拿马', 'Panama'),
      ('🇫🇯', '斐济', 'Fiji'),
      ('🇸🇦', '沙特阿拉伯', 'Saudi Arabia'),
      ('🇮🇱', '以色列', 'Israel'),
      ('🇮🇶', '伊拉克', 'Iraq'),
      ('🇧🇭', '巴林', 'Bahrain'),
      ('🇴🇲', '阿曼', 'Oman'),
      ('🇶🇦', '卡塔尔', 'Qatar'),
      ('🇦🇷', '阿根廷', 'Argentina'),
      ('🇨🇱', '智利', 'Chile'),
      ('🇵🇪', '秘鲁', 'Peru'),
      ('🇨🇴', '哥伦比亚', 'Colombia'),
      ('🇪🇨', '厄瓜多尔', 'Ecuador'),
      ('🇳🇴', '挪威', 'Norway'),
      ('🇵🇱', '波兰', 'Poland'),
      ('🇺🇦', '乌克兰', 'Ukraine'),
    ];
    final chinese = Localizations.localeOf(context).languageCode == 'zh';
    final rows = [
      for (var regionIndex = 0; regionIndex < regions.length; regionIndex++)
        for (var index = 1; index <= (regionIndex < 6 ? 3 : 1); index++)
          (
            regions[regionIndex].$1,
            '${chinese ? regions[regionIndex].$2 : regions[regionIndex].$3}${regionIndex < 6 ? index : ''}',
          ),
      for (var regionIndex = 0; regionIndex < 6; regionIndex++)
        for (
          var index = 4;
          index <=
              (regionIndex == 1
                  ? 12
                  : regionIndex == 5
                  ? 10
                  : 5);
          index++
        )
          (
            regions[regionIndex].$1,
            '${chinese ? regions[regionIndex].$2 : regions[regionIndex].$3}$index',
          ),
    ];
    final visible = _expanded ? rows : rows.take(30).toList();
    final strings = context.appLocalizations;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              '${strings.v2NodeStatus} · ${rows.length} · ${strings.v2NodeDemo}',
              style: AppTextStyle.headline.of(context),
            ),
            if (rows.length > 30)
              TextButton(
                onPressed: () => setState(() => _expanded = !_expanded),
                child: Text(
                  _expanded
                      ? strings.v2Collapse
                      : '${strings.more} (${rows.length})',
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          strings.v2NodeDemoHint,
          style: AppTextStyle.footnote
              .of(context)
              .copyWith(color: context.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 1000
                ? 5
                : constraints.maxWidth >= 780
                ? 4
                : constraints.maxWidth >= 580
                ? 3
                : constraints.maxWidth >= 400
                ? 2
                : 1;
            final width = (constraints.maxWidth - (columns - 1) * 10) / columns;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (var index = 0; index < visible.length; index++)
                  SizedBox(
                    width: width,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 9,
                      ),
                      decoration: ShapeDecoration(
                        color: context.colorScheme.brightness == Brightness.dark
                            ? context.colorScheme.surfaceContainer
                            : const Color(0xFFF8FAFC),
                        shape: AppShape.sm.copyWith(
                          side: BorderSide(
                            color: context.colorScheme.outlineVariant
                                .withValues(alpha: .4),
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          Text(
                            visible[index].$1,
                            style: AppTextStyle.title2.of(context),
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              visible[index].$2,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyle.footnote.of(
                                context,
                                emphasized: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Container(
                            width: 5,
                            height: 5,
                            decoration: const ShapeDecoration(
                              color: Color(0xFF9BE1BC),
                              shape: AppShape.circle,
                            ),
                          ),
                          const SizedBox(width: 4),
                          SizedBox(
                            width: 42,
                            child: Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text:
                                        '${18 + (index * 17 + _tick * 3) % 72}',
                                    style: AppTextStyle.caption1
                                        .of(context, emphasized: true)
                                        .copyWith(
                                          color:
                                              (18 +
                                                      (index * 17 + _tick * 3) %
                                                          72) >=
                                                  50
                                              ? const Color(0xFFE58A00)
                                              : const Color(0xFF00A779),
                                        ),
                                  ),
                                  TextSpan(
                                    text: 'ms',
                                    style: AppTextStyle.caption2
                                        .of(context)
                                        .copyWith(
                                          color: context
                                              .colorScheme
                                              .onSurfaceVariant,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 42,
                            child: Text(
                              '${280 + (index * 137 + _tick * 11) % 1850}M',
                              textAlign: TextAlign.right,
                              style: AppTextStyle.caption1
                                  .of(context)
                                  .copyWith(
                                    color: context.colorScheme.onSurfaceVariant,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
