import 'package:html/parser.dart' as parser;
import 'package:html/dom.dart';
import 'package:markdown/markdown.dart' as markdown;

import 'models.dart';

String panelDocumentHtml(Json document) {
  var body = '';
  var sourceKey = '';
  for (final key in ['body', 'content', 'html', 'markdown', 'md', 'text']) {
    final value = document[key];
    if (value is String && value.trim().isNotEmpty) {
      body = value;
      sourceKey = key;
      break;
    }
  }
  final format = '${document['format'] ?? document['content_type'] ?? ''}'
      .trim()
      .toLowerCase();
  if (format == 'html' ||
      format.startsWith('text/html') ||
      (format.isEmpty &&
          (sourceKey == 'html' ||
              RegExp(
                r'^\s*(?:<!doctype html|<html\b|<style\b|<head\b)',
                caseSensitive: false,
              ).hasMatch(body)))) {
    return body;
  }
  // Markdown preserves embedded HTML while escaping HTML inside fenced code.
  return markdown.markdownToHtml(
    body,
    extensionSet: markdown.ExtensionSet.gitHubFlavored,
  );
}

String panelReaderPage({
  required String html,
  required String title,
  required String metadata,
  required String ink,
  required String surface,
  required String muted,
  required String accent,
  required bool dark,
}) {
  final doc = parser.parse(html);
  for (final element in doc.querySelectorAll(
    'script,base,meta,iframe,object,embed,form,link:not([rel="stylesheet"])',
  )) {
    element.remove();
  }
  final head = doc.head!;
  head.nodes.insertAll(0, [
    Element.tag('meta')
      ..attributes.addAll({
        'http-equiv': 'Content-Security-Policy',
        'content':
            "default-src 'none'; style-src 'unsafe-inline' https:; img-src https: http: data:; font-src https: data:; form-action 'none'",
      }),
    Element.tag('meta')
      ..attributes.addAll({
        'name': 'viewport',
        'content': 'width=device-width,initial-scale=1',
      }),
    Element.tag('style')
      ..text =
          '''
    :root{color-scheme:${dark ? 'dark' : 'light'};--text-color:$ink;--text-muted:$muted;--theme-color:$accent;--bg-color:$surface;--card-bg:$surface}
    *{box-sizing:border-box} body{margin:0 auto;padding:clamp(16px,4vw,48px);max-width:920px;background:$surface;color:$ink;font:16px/1.8 -apple-system,BlinkMacSystemFont,system-ui,sans-serif;overflow-wrap:anywhere}
    h1,h2,h3{line-height:1.3} a{color:$accent} img,video,svg{max-width:100%;height:auto} pre,table{max-width:100%;overflow:auto} pre{padding:1em;background:color-mix(in srgb,currentColor 6%,transparent);border-radius:10px} blockquote{margin-inline:0;border-inline-start:3px solid $accent;padding-inline:1em;color:$muted} table{display:block;border-collapse:collapse} td,th{border:1px solid color-mix(in srgb,currentColor 20%,transparent);padding:.4em .7em}
    #prism-article-meta{color:$muted;font-size:.86em;border-bottom:1px solid color-mix(in srgb,currentColor 18%,transparent);padding-bottom:1.4em;margin-bottom:2em}
    ''',
  ]);
  doc.body!.nodes.insertAll(0, [
    Element.tag('h1')..text = title,
    Element.tag('p')
      ..id = 'prism-article-meta'
      ..text = metadata,
  ]);
  return '<!doctype html>${doc.documentElement!.outerHtml}';
}
