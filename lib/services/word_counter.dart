import '../models/document.dart';
import '../models/doc_mode.dart';
import 'delta_utils.dart';

/// 字数统计
class WordCounter {
  WordCounter._();
  static final WordCounter instance = WordCounter._();

  int count({required String content, required DocMode mode, String rule = 'withFullWidthSpace'}) {
    final plain = _extractPlainText(content, mode);
    switch (rule) {
      case 'withoutSpace':
        return plain.replaceAll(RegExp(r'[\s\u3000]+'), '').runes.length;
      default:
        return plain.runes.length;
    }
  }

  String _extractPlainText(String content, DocMode mode) {
    switch (mode) {
      case DocMode.normalWrite:
        try {
          return deltaToPlain(deltaFromJsonString(content));
        } catch (_) {
          return content;
        }
      case DocMode.layout:
      case DocMode.developer:
        return _htmlToPlain(content);
    }
  }

  String _htmlToPlain(String html) {
    var s = html;
    s = s.replaceAll(RegExp(r'<page-setting\b[^>]*/?>.*?</page-setting>', caseSensitive: false, dotAll: true), '');
    s = s.replaceAll(RegExp(r'<page-setting\b[^>]*/>', caseSensitive: false), '');
    s = s.replaceAll(RegExp(r'<page-break\b[^>]*/?>.*?</page-break>', caseSensitive: false, dotAll: true), '');
    s = s.replaceAll(RegExp(r'<page-break\b[^>]*/>', caseSensitive: false), '');
    s = s.replaceAll(RegExp(r'<script\b[^>]*>.*?</script>', caseSensitive: false, dotAll: true), '');
    s = s.replaceAll(RegExp(r'<[^>]+>'), '');
    s = s.replaceAll('&nbsp;', ' ');
    s = s.replaceAll(RegExp(r'\s+'), ' ');
    return s.trim();
  }

  List<int> countPerPage(String layoutHtml, String rule) {
    final pages = _splitPages(layoutHtml);
    return pages.map((p) => count(content: p, mode: DocMode.layout, rule: rule)).toList();
  }

  List<String> _splitPages(String html) {
    final splitBy = RegExp(r'(?=<page-setting\b|<page-break\b)', caseSensitive: false);
    final parts = html.split(splitBy).where((s) => s.trim().isNotEmpty).toList();
    // page-break 只是分页分隔符，不是一页；否则「2 页文档」会被数成 3 页
    final pages = <String>[];
    final loose = StringBuffer();
    for (final part in parts) {
      final head = part.trimLeft().toLowerCase();
      if (head.startsWith('<page-break')) continue;
      if (head.startsWith('<page-setting')) {
        if (loose.toString().trim().isNotEmpty) {
          pages.add(loose.toString());
          loose.clear();
        }
        pages.add(part);
      } else {
        loose.write(part);
      }
    }
    if (loose.toString().trim().isNotEmpty) pages.add(loose.toString());
    return pages.isEmpty ? [html] : pages;
  }
}
