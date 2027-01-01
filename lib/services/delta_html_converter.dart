import 'dart:convert';

import 'package:dart_quill_delta/dart_quill_delta.dart';

import '../constants/app_constants.dart';
import '../models/doc_mode.dart';

/// Delta (JSON string) ↔ HTML 转换器
class DeltaHtmlConverter {
  DeltaHtmlConverter._();
  static final DeltaHtmlConverter instance = DeltaHtmlConverter._();

  // ======================== Delta → HTML ========================

  String deltaToBasicHtml(String deltaJson) {
    if (deltaJson.trim().isEmpty) return '';
    try {
      final ops = jsonDecode(deltaJson);
      final list = ops is List ? ops : (ops as Map<String, dynamic>)['ops'] as List<dynamic>? ?? [];
      final delta = Delta.fromJson(list);

      final blocks = <String>[];
      var segments = <MapEntry<String, Map<String, dynamic>>>[];

      void flushBlock(Map<String, dynamic> blockAttrs) {
        if (segments.isEmpty) return;
        blocks.add(_renderBlock(segments, blockAttrs));
        segments = <MapEntry<String, Map<String, dynamic>>>[];
      }

      for (final op in delta.toList()) {
        final data = op.data;
        if (data is! String) continue; // 图片等嵌入暂不支持
        final attrs = op.attributes ?? const <String, dynamic>{};
        final parts = data.split('\n');
        for (var i = 0; i < parts.length; i++) {
          if (parts[i].isNotEmpty) {
            segments.add(MapEntry(parts[i], attrs));
          }
          if (i < parts.length - 1) {
            // 换行符上的属性就是这一行的块级属性（对齐、标题、列表等）
            flushBlock(attrs);
          }
        }
      }
      if (segments.isNotEmpty) flushBlock(const <String, dynamic>{});

      return _wrapWithDefaultPageSetting(blocks.join('\n'));
    } catch (e) {
      return _wrapWithDefaultPageSetting('<p>${_escapeHtml(deltaJson)}</p>');
    }
  }

  /// 渲染一行：处理首行缩进、对齐、标题、引用、列表，以及行内样式
  String _renderBlock(
    List<MapEntry<String, Map<String, dynamic>>> segments,
    Map<String, dynamic> attrs,
  ) {
    var indented = false;
    final segs = <MapEntry<String, Map<String, dynamic>>>[];
    for (var i = 0; i < segments.length; i++) {
      var text = segments[i].key;
      if (i == 0 && text.startsWith('\u3000')) {
        // 纯文本首行缩进是两个全角空格，HTML 里改用 text-indent:2em，保证两种模式宽度一致
        final stripped = text.replaceFirst(RegExp(r'^[\u3000]+'), '');
        indented = stripped.length != text.length;
        text = stripped;
      }
      if (text.isNotEmpty) segs.add(MapEntry(text, segments[i].value));
    }
    final inner = segs.map((e) => _wrapInline(e.key, e.value)).join();

    final styles = <String>[];
    if (indented) styles.add('text-indent:2em');
    final align = attrs['align'];
    if (align is String && align.isNotEmpty) styles.add('text-align:$align');
    final styleAttr = styles.isEmpty ? '' : ' style="${styles.join(';')}"';

    final header = attrs['header'];
    if (header is int) {
      final level = header.clamp(1, 6);
      return '<h$level$styleAttr>$inner</h$level>';
    }
    if (attrs['blockquote'] == true) {
      return '<blockquote$styleAttr>$inner</blockquote>';
    }
    final list = attrs['list'];
    if (list is String) {
      final tag = list == 'ordered' ? 'ol' : 'ul';
      return '<$tag$styleAttr><li>$inner</li></$tag>';
    }
    return '<p$styleAttr>${inner.isEmpty ? '<br>' : inner}</p>';
  }

  /// 行内样式：加粗/斜体/下划线/删除线/字色/底色/字号
  String _wrapInline(String text, Map<String, dynamic> a) {
    var html = _escapeHtml(text);
    if (a['bold'] == true) html = '<strong>$html</strong>';
    if (a['italic'] == true) html = '<em>$html</em>';
    if (a['underline'] == true) html = '<u>$html</u>';
    if (a['strike'] == true) html = '<s>$html</s>';
    final color = a['color'];
    if (color is String && color.isNotEmpty) {
      html = '<span style="color:$color">$html</span>';
    }
    final bg = a['background'];
    if (bg is String && bg.isNotEmpty) {
      html = '<span style="background-color:$bg">$html</span>';
    }
    final size = a['size'];
    if (size is String) {
      const sizeMap = {'small': '0.85em', 'large': '1.3em', 'huge': '1.8em'};
      html = '<span style="font-size:${sizeMap[size] ?? '1em'}">$html</span>';
    }
    return html;
  }

  String _wrapWithDefaultPageSetting(String innerHtml) {
    // 正文放进 page-setting 内部（编辑器的自然结构），预览按页读取子节点
    return '''
<page-setting bg="${AppConstants.defaultBgColor}" bg-mode="cover">
$innerHtml
</page-setting>
'''.trim();
  }

  // ======================== HTML → Delta ========================

  String layoutHtmlToDelta(String layoutHtml) {
    final cleanedHtml = stripLayoutMarkers(layoutHtml);
    final plain = _htmlToPlain(cleanedHtml);
    final delta = Delta()..insert('$plain\n');
    return jsonEncode(delta.toJson());
  }

  // ======================== 标记剥离 ========================

  String stripLayoutMarkers(String html) {
    var result = html;
    // 只剥掉页面标记标签本身，保留页内正文（正文现在写在 page-setting 内部）
    result = result.replaceAll(RegExp(r'</?page-setting\b[^>]*>', caseSensitive: false), '');
    result = result.replaceAll(RegExp(r'<page-break\b[^>]*/?>', caseSensitive: false), '');
    result = result.replaceAllMapped(
      RegExp(r"<(\w+)\b[^>]*class\s*=\s*[""'][^""]*(wy-expand|wy-shatter|wy-pagebreak)[^""]*[""][^>]*>(.*?)</\1>", caseSensitive: false, dotAll: true),
      (Match m) => m.group(3) ?? '',
    );
    result = result.replaceAll(RegExp(r"\s+data-[a-z-]+\s*=\s*[""'][^""]*[""']", caseSensitive: false), '');
    result = result.replaceAll(RegExp(r'<script\b[^>]*>.*?</script>', caseSensitive: false, dotAll: true), '');
    result = result.replaceAll(RegExp(r'<iframe\b[^>]*>.*?</iframe>', caseSensitive: false, dotAll: true), '');
    return result.trim();
  }

  String _htmlToPlain(String html) {
    var s = html;
    s = s.replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n');
    s = s.replaceAll(RegExp(r'</p\s*>', caseSensitive: false), '\n');
    s = s.replaceAll(RegExp(r'</h[1-6]\s*>', caseSensitive: false), '\n');
    s = s.replaceAll(RegExp(r'<[^>]+>'), '');
    s = s.replaceAll('&nbsp;', ' ');
    s = s.replaceAll(RegExp(r'\s+'), ' ');
    return s.trim();
  }

  String _escapeHtml(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');
}
