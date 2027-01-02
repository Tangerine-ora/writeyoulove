import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_l10n.dart';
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
    // 编辑器内部面板文案跟随界面语言
    await _platform.runJavaScript(
      'window.__WY_SET_LOCALE__ && window.__WY_SET_LOCALE__(${jsonEncode(context.l10n.code)});',
    );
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
    final l10n = context.l10n;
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
          title: Text(l10n.layoutTitle(doc.title)),
          actions: [
            IconButton(
              icon: Icon(_showSourceView ? Icons.visibility : Icons.code),
              tooltip: _showSourceView ? l10n.backToVisual : l10n.viewSource,
              onPressed: () => setState(() => _showSourceView = !_showSourceView),
            ),
            IconButton(
              icon: const Icon(Icons.remove_red_eye),
              tooltip: l10n.preview,
              onPressed: _preview,
            ),
            IconButton(
              icon: const Icon(Icons.swap_horiz),
              tooltip: l10n.switchToNormal,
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
        decoration: InputDecoration(
          hintText: context.l10n.sourceHint,
          border: const OutlineInputBorder(),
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
          SnackBar(content: Text(context.l10n.layerTodo)),
        );
      case 'page-animation':
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.pageTurnHint)),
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
        SnackBar(content: Text(context.l10n.saved)),
      );
    }
  }

  Future<void> _publish() async {
    await _save();
    await context.read<DocumentProvider>().publish(publish: true);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.published)),
      );
    }
  }

  Future<void> _exportHtml() async {
    await _save();
    final doc = context.read<DocumentProvider>().current!;
    try {
      final saved = await ExportService.instance.saveHtmlFile(doc, langCode: context.l10n.code);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(kIsWeb ? context.l10n.exportedWeb(saved) : context.l10n.exportedNative(saved))),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('导出失败：$e')),
      );
    }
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
          SnackBar(content: Text(context.l10n.switchFailed(e))),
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
          Text(context.l10n.pageCount(perPage.length),
              style: const TextStyle(fontSize: 12, color: Color(0xFF7A6553))),
          const Spacer(),
          FilledButton(onPressed: onSave, child: Text(context.l10n.save)),
          const SizedBox(width: 8),
          FilledButton.tonal(onPressed: onPublish, child: Text(context.l10n.publish)),
          const SizedBox(width: 8),
          TextButton(onPressed: onExport, child: Text(context.l10n.export)),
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
    final l10n = context.l10n;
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
            _btn(Icons.add_box, l10n.insertPage, 'insert-page'),
            _btn(Icons.copy, l10n.duplicatePage, 'duplicate-page'),
            _btn(Icons.delete, l10n.deletePage, 'delete-page'),
            _sep(),
            _btn(Icons.image, l10n.bgSetting, 'bg-setting'),
            _btn(Icons.layers, l10n.zLayer, 'z-layer'),
            _sep(),
            _btn(Icons.unfold_more, l10n.expandHorizontal, 'comp-expand-horizontal'),
            _btn(Icons.view_agenda, l10n.expandVertical, 'comp-expand-vertical'),
            _btn(Icons.broken_image, l10n.shatter, 'comp-shatter'),
            _btn(Icons.navigate_next, l10n.pagebreakAnchor, 'comp-pagebreak'),
            _sep(),
            _btn(Icons.text_fields, l10n.textBg, 'text-bg'),
            _btn(Icons.font_download, l10n.fontFamilyLabel, 'font-family'),
            _btn(Icons.format_color_text, l10n.textColor, 'text-color'),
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
