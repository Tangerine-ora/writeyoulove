import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:provider/provider.dart';

import '../l10n/app_l10n.dart';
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
  // 自己的撤销/重做栈：每步存整份 Delta JSON，撤销时整份还原，格式不丢
  final List<String> _undoStack = [];
  final List<String> _redoStack = [];
  final ValueNotifier<bool> _canUndo = ValueNotifier(false);
  final ValueNotifier<bool> _canRedo = ValueNotifier(false);
  bool _applyingIndent = false;
  bool _restoring = false;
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
    _canUndo.dispose();
    _canRedo.dispose();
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
    _lastPlain = deltaToPlain(_controller.document.toDelta());
    _undoStack
      ..clear()
      ..add(_currentSnapshot());
    _syncHistoryButtons();
  }

  String _currentSnapshot() => jsonEncode(_controller.document.toDelta().toJson());

  void _syncHistoryButtons() {
    _canUndo.value = _undoStack.length > 1;
    _canRedo.value = _redoStack.isNotEmpty;
  }

  void _onDocChange() {
    final plain = deltaToPlain(_controller.document.toDelta());

    if (_restoring) {
      _lastPlain = plain;
      return;
    }

    if (_applyingIndent) {
      // 自动缩进是在本次输入之后补的，同步刷新栈顶，撤销时不会把缩进弄丢；
      // 但正在打拼音时不能刷新，否则拼音中间态会被写进撤销栈
      _lastPlain = plain;
      if (_undoStack.isNotEmpty && !_endsWithAsciiLetter(plain)) {
        _undoStack[_undoStack.length - 1] = _currentSnapshot();
      }
      return;
    }

    if (plain != _lastPlain) _recordHistory(plain);

    // 只有内容增多（输入/回车）才补缩进；删除时不要再补，否则缩进删不掉、光标被拉回
    final grew = plain.length > _lastPlain.length;
    _lastPlain = plain;
    if (grew) _scheduleAutoIndent();
  }

  /// 文档末尾总有一个换行，先去掉再判断"最后一个可见字符是不是英文字母"。
  /// 输入法打拼音时文档里就是拼音，这种中间态不能进撤销栈，
  /// 否则撤销一次只会退回"英语拼音"。
  static final RegExp _asciiTail = RegExp(r'[A-Za-z]$');

  bool _endsWithAsciiLetter(String plain) =>
      _asciiTail.hasMatch(plain.replaceAll(RegExp(r'\s+$'), ''));

  void _recordHistory(String plain) {
    if (_undoStack.isNotEmpty && _currentSnapshot() == _undoStack.last) return;
    if (_endsWithAsciiLetter(plain)) return; // 拼音中间态，等候选词上屏再记
    _pushSnapshot();
  }

  void _pushSnapshot() {
    final snapshot = _currentSnapshot();
    if (_undoStack.isNotEmpty && _undoStack.last == snapshot) return;
    _undoStack.add(snapshot);
    if (_undoStack.length > 300) _undoStack.removeAt(0);
    _redoStack.clear();
    _syncHistoryButtons();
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

    // 正在打拼音（文本末尾是英文字母）先不补缩进，避免把拼音当正文处理
    if (_endsWithAsciiLetter(plain)) return;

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
            // 撤销/重做用本页自己的栈（按字、拼音不单独占一步）；
            // 用 ValueListenableBuilder 只重建这两个按钮，避免每次敲字重建整页
            ValueListenableBuilder<bool>(
              valueListenable: _canUndo,
              builder: (context, can, _) => IconButton(
                icon: const Icon(Icons.undo),
                tooltip: context.l10n.undo,
                onPressed: can ? _undo : null,
              ),
            ),
            ValueListenableBuilder<bool>(
              valueListenable: _canRedo,
              builder: (context, can, _) => IconButton(
                icon: const Icon(Icons.redo),
                tooltip: context.l10n.redo,
                onPressed: can ? _redo : null,
              ),
            ),
            IconButton(icon: const Icon(Icons.swap_horiz), tooltip: context.l10n.switchToLayout, onPressed: _showModeSwitchToLayout),
          ],
        ),
        body: Column(
          children: [
            // 工具栏自带的 ↶ ↷ 走 Quill 内部历史，会和上面的按钮打架，关掉
            quill.QuillSimpleToolbar(
              controller: _controller,
              config: const quill.QuillSimpleToolbarConfig(showUndo: false, showRedo: false),
            ),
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
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.saved)));
    }
  }

  Future<void> _publish() async {
    await _save();
    await context.read<DocumentProvider>().publish(publish: true);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.published)));
    }
  }

  void _undo() {
    if (_undoStack.length < 2) return;
    _redoStack.add(_undoStack.removeLast());
    _restoreSnapshot(_undoStack.last);
  }

  void _redo() {
    if (_redoStack.isEmpty) return;
    final snapshot = _redoStack.removeLast();
    _undoStack.add(snapshot);
    _restoreSnapshot(snapshot);
  }

  void _restoreSnapshot(String snapshot) {
    _restoring = true;
    try {
      final delta = deltaFromJsonString(snapshot);
      _controller.document = quill.Document.fromDelta(delta);
      _lastPlain = deltaToPlain(delta);
      // 光标放到末尾，避免撤销后跳回文档开头
      final end = _controller.document.length - 1;
      _controller.updateSelection(
        TextSelection.collapsed(offset: end < 0 ? 0 : end),
        quill.ChangeSource.local,
      );
    } catch (_) {
      // 快照损坏就当这次撤销无效
    } finally {
      _restoring = false;
    }
    _syncHistoryButtons();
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
          Text(context.l10n.wordCount(wordCount), style: const TextStyle(fontSize: 12, color: Color(0xFF795548))),
          const Spacer(),
          FilledButton.tonal(onPressed: () async {
            final state = context.findAncestorStateOfType<_NormalWriterPageState>();
            await state?._save();
          }, child: Text(context.l10n.save)),
          const SizedBox(width: 8),
          FilledButton.tonal(onPressed: () async {
            final state = context.findAncestorStateOfType<_NormalWriterPageState>();
            await state?._publish();
          }, child: Text(context.l10n.publish)),
        ],
      ),
    );
  }
}
