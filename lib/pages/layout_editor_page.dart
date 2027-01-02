import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/doc_mode.dart';
import '../models/document.dart';
import '../providers/document_provider.dart';
import '../providers/preferences_provider.dart';
import '../services/export_service.dart';
import '../services/word_counter.dart';
import 'preview_page.dart';
import 'webview_platform.dart';

/// 排版可视化模式 —— WebView 内嵌编辑器
class LayoutEditorPage extends StatefulWidget {
  const LayoutEditorPage({super.key});

  @override
  State<LayoutEditorPage> createState() => _LayoutEditorPageState();
}

class _LayoutEditorPageState extends State<LayoutEditorPage> {
  late final WebViewPlatform _platform;
  bool _showSourceView = false;
  final TextEditingController _sourceCtrl = TextEditingController();
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    final doc = context.read<DocumentProvider>().current!;
    _platform = WebViewPlatform(
      onLoaded: () async {
        await _injectContent();
        if (mounted) setState(() => _initialized = true);
      },
    );
    _sourceCtrl.text = doc.layoutContent;
    _platform.init('assets/web/layout_editor.html');
  }

  Future<void> _injectContent() async {
    final doc = context.read<DocumentProvider>().current!;
    await _platform.runJavaScript(
      'window.__WY_LOAD_CONTENT__(${jsonEncode(doc.layoutContent)});',
    );
  }

  Future<String?> _fetchContent() async {
    return await _platform.runJavaScriptReturningResult(
      'window.__WY_GET_CONTENT__ ? window.__WY_GET_CONTENT__() : "";',
    );
  }

  Future<void> _runJs(String code) async {
    await _platform.runJavaScript(code);
  }

  @override
  Widget build(BuildContext context) {
    final doc = context.watch<DocumentProvider>().current!;
    final prefs = context.watch<PreferencesProvider>();
    final perPage = WordCounter.instance.countPerPage(
      doc.layoutContent,
      prefs.wordCountRule,
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await _save();
        if (!mounted) return;
        Navigator.of(context).pop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text('排版 · ${doc.title}'),
          actions: [
            IconButton(
              icon: Icon(_showSourceView ? Icons.visibility : Icons.code),
              tooltip: _showSourceView ? '返回可视化' : '查看源码',
              onPressed: () => setState(() => _showSourceView = !_showSourceView),
            ),
            IconButton(
              icon: const Icon(Icons.remove_red_eye),
              tooltip: '预览',
              onPressed: _preview,
            ),
            IconButton(
              icon: const Icon(Icons.swap_horiz),
              tooltip: '切换到普通写作',
              onPressed: () => _showSwitchToNormal(),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(56),
            child: _VisualToolbar(onAction: _onToolbarAction),
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: _showSourceView
                  ? _buildSourceView()
                  : _platform.buildWebView(),
            ),
            _FooterBar(perPage: perPage, onSave: _save, onPublish: _publish, onExport: _exportHtml),
          ],
        ),
      ),
    );
  }

  Widget _buildSourceView() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(8),
      child: TextField(
        controller: _sourceCtrl,
        maxLines: null,
        expands: true,
        style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
        decoration: const InputDecoration(
          hintText: '微调源码，新手推荐用可视化编辑器',
          border: OutlineInputBorder(),
        ),
      ),
    );
  }

  void _onToolbarAction(String action) {
    switch (action) {
      case 'bg-setting':
        // 颜色面板在 iframe 内部弹出，避免 Flutter 弹窗叠在 WebView 上卡死
        _runJs('window.__WY_OPEN_COLOR_PANEL__("bg");');
        break;
      case 'comp-expand-horizontal':
        _runJs('window.__WY_TOOLBAR_ACTION__("comp-expand", "horizontal");');
        break;
      case 'comp-expand-vertical':
        _runJs('window.__WY_TOOLBAR_ACTION__("comp-expand", "vertical");');
        break;
      case 'text-bg':
        _runJs('window.__WY_OPEN_COLOR_PANEL__("text-bg");');
        break;
      case 'font-family':
        _runJs('window.__WY_OPEN_FONT_PANEL__();');
        break;
      case 'text-color':
        _runJs('window.__WY_OPEN_COLOR_PANEL__("color");');
        break;
      case 'z-layer':
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('页面层级设置（待实现）')),
        );
      case 'page-animation':
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('翻页动画偏好（去设置页调整）')),
        );
      default:
        _runJs('window.__WY_TOOLBAR_ACTION__("$action");');
    }
  }

  Future<void> _save() async {
    if (_showSourceView) {
      await context.read<DocumentProvider>().saveCurrent(newContent: _sourceCtrl.text);
    } else {
      final content = await _fetchContent();
      if (content != null) {
        await context.read<DocumentProvider>().saveCurrent(newContent: content);
      }
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已保存')),
      );
    }
  }

  Future<void> _publish() async {
    await _save();
    await context.read<DocumentProvider>().publish(publish: true);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已发布')),
      );
    }
  }

  Future<void> _exportHtml() async {
    await _save();
    final doc = context.read<DocumentProvider>().current!;
    final saved = await ExportService.instance.saveHtmlFile(doc);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(kIsWeb ? '已导出 $saved，请在浏览器下载里查看' : '已导出到 $saved')),
    );
  }

  Future<void> _preview() async {
    await _save();
    if (!mounted) return;
    final doc = context.read<DocumentProvider>().current!;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PreviewPage(doc: doc)),
    );
  }

  Future<void> _showSwitchToNormal() async {
    // 不再弹确认框：Flutter 弹窗叠在 WebView 上容易点不动；排版数据本来就会保留
    try {
      // 读取超时就当读不到，不能因为读取卡住导致整个切换没反应
      final content = await _fetchContent().timeout(const Duration(seconds: 3), onTimeout: () => null);
      if (content != null && content.isNotEmpty) {
        // 先把可视化内容存回 layoutContent（此时 docMode 仍是 layout）
        await context.read<DocumentProvider>().saveCurrent(newContent: content);
        // 纯文本由 iframe 按块提取，保留段落换行（之前用正则剥标签会把全文拼成一行）
        final plain = await _platform
            .runJavaScriptReturningResult('window.__WY_PLAIN_TEXT__ ? window.__WY_PLAIN_TEXT__() : "";')
            .timeout(const Duration(seconds: 3), onTimeout: () => null);
        // 只裁首尾换行：用 trim() 会把首段开头的全角缩进一起吃掉
        final text = (plain ?? '').replaceAll(RegExp(r'^[\r\n]+|[\r\n]+$'), '');
        final deltaJson = jsonEncode({'ops': [{'insert': '$text\n'}]});
        // 显式写纯文本字段，避免写错到 layoutContent
        await context.read<DocumentProvider>().setRawTextContent(deltaJson);
      }
      // 由 DocumentEditorRouter 自动重建为普通写作页，无需再 push 新路由
      await context.read<DocumentProvider>().switchMode(DocMode.normalWrite);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('切换失败：$e')),
        );
      }
    }
  }
}

