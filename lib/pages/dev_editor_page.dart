import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/app_constants.dart';
import '../db/app_db.dart';
import '../l10n/app_l10n.dart';
import '../models/component_template.dart';
import '../models/document.dart';
import '../providers/document_provider.dart';
import 'webview_platform.dart';

/// 开发者模式 —— 左代码编辑区 + 右实时预览
class DevEditorPage extends StatefulWidget {
  const DevEditorPage({super.key});

  @override
  State<DevEditorPage> createState() => _DevEditorPageState();
}

class _DevEditorPageState extends State<DevEditorPage> {
  late final TextEditingController _codeCtrl;
  late final WebViewPlatform _preview;
  final List<String> _undoStack = [];
  final List<String> _redoStack = [];
  bool _autoReload = true;

  @override
  void initState() {
    super.initState();
    final doc = context.read<DocumentProvider>().current!;
    _codeCtrl = TextEditingController(text: doc.devContent);
    _preview = WebViewPlatform();
    // 先初始化 WebView 容器（传一个占位路径，后续 loadRequest 会覆盖）
    _preview.init('assets/web/preview.html');
    // 加载初始代码
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _reloadPreview();
    });
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final doc = context.watch<DocumentProvider>().current!;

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
          title: Text(context.l10n.devTitle(doc.title)),
          actions: [
            IconButton(icon: const Icon(Icons.refresh), tooltip: context.l10n.refreshPreview, onPressed: _reloadPreview),
            IconButton(icon: const Icon(Icons.widgets), tooltip: context.l10n.templateLib, onPressed: _showTemplateLibrary),
            IconButton(icon: const Icon(Icons.save_alt), tooltip: context.l10n.registerTemplate, onPressed: _registerAsTemplate),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (ctx, constraints) {
                  final isWide = constraints.maxWidth > 900;
                  if (isWide) return _buildHorizontalSplit();
                  return _buildVerticalSplit();
                },
              ),
            ),
            _FooterBar(
              autoReload: _autoReload,
              onAutoReloadChanged: (v) => setState(() => _autoReload = v),
              charCount: _codeCtrl.text.length,
              onSave: _save,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHorizontalSplit() {
    return Row(
      children: [
        Expanded(child: _buildCodeEditor()),
        const VerticalDivider(width: 1, thickness: 1),
        Expanded(child: _preview.buildWebView()),
      ],
    );
  }

  Widget _buildVerticalSplit() {
    return Column(
      children: [
        Expanded(child: _buildCodeEditor()),
        const Divider(height: 1, thickness: 1),
        Expanded(child: _preview.buildWebView()),
      ],
    );
  }

  Widget _buildCodeEditor() {
    return Container(
      color: const Color(0xFF1E1E1E),
      padding: const EdgeInsets.all(8),
      child: TextField(
        controller: _codeCtrl,
        maxLines: null,
        expands: true,
        style: const TextStyle(fontFamily: 'Consolas, Fira Code, monospace', fontSize: 13, color: Color(0xFFD4D4D4)),
        decoration: InputDecoration(
          hintText: context.l10n.devHtmlPlaceholder,
          hintStyle: TextStyle(color: Colors.white.withOpacity(0.3)),
          border: InputBorder.none,
        ),
        onChanged: _onCodeChange,
      ),
    );
  }

  void _onCodeChange(String value) {
    if (_autoReload) _reloadPreview();
    if (_undoStack.isEmpty || _undoStack.last != value) {
      _undoStack.add(value);
      _redoStack.clear();
    }
  }

  Future<void> _reloadPreview() async {
    final html = _codeCtrl.text.isEmpty ? '<p>${context.l10n.blankDoc}</p>' : _codeCtrl.text;
    final wrapped = html.startsWith('<!doctype') || html.startsWith('<html')
        ? html
        : '<!doctype html><html><head><meta charset="utf-8"/></head><body>$html</body></html>';
    await _preview.loadRequest(
      Uri.dataFromString(wrapped, mimeType: 'text/html', encoding: Encoding.getByName('utf-8')),
    );
  }

  Future<void> _save() async {
    await context.read<DocumentProvider>().saveCurrent(newContent: _codeCtrl.text);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.saved)),
      );
    }
  }

  /// 注册当前代码为组件模板（过滤 script/iframe）
  Future<void> _registerAsTemplate() async {
    final nameController = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.l10n.registerTemplateTitle),
        content: TextField(
          controller: nameController,
          decoration: InputDecoration(labelText: ctx.l10n.templateName),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.l10n.cancel)),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, nameController.text.trim()),
            child: Text(ctx.l10n.save),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty) return;

    final html = _codeCtrl.text;
    if (!validateTemplateHtml(html)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.templateIllegal)),
      );
      return;
    }

    final db = AppDb.instance;
    final now = DateTime.now().millisecondsSinceEpoch;
    final templates = await db.loadTemplates();
    templates.add(ComponentTemplate(
      id: 'template_${now}_${templates.length}',
      name: name,
      htmlTemplate: html,
      createdAt: now,
    ));
    await db.saveAllTemplates(templates);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.templateRegistered)),
      );
    }
  }

  static bool validateTemplateHtml(String html) {
    for (final forbidden in AppConstants.forbiddenTags) {
      final re = RegExp('<$forbidden\\b', caseSensitive: false);
      if (re.hasMatch(html)) return false;
    }
    return true;
  }

  Future<void> _showTemplateLibrary() async {
    final templates = await AppDb.instance.loadTemplates();
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.l10n.templateLib),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: templates.length,
            itemBuilder: (_, i) => ListTile(
              title: Text(templates[i].name),
              subtitle: Text(templates[i].description),
              trailing: IconButton(
                icon: const Icon(Icons.insert_drive_file),
                tooltip: ctx.l10n.insert,
                onPressed: () {
                  _codeCtrl.text += '\n${templates[i].htmlTemplate}\n';
                  Navigator.pop(ctx);
                },
              ),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.l10n.close)),
        ],
      ),
    );
  }
}

class _FooterBar extends StatelessWidget {
  final bool autoReload;
  final ValueChanged<bool> onAutoReloadChanged;
  final int charCount;
  final VoidCallback onSave;
  const _FooterBar({
    required this.autoReload,
    required this.onAutoReloadChanged,
    required this.charCount,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      color: const Color(0xFFF2E9DA),
      child: Row(
        children: [
          Switch(value: autoReload, onChanged: onAutoReloadChanged),
          const SizedBox(width: 4),
          Text(context.l10n.realtimePreview, style: const TextStyle(fontSize: 12)),
          const SizedBox(width: 16),
          Text(context.l10n.charCount(charCount), style: const TextStyle(fontSize: 12, color: Color(0xFF795548))),
          const Spacer(),
          FilledButton.tonal(onPressed: onSave, child: Text(context.l10n.saveDraft)),
        ],
      ),
    );
  }
}
