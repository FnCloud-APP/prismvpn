import 'dart:convert';
import 'package:fl_clash/services/v2board/config.dart';
import 'package:fl_clash/services/v2board/document.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('OSS configuration survives cache and exposes supported options', () {
    final source = <String, dynamic>{
      'domain': ['http://64.90.6.56:7908', 'http://70.39.203.230:8164'],
      'api_path': 'api/v1',
      'revision': 1789099911848,
      'invite_url': 'https://v.fnyun.us',
      'ui_control': {'go_traffic': false, 'go_gift_card': true},
      'shopCardColor': [
        ['#0C1B45', '#1E3C8C', '#3C74DC'],
      ],
      'node_transform': {'enabled': true},
      'startup_script': {'enabled': false},
      'home_notices': [
        {'platform': 'all', 'type': 'marquee', 'content': '欢迎'},
      ],
      'more_conf': {
        'categories': [
          {
            'apps': [
              {'name': 'FnShop账号商城', 'url': 'https://shop.fnyun.us'},
            ],
          },
        ],
      },
    };
    final config = PanelConfig.parse(jsonEncode(source));
    expect(config.toJson(), source);
    expect(PanelConfig.parse(jsonEncode(config.toJson())).toJson(), source);
    expect(config.uiEnabled('go_traffic'), isFalse);
    expect(config.shopUrl, 'https://shop.fnyun.us');
    expect(config.shopCardColors.single, [0xFF0C1B45, 0xFF1E3C8C, 0xFF3C74DC]);
    expect(
      config.inviteLink('ABC', config.domains.first),
      'https://v.fnyun.us#/register?code=ABC',
    );
  });
  test(
    'fresh OSS without revision replaces an older cached endpoint',
    () async {
      final storage = _MemoryStorage(
        jsonEncode({
          'domain': ['http://64.90.6.56:6028'],
          'revision': 1789099911848,
        }),
      );
      final loader = OssPanelConfigLoader(
        storage,
        fetch: (_) async => jsonEncode({
          'domain': ['http://149.88.87.49:6028'],
          'api_path': 'api/v1',
        }),
      );
      expect((await loader.load()).domains, ['http://149.88.87.49:6028']);
      expect(PanelConfig.parse(storage.value!).domains, [
        'http://149.88.87.49:6028',
      ]);
    },
  );

  test('unavailable OSS retains cached endpoint', () async {
    final storage = _MemoryStorage(
      jsonEncode({
        'domain': ['https://panel.example'],
      }),
    );
    final loader = OssPanelConfigLoader(
      storage,
      fetch: (_) async => throw Exception('offline'),
    );
    expect((await loader.load()).domains, ['https://panel.example']);
  });

  test('Markdown with embedded HTML and explicit HTML render correctly', () {
    final markdown = panelDocumentHtml({
      'body': '# 标题\n\n**连接** <span>VPN</span>',
    });
    expect(markdown, contains('<h1>标题</h1>'));
    expect(markdown, contains('<strong>连接</strong>'));
    expect(markdown, contains('<span>VPN</span>'));
    const html = '<h1>标题</h1><table><tr><td>内容</td></tr></table>';
    expect(panelDocumentHtml({'body': html, 'format': 'html'}), html);
  });
}

class _MemoryStorage implements PanelStorage {
  _MemoryStorage(this.value);
  String? value;
  @override
  Future<String?> read(String key) async => value;
  @override
  Future<void> write(String key, String? value) async {
    this.value = value;
  }
}
