import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'brand.dart';
import 'models.dart';

class PanelConfig {
  final List<String> domains;
  final String apiPath;
  final int revision;
  final String announcement;
  final Json update;
  const PanelConfig(
    this.domains, {
    this.apiPath = 'api/v1',
    this.revision = 0,
    this.announcement = '',
    this.update = const {},
  });

  factory PanelConfig.parse(String text) {
    var source = text.trim();
    if (!source.startsWith('{') && !RegExp(r'^https?://').hasMatch(source)) {
      try {
        source = utf8.decode(base64.decode(base64.normalize(source)));
      } catch (_) {}
    }
    final json = RegExp(r'^https?://').hasMatch(source)
        ? <String, dynamic>{'domain': source}
        : objectOf(jsonDecode(source));
    final raw = json['domain'];
    final domains = (raw is List ? raw : [raw])
        .whereType<String>()
        .map((e) => e.trim().replaceFirst(RegExp(r'/+$'), ''))
        .where((e) {
          final uri = Uri.tryParse(e);
          return uri != null &&
              ['http', 'https'].contains(uri.scheme) &&
              uri.host.isNotEmpty &&
              uri.userInfo.isEmpty &&
              !uri.hasQuery &&
              !uri.hasFragment;
        })
        .toSet()
        .toList();
    final path = (json['api_path']?.toString() ?? 'api/v1').replaceAll(
      RegExp(r'^/+|/+$'),
      '',
    );
    if (domains.isEmpty ||
        !RegExp(r'^[A-Za-z0-9_-]+(/[A-Za-z0-9_-]+)*$').hasMatch(path)) {
      throw const PanelFailure('configuration');
    }
    final marquee = json['marquee'];
    final notices = json['home_notices'];
    final announcement = notices is List
        ? notices
              .whereType<Map>()
              .where(
                (notice) =>
                    notice['type'] == 'marquee' &&
                    [
                      null,
                      '',
                      'all',
                      Platform.operatingSystem,
                    ].contains(notice['platform']),
              )
              .map((notice) => notice['content'])
              .whereType<String>()
              .join('  ·  ')
        : '';
    return PanelConfig(
      domains,
      update: Map<String, dynamic>.from(json),
      apiPath: path,
      revision: numberOf(json['revision']),
      announcement: announcement.isNotEmpty
          ? announcement
          : marquee is String
          ? marquee
          : objectOf(marquee)['content']?.toString() ?? '',
    );
  }
  bool uiEnabled(String key, {bool fallback = true}) {
    final value = objectOf(update['ui_control'])[key];
    if (value is bool) return value;
    if (value == 0 || value == 'false' || value == '0') return false;
    if (value == 1 || value == 'true' || value == '1') return true;
    return fallback;
  }

  bool appliesTo(Json item, {String? platform}) {
    final target = '${item['platform'] ?? 'all'}'.toLowerCase();
    final os = platform ?? Platform.operatingSystem;
    return target.isEmpty ||
        target == 'all' ||
        target == os ||
        target == (['android', 'ios'].contains(os) ? 'mobile' : 'desktop');
  }

  List<Json> content(String key, {String? platform}) {
    final raw = update[key];
    return raw is List
        ? raw
              .whereType<Map>()
              .map(objectOf)
              .where((item) => appliesTo(item, platform: platform))
              .toList()
        : [];
  }

  Json? get startupScript {
    final script = objectOf(update['startup_script']);
    return script['enabled'] == true &&
            appliesTo(script) &&
            '${script['content'] ?? ''}'.trim().isNotEmpty
        ? script
        : null;
  }

  String get homeHero =>
      '${objectOf(update['ui_control'])['home_hero'] ?? 'none'}';

  String? link(String key) => _webLink(update[key]);

  String? get shopUrl {
    final explicit = link('shop_url');
    if (explicit != null) return explicit;
    final categories = objectOf(update['more_conf'])['categories'];
    if (categories is! List) return null;
    for (final category in categories) {
      final apps = objectOf(category)['apps'];
      if (apps is! List) continue;
      for (final item in apps) {
        final app = objectOf(item);
        if (RegExp(
          r'fnshop|账号商城',
          caseSensitive: false,
        ).hasMatch('${app['name'] ?? ''}')) {
          final url = _webLink(app['url']);
          if (url != null) return url;
        }
      }
    }
    return null;
  }

  String inviteLink(String code, String fallbackDomain) {
    final base = link('invite_url') ?? fallbackDomain;
    return Uri.parse(base)
        .replace(fragment: '/register?code=${Uri.encodeComponent(code)}')
        .toString();
  }

  List<List<int>> get shopCardColors {
    final raw = update['shopCardColor'];
    if (raw is! List) return const [];
    return [
      for (final row in raw)
        if (row is List &&
            row.length >= 2 &&
            row.every(
              (color) =>
                  color is String &&
                  RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(color),
            ))
          [
            for (final color in row)
              0xFF000000 | int.parse((color as String).substring(1), radix: 16),
          ],
    ];
  }

  static String? _webLink(dynamic value) {
    if (value is! String) return null;
    final uri = Uri.tryParse(value.trim());
    return uri != null &&
            uri.scheme == 'https' &&
            uri.host.isNotEmpty &&
            uri.userInfo.isEmpty
        ? uri.toString()
        : null;
  }

  Json toJson() => {
    ...update,
    'domain': domains,
    'api_path': apiPath,
    'revision': revision,
    if (!update.containsKey('home_notices') &&
        !update.containsKey('marquee') &&
        announcement.isNotEmpty)
      'marquee': announcement,
  };
}

abstract interface class PanelStorage {
  Future<String?> read(String key);
  Future<void> write(String key, String? value);
}

class PreferencePanelStorage implements PanelStorage {
  @override
  Future<String?> read(String key) async =>
      (await SharedPreferences.getInstance()).getString('v2board-client-$key');
  @override
  Future<void> write(String key, String? value) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = value == null
        ? await prefs.remove('v2board-client-$key')
        : await prefs.setString('v2board-client-$key', value);
    if (!saved) throw const PanelFailure('storage');
  }
}

class OssPanelConfigLoader {
  final PanelStorage storage;
  final Future<String> Function(String) fetch;
  OssPanelConfigLoader(this.storage, {Future<String> Function(String)? fetch})
    : fetch = fetch ?? _fetch;

  static Future<String> _fetch(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https' || uri.userInfo.isNotEmpty) {
      throw const PanelFailure('configuration');
    }
    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 8),
        receiveTimeout: const Duration(seconds: 8),
      ),
    );
    dio.httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: () => HttpClient()..findProxy = (_) => 'DIRECT',
    );
    try {
      final response = await dio.get<String>(
        url,
        options: Options(responseType: ResponseType.plain),
      );
      return response.data ?? '';
    } finally {
      dio.close();
    }
  }

  Future<PanelConfig> load() async {
    PanelConfig? cached;
    try {
      final value = await storage.read('config:$ossUrls');
      if (value != null) cached = PanelConfig.parse(value);
    } catch (_) {}
    final results = await Future.wait(
      ossUrls.split('|').where((e) => e.trim().isNotEmpty).map((url) async {
        try {
          return PanelConfig.parse(await fetch(url.trim()));
        } catch (_) {
          return null;
        }
      }),
    );
    PanelConfig? selected;
    for (final config in results) {
      if (config != null &&
          (selected == null || config.revision >= selected.revision)) {
        selected = config;
      }
    }
    selected ??= cached;
    if (selected == null) throw const PanelFailure('configuration');
    await storage.write('config:$ossUrls', jsonEncode(selected.toJson()));
    return selected;
  }
}
