import 'package:fl_clash/services/v2board/document.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'reader preserves article CSS and escapes metadata in the themed page',
    () {
      const source =
          '<style>.guide{display:grid}</style><div class="guide">教程</div><script>danger()</script>';
      final html = panelReaderPage(
        html: panelDocumentHtml({'body': source}),
        title: '<example>',
        metadata: 'Guide',
        ink: '#eeeeee',
        surface: '#111111',
        muted: '#aaa',
        accent: '#abc',
        dark: true,
      );
      expect(html, contains('.guide{display:grid}'));
      expect(html, contains('<div class="guide">教程</div>'));
      expect(html, contains('&lt;example&gt;'));
      expect(html, contains('color-scheme:dark'));
      expect(html, isNot(contains('danger()')));
    },
  );
  test('explicit HTML keeps tables, inline styling, links and images', () {
    const html =
        '<h2>使用帮助</h2><table><tr><td>套餐</td></tr></table>'
        '<p style="color:#123456">说明</p><img src="/guide.png">';
    expect(
      panelDocumentHtml({
        'body': html,
        'content_type': 'text/html; charset=utf-8',
      }),
      html,
    );
    expect(panelDocumentHtml({'body': '', 'html': html}), html);
  });
  test('Markdown with inline HTML still renders headings and emphasis', () {
    final html = panelDocumentHtml({
      'body': '# 使用帮助\n\n**连接** <span>VPN</span>\n\n- 第一步\n- 第二步',
    });
    expect(html, contains('<h1>使用帮助</h1>'));
    expect(html, contains('<strong>连接</strong>'));
    expect(html, contains('<span>VPN</span>'));
    expect(html, contains('<ul>'));
  });
  test('md aliases, fenced HTML and GFM tables render as intended', () {
    final html = panelDocumentHtml({
      'md':
          '```html\n<div>示例</div>\n```\n\n| 名称 | 用途 |\n| --- | --- |\n| Prism | VPN |',
      'format': 'md',
    });
    expect(html, contains('&lt;div&gt;示例&lt;/div&gt;'));
    expect(html, contains('<table>'));
  });
  test('unmarked HTML from V2Board remains rich content', () {
    final html = panelDocumentHtml({
      'body': '<h1>标题</h1>\n<p>内容 <a href="/docs">链接</a></p>',
    });
    expect(html, contains('<h1>标题</h1>'));
    expect(html, contains('<a href="/docs">链接</a>'));
  });
}
