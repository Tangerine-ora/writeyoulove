import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../db/repositories/document_repository.dart';
import '../l10n/app_l10n.dart';
import '../models/document.dart';
import '../models/doc_mode.dart';
import '../providers/document_provider.dart';
import '../providers/draft_list_provider.dart';
import '../providers/preferences_provider.dart';
import 'document_editor_router.dart';
import 'preferences_page.dart';
import 'published_page.dart';

/// 草稿箱 + 已发布作品合并页
class DraftListPage extends StatefulWidget {
  const DraftListPage({super.key});

  @override
  State<DraftListPage> createState() => _DraftListPageState();
}

class _DraftListPageState extends State<DraftListPage> {
  final Set<String> _selected = {};
  bool _selectMode = false;
  List<Document> _publishedDocs = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _bootstrap();
    });
  }

  /// 启动流程：每一步单独兜错，避免某一环失败把后续（语言选择、引导）全部吞掉
  Future<void> _bootstrap() async {
    try {
      await _maybeChooseLanguage();
      if (!mounted) return;
      // 预置示例文档（已存在则跳过）
      await DocumentRepository.instance.ensureDemoDocument();
      if (!mounted) return;
      context.read<DraftListProvider>().refresh();
      _loadPublished();
      await _maybeShowOnboarding();
    } catch (e) {
      debugPrint('WriteYouLove 启动步骤失败: $e');
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text('启动失败：$e')),
      );
    }
  }

  /// 首次打开先让用户选界面语言，之后可在设置里更换
  Future<void> _maybeChooseLanguage() async {
    final prefs = context.read<PreferencesProvider>();
    for (var i = 0; i < 12 && prefs.loading; i++) {
      await Future.delayed(const Duration(milliseconds: 150));
    }
    if (!mounted || prefs.languageChosen) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: AlertDialog(
          title: Text(ctx.l10n.chooseLanguageTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                ctx.l10n.chooseLanguageHint,
                style: const TextStyle(fontSize: 12, color: Color(0xFF795548)),
              ),
              const SizedBox(height: 16),
              _langOption(ctx, 'zh', '中文', ctx.l10n.chooseLanguageZhDesc),
              const SizedBox(height: 8),
              _langOption(ctx, 'ms', 'Bahasa Melayu', ctx.l10n.chooseLanguageMsDesc),
            ],
          ),
        ),
      ),
    );
  }

  Widget _langOption(BuildContext ctx, String code, String title, String subtitle) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        side: const BorderSide(color: Color(0xFFE6D8C3)),
        foregroundColor: const Color(0xFF3E2723),
        alignment: Alignment.centerLeft,
      ),
      onPressed: () async {
        await ctx.read<PreferencesProvider>().updatePrefs((p) {
          p.languageCode = code;
          p.languageChosen = true;
          return p;
        });
        if (ctx.mounted) Navigator.pop(ctx);
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(subtitle, style: const TextStyle(fontSize: 11, color: Color(0xFF795548))),
        ],
      ),
    );
  }

  /// 首次启动自动展示新手引导，之后可通过顶栏 ? 再次打开
  Future<void> _maybeShowOnboarding() async {
    final prefs = context.read<PreferencesProvider>();
    for (var i = 0; i < 12 && prefs.loading; i++) {
      await Future.delayed(const Duration(milliseconds: 150));
    }
    if (!mounted || prefs.onboardingDone) return;
    await _showGuide();
    if (!mounted) return;
    // 弹窗关闭后再记标记，避免弹窗异常时永远不再出现
    await prefs.updatePrefs((p) => p..onboardingDone = true);
  }

  Future<bool> _showGuide() async {
    final openDemo = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.l10n.guideTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _GuideLine(
              icon: Icons.edit_note,
              title: ctx.l10n.guideModesTitle,
              desc: ctx.l10n.guideModesDesc,
            ),
            const SizedBox(height: 14),
            _GuideLine(
              icon: Icons.auto_awesome,
              title: ctx.l10n.guideEffectTitle,
              desc: ctx.l10n.guideEffectDesc,
            ),
            const SizedBox(height: 14),
            _GuideLine(
              icon: Icons.menu_book,
              title: ctx.l10n.guidePublishTitle,
              desc: ctx.l10n.guidePublishDesc,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.l10n.guideBrowse)),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.l10n.guideOpenDemo)),
        ],
      ),
    );
    if (openDemo == true) {
      await _openDemoDocument();
      return true;
    }
    return false;
  }

  Future<void> _openDemoDocument() async {
    await context.read<DocumentProvider>().load(DocumentRepository.demoDocId);
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const DocumentEditorRouter()),
    ).then((_) {
      if (!mounted) return;
      context.read<DraftListProvider>().refresh();
      _loadPublished();
    });
  }

  Future<void> _loadPublished() async {
    final docs = await DocumentRepository.instance.listAll(isPublished: true);
    if (!mounted) return;
    setState(() {
      _publishedDocs = docs.where((d) => d.docMode == DocMode.layout).toList();
    });
  }

  void _openSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const PreferencesPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = context.watch<DraftListProvider>();
    final drafts = list.docs.where((d) => !d.isPublished).toList();

    return Scaffold(
      appBar: AppBar(
        title: _selectMode
            ? Text(context.l10n.selectedCount(_selected.length))
            : const Text('WriteYouLove'),
        centerTitle: false,
        actions: [
          if (_selectMode)
            IconButton(
              icon: const Icon(Icons.delete),
              tooltip: context.l10n.batchDelete,
              onPressed: _selected.isEmpty
                  ? null
                  : () async {
                      await context.read<DraftListProvider>().deleteBatch(_selected.toList());
                      setState(() {
                        _selected.clear();
                        _selectMode = false;
                      });
                      _loadPublished();
                    },
            ),
          if (!_selectMode) ...[
            IconButton(
              icon: const Icon(Icons.help_outline),
              tooltip: context.l10n.help,
              onPressed: _showGuide,
            ),
            IconButton(
              icon: const Icon(Icons.filter_list),
              tooltip: context.l10n.filterSearch,
              onPressed: _showFilterSheet,
            ),
            // 头像 → 设置页
            Padding(
              padding: const EdgeInsets.only(right: 12, left: 2),
              child: GestureDetector(
                onTap: _openSettings,
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFF8B5A2B),
                  ),
                  child: const Icon(Icons.person, color: Colors.white, size: 20),
                ),
              ),
            ),
          ],
          if (_selectMode)
            IconButton(
              icon: const Icon(Icons.close),
              tooltip: context.l10n.exitSelect,
              onPressed: () => setState(() {
                _selected.clear();
                _selectMode = false;
              }),
            ),
        ],
      ),
      floatingActionButton: _selectMode
          ? null
          : FloatingActionButton(
              onPressed: _showNewModeSheet,
              child: const Icon(Icons.add),
            ),
      body: list.loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.only(bottom: 90),
              children: [
                _buildActiveFilterChip(),
                if (_publishedDocs.isNotEmpty) ...[
                  _sectionHeader(context.l10n.sectionPublished),
                  _buildPublishedStrip(),
                ],
                _sectionHeader(context.l10n.sectionDrafts),
                if (drafts.isEmpty)
                  _buildEmpty()
                else
                  for (final doc in drafts)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: _buildDocCard(doc),
                    ),
              ],
            ),
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
      child: Row(
        children: [
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'Songti SC',
              fontFamilyFallback: ['SimSun', 'Source Han Serif SC', 'Noto Serif SC', 'serif'],
              fontSize: 15,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
              color: Color(0xFF8B5A2B),
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(child: Divider()),
        ],
      ),
    );
  }

  // =====================================
  // 已发布作品：横向错位卡片
  // =====================================

  Widget _buildPublishedStrip() {
    return SizedBox(
      height: 208,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _publishedDocs.length,
        itemBuilder: (ctx, i) {
          // 奇偶错位，形成错踪感
          final isEven = i.isEven;
          return Padding(
            padding: EdgeInsets.only(
              right: 12,
              top: isEven ? 12 : 0,
              bottom: isEven ? 0 : 12,
            ),
            child: _buildPublishedCard(_publishedDocs[i]),
          );
        },
      ),
    );
  }

  Widget _buildPublishedCard(Document doc) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => PublishedReaderPage(doc: doc)),
      ),
      child: Container(
        width: 148,
        decoration: BoxDecoration(
          color: const Color(0xFFFFFDF8),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE6D8C3)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF8B5A2B).withOpacity(0.10),
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 3,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      const Color(0xFF8B5A2B).withOpacity(0.16),
                      const Color(0xFFC89B5B).withOpacity(0.24),
                      const Color(0xFFF2E9DA).withOpacity(0.4),
                    ],
                  ),
                ),
                child: Center(
                  child: Icon(
                    Icons.menu_book,
                    size: 30,
                    color: const Color(0xFF8B5A2B).withOpacity(0.35),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _layoutPreview(doc),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: const Color(0xFF3E2723).withOpacity(0.4),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    doc.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF3E2723),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _layoutPreview(Document doc) {
    var s = doc.layoutContent;
    s = s.replaceAll(RegExp(r'<[^>]+>'), '');
    s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (s.length > 30) s = s.substring(0, 30);
    return s.isEmpty ? context.l10n.noSummary : s;
  }

  // =====================================
  // 筛选 + 搜索 BottomSheet
  // =====================================

  Widget _buildActiveFilterChip() {
    final list = context.watch<DraftListProvider>();
    final l10n = context.l10n;
    final chips = <Widget>[];
    if (list.modeFilter != null) {
      chips.add(_activeChip(l10n.filterChip(list.modeFilter!.labelFor(l10n)), () => list.setModeFilter(null)));
    }
    if (list.keyword.trim().isNotEmpty) {
      chips.add(_activeChip(l10n.searchChip(list.keyword.trim()), () => list.setKeyword('')));
    }
    if (chips.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Wrap(spacing: 8, runSpacing: 6, children: chips),
    );
  }

  Widget _activeChip(String text, VoidCallback onClear) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF8B5A2B).withOpacity(0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(text, style: const TextStyle(fontSize: 12, color: Color(0xFF8B5A2B))),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: onClear,
            child: const Icon(Icons.close, size: 14, color: Color(0xFF8B5A2B)),
          ),
        ],
      ),
    );
  }

  Future<void> _showFilterSheet() async {
    final list = context.read<DraftListProvider>();
    final current = list.modeFilter;
    final kwCtrl = TextEditingController(text: list.keyword);

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Row(
                    children: [
                      Text(ctx.l10n.filterSearch, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF3E2723))),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: TextField(
                    controller: kwCtrl,
                    decoration: InputDecoration(
                      hintText: ctx.l10n.searchHint,
                      prefixIcon: const Icon(Icons.search, size: 20),
                      isDense: true,
                      border: const OutlineInputBorder(),
                    ),
                    onChanged: list.setKeyword,
                  ),
                ),
                _filterOption(ctx.l10n.filterAll, null, current, Icons.all_inclusive),
                _filterOption(ctx.l10n.modeNormal, DocMode.normalWrite, current, Icons.edit_note),
                _filterOption(ctx.l10n.modeLayout, DocMode.layout, current, Icons.picture_as_pdf),
                _filterOption(ctx.l10n.modeDev, DocMode.developer, current, Icons.code),
                const SizedBox(height: 12),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _filterOption(String label, DocMode? mode, DocMode? current, IconData icon) {
    final selected = mode == current;
    return ListTile(
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF8B5A2B) : const Color(0xFF8B5A2B).withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: selected ? Colors.white : const Color(0xFF8B5A2B), size: 20),
      ),
      title: Text(label, style: TextStyle(fontWeight: selected ? FontWeight.w600 : FontWeight.normal)),
      trailing: selected ? const Icon(Icons.check, color: Color(0xFF8B5A2B)) : null,
      onTap: () {
        context.read<DraftListProvider>().setModeFilter(mode);
        Navigator.pop(context);
      },
    );
  }

  // =====================================
  // 新建：先弹模式 → 再弹标题
  // =====================================

  Future<void> _showNewModeSheet() async {
    final picked = await showModalBottomSheet<DocMode>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Row(
                  children: [
                    Text(ctx.l10n.modePickTitle, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF3E2723))),
                    const Spacer(),
                    IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                  ],
                ),
              ),
              _modeOption(DocMode.normalWrite, Icons.edit_note, ctx.l10n.modeNormal, ctx.l10n.modeNormalDesc),
              _modeOption(DocMode.layout, Icons.picture_as_pdf, ctx.l10n.modeLayout, ctx.l10n.modeLayoutDesc),
              _modeOption(DocMode.developer, Icons.code, ctx.l10n.modeDev, ctx.l10n.modeDevDesc),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );

    if (picked == null || !mounted) return;
    await _showNewTitleDialog(picked);
  }

  Widget _modeOption(DocMode mode, IconData icon, String title, String subtitle) {
    final color = switch (mode) {
      DocMode.normalWrite => const Color(0xFF8B5A2B),
      DocMode.layout => const Color(0xFFC89B5B),
      DocMode.developer => const Color(0xFF6C8E6A),
    };
    return ListTile(
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, color: color),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12, color: Color(0xFF795548))),
      onTap: () => Navigator.pop(context, mode),
    );
  }

  Future<void> _showNewTitleDialog(DocMode mode) async {
    final nameCtrl = TextEditingController();
    final color = switch (mode) {
      DocMode.normalWrite => const Color(0xFF8B5A2B),
      DocMode.layout => const Color(0xFFC89B5B),
      DocMode.developer => const Color(0xFF6C8E6A),
    };

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(ctx.l10n.enterTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(6)),
              child: Text(ctx.l10n.modePrefix + mode.labelFor(ctx.l10n), style: TextStyle(fontSize: 12, color: color)),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: nameCtrl,
              autofocus: true,
              decoration: InputDecoration(
                labelText: ctx.l10n.docTitleLabel,
                hintText: ctx.l10n.untitled,
                border: const OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _createAndClose(ctx, nameCtrl, mode),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.l10n.cancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: color),
            onPressed: () => _createAndClose(ctx, nameCtrl, mode),
            child: Text(ctx.l10n.create),
          ),
        ],
      ),
    );
  }

  Future<void> _createAndClose(BuildContext ctx, TextEditingController nameCtrl, DocMode mode) async {
    Navigator.pop(ctx);
    if (!mounted) return;
    final title = nameCtrl.text.trim().isEmpty ? context.l10n.untitled : nameCtrl.text.trim();
    try {
      await context.read<DocumentProvider>().createNew(title: title, docMode: mode);
    } catch (e) {
      debugPrint('创建文档失败: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('创建失败：$e')));
      return;
    }
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const DocumentEditorRouter()),
    ).then((_) {
      if (!mounted) return;
      context.read<DraftListProvider>().refresh();
      _loadPublished();
    });
  }

  // =====================================
  // 草稿卡片 / 空态 / 工具方法
  // =====================================

  Widget _buildDocCard(Document doc) {
    final selected = _selected.contains(doc.id);
    final color = switch (doc.docMode) {
      DocMode.normalWrite => const Color(0xFF8B5A2B),
      DocMode.layout => const Color(0xFFC89B5B),
      DocMode.developer => const Color(0xFF6C8E6A),
    };
    final icon = switch (doc.docMode) {
      DocMode.normalWrite => Icons.edit_note,
      DocMode.layout => Icons.picture_as_pdf,
      DocMode.developer => Icons.code,
    };

    return Card(
      color: selected ? const Color(0xFFF2E9DA) : null,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onLongPress: () {
          setState(() => _selectMode = true);
          _selected.add(doc.id);
        },
        onTap: () async {
          if (_selectMode) {
            setState(() {
              if (selected) {
                _selected.remove(doc.id);
                if (_selected.isEmpty) _selectMode = false;
              } else {
                _selected.add(doc.id);
              }
            });
          } else {
            await context.read<DocumentProvider>().load(doc.id);
            if (!mounted) return;
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const DocumentEditorRouter()),
            ).then((_) {
              if (!mounted) return;
              context.read<DraftListProvider>().refresh();
              _loadPublished();
            });
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(doc.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF3E2723))),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(color: const Color(0xFFD7C4A8).withOpacity(0.3), borderRadius: BorderRadius.circular(4)),
                          child: Text(context.l10n.draftBadge, style: const TextStyle(fontSize: 11, color: Color(0xFF795548))),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(_previewOf(doc), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: Color(0xFF795548))),
                    const SizedBox(height: 4),
                    Text('${doc.docMode.labelFor(context.l10n)} · ${_fmtTime(doc.updatedAt)}', style: const TextStyle(fontSize: 11, color: Color(0xFF795548))),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.inbox, size: 64, color: Color(0xFFD7C4A8)),
            const SizedBox(height: 12),
            Text(context.l10n.emptyDrafts, style: TextStyle(color: Colors.grey.shade600)),
          ],
        ),
      ),
    );
  }

  String _previewOf(Document doc) {
    switch (doc.docMode) {
      case DocMode.normalWrite:
        final t = _plainText(doc.rawTextContent);
        return t.isEmpty ? context.l10n.emptyContent : t;
      case DocMode.layout:
        final t = _plainText(doc.layoutContent);
        return t.isEmpty ? context.l10n.layoutChars(doc.layoutContent.length) : t;
      case DocMode.developer:
        final t = _plainText(doc.devContent);
        return t.isEmpty ? context.l10n.devChars(doc.devContent.length) : t;
    }
  }

  /// 把 Delta JSON / HTML 转成纯文字摘要，避免列表里显示代码
  String _plainText(String raw) {
    if (raw.trim().isEmpty) return '';
    var text = raw;
    if (raw.trimLeft().startsWith('{')) {
      try {
        final data = jsonDecode(raw);
        if (data is Map && data['ops'] is List) {
          final buf = StringBuffer();
          for (final op in data['ops'] as List) {
            if (op is Map && op['insert'] is String) buf.write(op['insert']);
          }
          text = buf.toString();
        }
      } catch (_) {
        // 不是合法 JSON 就按普通文本处理
      }
    }
    text = text.replaceAll(RegExp(r'<[^>]+>'), ' ');
    text = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    return text;
  }

  String _fmtTime(int ms) {
    final dt = DateTime.fromMillisecondsSinceEpoch(ms);
    final now = DateTime.now();
    if (dt.year == now.year && dt.month == now.month && dt.day == now.day) {
      return context.l10n.todayAt('${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}');
    }
    return '${dt.year}-${dt.month}-${dt.day}';
  }
}

/// 新手引导里的一行说明
class _GuideLine extends StatelessWidget {
  const _GuideLine({required this.icon, required this.title, required this.desc});

  final IconData icon;
  final String title;
  final String desc;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: const Color(0xFF8B5A2B).withOpacity(0.12),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, size: 18, color: const Color(0xFF8B5A2B)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF3E2723))),
              const SizedBox(height: 2),
              Text(desc, style: const TextStyle(fontSize: 12, height: 1.5, color: Color(0xFF7A6553))),
            ],
          ),
        ),
      ],
    );
  }
}
