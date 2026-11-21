import 'dart:convert';
import 'package:fl_clash/services/v2board/config.dart';
import 'package:fl_clash/services/v2board/node_transform.dart';
import 'package:fl_clash/views/v2board/remote_web.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

void main() {
  final source = <String, dynamic>{
    'proxies': [
      {'name': '剩余流量 200 GB', 'type': 'ss'},
      {'name': '官网地址 example.com', 'type': 'ss'},
      {'name': '日本 AI 1', 'type': 'ss'},
      {'name': '日本试用', 'type': 'ss'},
      {'name': '香港 Netflix', 'type': 'ss'},
    ],
    'proxy-groups': [
      {
        'name': '主组',
        'type': 'select',
        'proxies': ['剩余流量 200 GB', '日本 AI 1'],
        'default-selected': '剩余流量 200 GB',
      },
      {
        'name': '说明',
        'type': 'select',
        'proxies': ['官网地址 example.com'],
      },
      {
        'name': 'AI',
        'type': 'select',
        'proxies': ['香港 Netflix'],
      },
    ],
    'rules': [
      'MATCH,主组',
      'DOMAIN,example.com,官网地址 example.com',
      'IP-CIDR,1.2.3.4/32,剩余流量 200 GB,no-resolve',
    ],
  };
  final config = <String, dynamic>{
    'enabled': true,
    'remove_info_nodes': true,
    'prepend_categories': true,
    'info_prefixes': ['剩余流量'],
    'hidden_patterns': ['官网地址', '[invalid'],
    'categories': [
      {
        'enabled': true,
        'name': 'AI',
        'type': 'url-test',
        'patterns': ['日本|AI'],
        'exclude_patterns': ['试用'],
        'interval': 300,
        'tolerance': 50,
      },
      {
        'enabled': true,
        'name': '没有节点',
        'type': 'select',
        'patterns': ['不存在'],
      },
      {
        'enabled': false,
        'name': '关闭',
        'patterns': ['香港'],
      },
    ],
  };
  test(
    'managed transform filters nodes and references, generates categories, leaves source intact',
    () {
      final result = transformPanelNodes(source, config);
      expect((result['proxies'] as List).length, 3);
      final groups = result['proxy-groups'] as List;
      expect(groups.first['name'], 'AI');
      expect(groups.first['proxies'], ['日本 AI 1']);
      expect(groups.first['interval'], 300);
      expect(groups.first['tolerance'], 50);
      expect(groups.length, 3);
      expect(groups[1]['proxies'], ['日本 AI 1']);
      expect(groups[1].containsKey('default-selected'), isFalse);
      expect(groups[2]['proxies'], ['DIRECT']);
      expect(result['rules'], [
        'MATCH,主组',
        'DOMAIN,example.com,DIRECT',
        'IP-CIDR,1.2.3.4/32,DIRECT,no-resolve',
      ]);
      expect((source['proxies'] as List).length, 5);
      expect(transformPanelNodes(result, config), result);
    },
  );
  test('disabled transform and category ordering', () {
    expect(
      identical(transformPanelNodes(source, {'enabled': false}), source),
      isTrue,
    );
    final result = transformPanelNodes(source, {
      ...config,
      'prepend_categories': false,
    });
    expect((result['proxy-groups'] as List).last['name'], 'AI');
  });
  test('no-match category preserves original group and references', () {
    final result = transformPanelNodes(source, {
      ...config,
      'categories': [
        {
          'name': 'AI',
          'patterns': ['不存在'],
        },
      ],
    });
    expect((result['proxy-groups'] as List).last['name'], 'AI');
  });
  test('YAML pipeline produces parseable config', () {
    final output = transformPanelYaml((jsonEncode(source), config));
    expect((loadYaml(output)['proxies'] as List).length, 3);
  });
  test('platform filters and startup flags', () {
    final cfg = PanelConfig.parse(
      jsonEncode({
        'domain': ['https://example.com'],
        'home_notices': [
          {'platform': 'mobile', 'content': 'mobile'},
          {'platform': 'desktop', 'content': 'desktop'},
          {'platform': 'macos', 'content': 'mac'},
          {'platform': 'all', 'content': 'all'},
        ],
        'startup_script': {
          'enabled': false,
          'platform': 'all',
          'content': '<b>Hello</b>',
        },
        'ui_control': {'home_hero': 'none', 'cap_captcha': false},
      }),
    );
    expect(
      cfg.content('home_notices', platform: 'macos').map((e) => e['content']),
      ['desktop', 'mac', 'all'],
    );
    expect(
      cfg.content('home_notices', platform: 'android').map((e) => e['content']),
      ['mobile', 'all'],
    );
    expect(cfg.startupScript, isNull);
    expect(cfg.homeHero, 'none');
    expect(cfg.uiEnabled('cap_captcha'), isFalse);
    final enabled = PanelConfig.parse(
      jsonEncode({
        ...cfg.toJson(),
        'startup_script': {
          'enabled': true,
          'platform': 'all',
          'revision': 'r2',
          'content': '<b>Hello</b>',
        },
      }),
    );
    expect(enabled.startupScript?['revision'], 'r2');
  });
  test('startup HTML keeps full HTML and provides compatibility bridge', () {
    final html = panelStartupHtml(
      '<html><head><title>A</title></head><body>B</body></html>',
    );
    expect(html, contains('window.PrismVPN = window.FnCloud'));
    expect(html, contains('<title>A</title>'));
    expect(html, isNot(contains('Process.run')));
  });
}
