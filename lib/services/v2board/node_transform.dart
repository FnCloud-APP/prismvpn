import 'dart:convert';
import 'package:yaml/yaml.dart';
import 'package:fl_clash/common/yaml_writer.dart';
import 'models.dart';

String transformPanelYaml((String, Json) input) {
  final (yaml, config) = input;
  if (config['enabled'] != true) return yaml;
  final source = objectOf(jsonDecode(jsonEncode(loadYaml(yaml))));
  return writeYaml(transformPanelNodes(source, config));
}

Json transformPanelNodes(Json source, Json config) {
  if (config['enabled'] != true) return source;
  final result = objectOf(jsonDecode(jsonEncode(source)));
  final prefixes = _strings(config['info_prefixes']);
  final hidden = _patterns(config['hidden_patterns']);
  final removed = <String>{};
  final names = <String>{};
  final proxies = result['proxies'];
  if (proxies is List) {
    result['proxies'] = proxies.where((entry) {
      final name = '${objectOf(entry)['name'] ?? ''}';
      final hide =
          (config['remove_info_nodes'] != false &&
              prefixes.any(name.trimLeft().startsWith)) ||
          _matches(hidden, name);
      if (hide) removed.add(name);
      if (!hide && name.isNotEmpty) names.add(name);
      return !hide;
    }).toList();
  }
  final groups = <Json>[];
  for (final entry in (result['proxy-groups'] as List? ?? const [])) {
    final group = objectOf(entry);
    if (group.isEmpty) continue;
    if (group['proxies'] is List) {
      group['proxies'] = (group['proxies'] as List)
          .where((name) => !removed.contains(name))
          .toList();
      if ((group['proxies'] as List).isEmpty && group['use'] == null) {
        group['proxies'] = ['DIRECT'];
      }
      if (removed.contains(group['default-selected'])) {
        group.remove('default-selected');
      }
    }
    groups.add(group);
  }
  final generated = <Json>[];
  final generatedNames = <String>{};
  for (final raw in (config['categories'] as List? ?? const [])) {
    final category = objectOf(raw);
    final name = '${category['name'] ?? ''}'.trim();
    if (category['enabled'] == false ||
        name.isEmpty ||
        names.contains(name) ||
        generatedNames.contains(name)) {
      continue;
    }
    final include = _patterns(category['patterns']);
    final exclude = _patterns(category['exclude_patterns']);
    final matches = names
        .where((n) => _matches(include, n) && !_matches(exclude, n))
        .toList();
    if (matches.isEmpty) continue;
    final rawType = category['type'];
    final type =
        const [
          'select',
          'url-test',
          'fallback',
          'load-balance',
        ].contains(rawType)
        ? rawType
        : 'select';
    generatedNames.add(name);
    generated.add({
      'name': name,
      'type': type,
      'proxies': matches,
      'hidden': false,
      if ('${category['icon'] ?? ''}'.isNotEmpty) 'icon': category['icon'],
      if (type != 'select') ...{
        'url': category['test_url'] ?? 'http://www.gstatic.com/generate_204',
        'interval': numberOf(category['interval']).clamp(1, 86400),
        'lazy': true,
        if (type == 'url-test')
          'tolerance': numberOf(category['tolerance']).clamp(0, 10000),
      },
    });
  }
  groups.removeWhere((group) => generatedNames.contains(group['name']));
  result['proxy-groups'] = config['prepend_categories'] != false
      ? [...generated, ...groups]
      : [...groups, ...generated];
  // Rules pointing directly at a removed information node still need a target.
  if (result['rules'] is List) {
    result['rules'] = (result['rules'] as List).map((rule) {
      if (rule is! String) return rule;
      final parts = rule.split(',');
      final target = parts.length - (parts.last == 'no-resolve' ? 2 : 1);
      if (target > 0 && removed.contains(parts[target])) {
        parts[target] = 'DIRECT';
      }
      return parts.join(',');
    }).toList();
  }
  return result;
}

List<String> _strings(dynamic raw) => raw is List
    ? raw.whereType<String>().where((s) => s.isNotEmpty).toList()
    : [];
List<RegExp> _patterns(dynamic raw) => [
  for (final value in _strings(raw))
    if (_pattern(value) case final RegExp pattern) pattern,
];
RegExp? _pattern(String value) {
  try {
    return RegExp(value, caseSensitive: false, unicode: true);
  } on FormatException {
    return null;
  }
}

bool _matches(List<RegExp> patterns, String value) =>
    patterns.any((p) => p.hasMatch(value));
