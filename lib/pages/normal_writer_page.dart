import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:dart_quill_delta/dart_quill_delta.dart';
import 'package:provider/provider.dart';

import '../models/document.dart';
import '../models/doc_mode.dart';
import '../providers/document_provider.dart';
import '../providers/preferences_provider.dart';
import '../services/delta_html_converter.dart';
import '../services/delta_utils.dart';
import '../services/export_service.dart';
import '../services/word_counter.dart' show WordCounter;
import 'mode_switch_dialog.dart';

/// 普通写作模式 —— flutter_quill 富文本编辑器
class NormalWriterPage extends StatefulWidget {
  const NormalWriterPage({super.key});
  @override
  State<NormalWriterPage> createState() => _NormalWriterPageState();
}

class _NormalWriterPageState extends State<NormalWriterPage> {
  late final quill.QuillController _controller;
  final List<String> _undoStack = [];
  final List<String> _redoStack = [];
  bool _applyingIndent = false;
  bool _autoIndentScheduled = false;
  String _lastPlain = '';

  @override
  void initState() {
    super.initState();
    _controller = quill.QuillController.basic();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadDocumentContent();
      _controller.addListener(_onDocChange);
    });
  }

  @override
  void dispose() {
    _controller.removeListener(_onDocChange);
    _controller.dispose();
    super.dispose();
  }

  void _loadDocumentContent() {
    final doc = context.read<DocumentProvider>().current!;
    if (doc.rawTextContent.trim().isEmpty) return;
    try {
      final delta = deltaFromJsonString(doc.rawTextContent);
      // quill 11.x 使用 QuillDocument 避免和我们的 Document 模型冲突
      final quillDoc = quill.Document.fromDelta(delta);
      _controller.document = quillDoc;
    } catch (_) {
      _controller.clear();
    }
  }

  void _onDocChange() {
    final delta = _controller.document.toDelta();
    final plain = deltaToPlain(delta);

    if (_applyingIndent) {
      _lastPlain = plain;
      return;
    }

    final currentDelta = jsonEncode(delta.toJson());
    if (_undoStack.isEmpty || _undoStack.last != currentDelta) {
      _undoStack.add(currentDelta);
      _redoStack.clear();
    }

    // 只有内容增多（输入/回车）才补缩进；删除时不要再补，否则缩进删不掉、光标被拉回
    final grew = plain.length > _lastPlain.length;
    _lastPlain = plain;
    if (grew) _scheduleAutoIndent();
  }

  /// 文档变更回调里直接改文档会与 Quill 内部更新冲突，放到微任务里做
  void _scheduleAutoIndent() {
    if (_autoIndentScheduled) return;
    _autoIndentScheduled = true;
    Future.microtask(() {
      _autoIndentScheduled = false;
      if (!mounted) return;
      _tryAutoIndent();
    });
  }

  void _tryAutoIndent() {
    final prefs = context.read<PreferencesProvider>();
    if (prefs.prefs == null || !prefs.prefs!.autoIndent) return;

    final sel = _controller.selection;
    if (!sel.isValid || !sel.isCollapsed) return;
    final pos = sel.baseOffset;
    if (pos <= 0) return;

    final plain = deltaToPlain(_controller.document.toDelta());
    if (pos > plain.length) return;

    // 当前段落起点
    final paraStart = pos == 0 ? 0 : plain.lastIndexOf('\n', pos - 1) + 1;
    final inPara = plain.substring(paraStart, pos);

    // 刚按回车（光标在新段落开头），或段落里刚敲下第一个字（含新建文档的第一行）
    final isNewLine = plain[pos - 1] == '\n';
    final isFirstChar = inPara.length == 1;
    if (!isNewLine && !isFirstChar) return;

    // 已缩进过就不重复加
    if (plain.startsWith('\u3000\u3000', paraStart)) return;

    _applyingIndent = true;
    try {
      _controller.replaceText(
        paraStart,
        0,
        '\u3000\u3000',
        TextSelection.collapsed(offset: pos + 2),
      );
    } finally {
      _applyingIndent = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final doc = context.watch<DocumentProvider>().current!;
    final prefs = context.watch<PreferencesProvider>();
    final wordCount = WordCounter.instance.count(content: doc.rawTextContent, mode: DocMode.normalWrite, rule: prefs.wordCountRule);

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
          title: Text(doc.title),
          actions: [
            IconButton(icon: const Icon(Icons.undo), tooltip: '撤销', onPressed: _undoStack.isNotEmpty ? _undo : null),
            IconButton(icon: const Icon(Icons.redo), tooltip: '重做', onPressed: _redoStack.isNotEmpty ? _redo : null),
            IconButton(icon: const Icon(Icons.swap_horiz), tooltip: '切换到排版模式', onPressed: _showModeSwitchToLayout),
          ],
        ),
        body: Column(
          children: [
            quill.QuillSimpleToolbar(controller: _controller),
            Expanded(child: quill.QuillEditor.basic(controller: _controller)),
            _FooterBar(wordCount: wordCount),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    final deltaJson = jsonEncode(_controller.document.toDelta().toJson());
    await context.read<DocumentProvider>().saveCurrent(newContent: deltaJson);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('已保存')));
    }
  }

  Future<void> _publish() async {
    await _save();
    await context.read<DocumentProvider>().publish(publish: true);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('已发布')));
    }
  }

  void _undo() {
    if (_undoStack.isEmpty) return;
    final currentDelta = jsonEncode(_controller.document.toDelta().toJson());
    _redoStack.add(currentDelta);
    final prev = _undoStack.removeLast();
    final delta = deltaFromJsonString(prev);
    _controller.document = quill.Document.fromDelta(delta);
  }

  void _redo() {
    if (_redoStack.isEmpty) return;
    final next = _redoStack.removeLast();
    final delta = deltaFromJsonString(next);
    _controller.document = quill.Document.fromDelta(delta);
    _undoStack.add(next);
  }

  Future<void> _showModeSwitchToLayout() async {
    final doc = context.read<DocumentProvider>().current!;
    final deltaJson = jsonEncode(_controller.document.toDelta().toJson());
    // 先把当前纯文本存回 rawTextContent
    await context.read<DocumentProvider>().saveCurrent(newContent: deltaJson);

    if (doc.layoutContent.trim().isNotEmpty) {
      final result = await showModeVersionConflictDialog(context);
      if (!mounted || result == null) return;
      if (result == ModeSwitchResult.cancel) return;
      if (result == ModeSwitchResult.regenerate) {
        final newLayout = DeltaHtmlConverter.instance.deltaToBasicHtml(deltaJson);
        // 必须显式写排版字段，不能走 saveCurrent（那会按当前模式写进纯文本）
        await context.read<DocumentProvider>().setLayoutContent(newLayout);
      }
    } else {
      // 首次切换：把纯文本内容生成为排版 HTML，否则排版编辑器是空白
      final newLayout = DeltaHtmlConverter.instance.deltaToBasicHtml(deltaJson);
      await context.read<DocumentProvider>().setLayoutContent(newLayout);
    }

    // 切换后由 DocumentEditorRouter 自动重建为排版编辑器，无需再 push 新路由
    await context.read<DocumentProvider>().switchMode(DocMode.layout);
  }
}

class _FooterBar extends StatelessWidget {
  final int wordCount;
  const _FooterBar({required this.wordCount});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      color: const Color(0xFFF2E9DA),
      child: Row(
        children: [
          Text('字数：$wordCount', style: const TextStyle(fontSize: 12, color: Color(0xFF795548))),
          const Spacer(),
          FilledButton.tonal(onPressed: () async {
            final state = context.findAncestorStateOfType<_NormalWriterPageState>();
            await state?._save();
          }, child: const Text('保存')),
          const SizedBox(width: 8),
          FilledButton.tonal(onPressed: () async {
            final state = context.findAncestorStateOfType<_NormalWriterPageState>();
            await state?._publish();
          }, child: const Text('发布')),
        ],
      ),
    );
  }
}