class _FooterBar extends StatelessWidget {
  final List<int> perPage;
  final VoidCallback onSave;
  final VoidCallback onPublish;
  final VoidCallback onExport;
  const _FooterBar({required this.perPage, required this.onSave, required this.onPublish, required this.onExport});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: const BoxDecoration(
        color: Color(0xFFFBF5EA),
        border: Border(top: BorderSide(color: Color(0xFFE6D8C3))),
      ),
      child: Row(
        children: [
          const Icon(Icons.menu_book_outlined, size: 15, color: Color(0xFF8B5A2B)),
          const SizedBox(width: 6),
          Text('共 ${perPage.length} 页',
              style: const TextStyle(fontSize: 12, color: Color(0xFF7A6553))),
          const Spacer(),
          FilledButton(onPressed: onSave, child: const Text('保存')),
          const SizedBox(width: 8),
          FilledButton.tonal(onPressed: onPublish, child: const Text('发布')),
          const SizedBox(width: 8),
          TextButton(onPressed: onExport, child: const Text('导出')),
        ],
      ),
    );
  }
}

class _VisualToolbar extends StatelessWidget {
  final void Function(String action) onAction;
  const _VisualToolbar({required this.onAction});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFFBF5EA),
        border: Border(bottom: BorderSide(color: Color(0xFFE6D8C3))),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _btn(Icons.add_box, '插入空白页', 'insert-page'),
            _btn(Icons.copy, '复制当前页', 'duplicate-page'),
            _btn(Icons.delete, '删除当前页', 'delete-page'),
            _sep(),
            _btn(Icons.image, '背景设置', 'bg-setting'),
            _btn(Icons.layers, '页面层级', 'z-layer'),
            _sep(),
            _btn(Icons.unfold_more, '横版展开', 'comp-expand-horizontal'),
            _btn(Icons.view_agenda, '竖版展开', 'comp-expand-vertical'),
            _btn(Icons.broken_image, '文字碎裂', 'comp-shatter'),
            _btn(Icons.navigate_next, '翻页锚点', 'comp-pagebreak'),
            _sep(),
            _btn(Icons.text_fields, '文字衬底', 'text-bg'),
            _btn(Icons.font_download, '字体', 'font-family'),
            _btn(Icons.format_color_text, '文字颜色', 'text-color'),
          ],
        ),
      ),
    );
  }

  Widget _sep() {
    return Container(
      width: 1,
      height: 22,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      color: const Color(0xFFE6D8C3),
    );
  }

  Widget _btn(IconData icon, String label, String action) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Tooltip(
        message: label,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => onAction(action),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Icon(icon, size: 21, color: const Color(0xFF5D4533)),
          ),
        ),
      ),
    );
  }
}
