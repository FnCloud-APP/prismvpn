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
      (format.isEmpty && sourceKey == 'html')) {
    return body;
  }
  // Markdown preserves embedded HTML while escaping HTML inside fenced code.
  return markdown.markdownToHtml(
    body,
    extensionSet: markdown.ExtensionSet.gitHubFlavored,
  );
}
