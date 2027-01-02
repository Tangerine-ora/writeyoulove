import 'dart:convert';

import 'package:uuid/uuid.dart';

import '../app_db.dart';
import '../../models/document.dart';
import '../../models/doc_mode.dart';

/// 文档仓库 —— 基于 JSON 文件
class DocumentRepository {
  DocumentRepository._();
  static final DocumentRepository instance = DocumentRepository._();

  final _db = AppDb.instance;
  final _uuid = const Uuid();

  /// 示例文档固定 id，用来做新手引导和效果展示
  static const String demoDocId = 'demo-poem';

  Future<List<Document>> _all() => _db.loadAllDocuments();

  /// 首次启动预置一篇展示用文档；旧版示例会自动升级为新版
  Future<void> ensureDemoDocument() async {
    final all = await _all();
    final idx = all.indexWhere((d) => d.id == demoDocId);
    final now = DateTime.now().millisecondsSinceEpoch;
    if (idx < 0) {
      final doc = Document(
        id: demoDocId,
        title: '示例 · 碎裂之后，是新的光',
        docMode: DocMode.layout,
        createdAt: now,
        updatedAt: now,
      );
      doc.layoutContent = _demoLayoutHtml;
      doc.rawTextContent = _demoRawText;
      all.add(doc);
      await _db.saveAllDocuments(all);
      return;
    }
    // 旧版示例（纸上的光）自动替换成新版
    final existing = all[idx];
    if (existing.title.startsWith('示例') && !existing.layoutContent.contains('铺成一条回家的路')) {
      existing.title = '示例 · 碎裂之后，是新的光';
      existing.docMode = DocMode.layout;
      existing.layoutContent = _demoLayoutHtml;
      existing.rawTextContent = _demoRawText;
      existing.updatedAt = now;
      await _db.saveAllDocuments(all);
    }
  }

  static const String _demoLayoutHtml = '''
<page-setting bg="#FDF8F0">
<p style="text-align:center;font-family:SimSun, serif;font-size:26px;font-weight:600;margin-top:26px;letter-spacing:3px;">碎裂之后，是新的光</p>
<p style="text-align:center;font-size:12px;color:#8B5A2B;letter-spacing:2px;">四种效果演示 · 点一点试试</p>
<p style="text-align:center;margin-top:24px;line-height:2;">
<span class="wy-shatter">旧日的文字碎成尘埃，<br>像星屑落入河流，<br>每一片都带着余温，<br>在黑暗中缓缓散开。</span><span class="wy-after-shatter" style="color:#5D4533;">然后，新的句子从裂缝中升起，<br>一行一行，向上生长，<br>像春天的藤蔓攀过墙头，<br>把沉默的空白填满。</span>
</p>
<p style="text-indent:2em;margin-top:18px;">而<span class="wy-expand" data-mode="horizontal">横向铺开的故事<span class="wy-hidden" style="color:#8B5A2B;">，像风掠过原野，把远方的声音带到眼前</span></span>，把<span class="wy-expand" data-mode="vertical" data-expand-id="demo-v1">散落的词句</span>连成路。<span class="wy-hidden wy-hidden-block" data-expand-id="demo-v1" style="color:#7A6553;font-family:KaiTi, serif;">一行一行，铺成一条回家的路。</span></p>
</page-setting>
<page-break></page-break>
<page-setting bg="#F2E9DA">
<p style="text-align:center;font-family:SimSun, serif;font-size:20px;margin-top:36px;letter-spacing:2px;">翻页</p>
<p style="text-indent:2em;margin-top:24px;line-height:2;">翻过这一页，<br>不是结束，而是换一个位置重新开始——<br>字还在，光还在，<br>只是换了一种方式遇见你。</p>
<p style="text-indent:2em;text-align:right;color:#8B5A2B;margin-top:20px;">—— 翻页后，故事换一个位置继续</p>
</page-setting>
''';

  static final String _demoRawText = jsonEncode({
    'ops': [
      {'insert': '碎裂之后，是新的光\n'},
      {'insert': '四种效果演示 · 点一点试试\n\n'},
      {'insert': '旧日的文字碎成尘埃，像星屑落入河流，每一片都带着余温，在黑暗中缓缓散开。\n'},
      {'insert': '然后，新的句子从裂缝中升起，一行一行，向上生长，像春天的藤蔓攀过墙头，把沉默的空白填满。\n\n'},
      {'insert': '而横向铺开的故事，像风掠过原野，把远方的声音带到眼前。\n\n'},
      {'insert': '翻过这一页，不是结束，而是换一个位置重新开始——字还在，光还在，只是换了一种方式遇见你。\n'},
    ],
  });

  Future<List<Document>> listAll({DocMode? filterMode, bool? isPublished}) async {
    var list = await _all();
    if (filterMode != null) list = list.where((d) => d.docMode == filterMode).toList();
    if (isPublished != null) list = list.where((d) => d.isPublished == isPublished).toList();
    list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  Future<Document?> getById(String id) async {
    final list = await _all();
    for (final d in list) {
      if (d.id == id) return d;
    }
    return null;
  }

  Future<List<Document>> search(String keyword) async {
    final all = await _all();
    final kw = keyword.trim().toLowerCase();
    if (kw.isEmpty) return all;
    return all.where((d) {
      return d.title.toLowerCase().contains(kw) ||
          d.rawTextContent.toLowerCase().contains(kw) ||
          d.layoutContent.toLowerCase().contains(kw);
    }).toList();
  }

  Future<Document> create({required String title, DocMode docMode = DocMode.normalWrite}) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final doc = Document(
      id: _uuid.v4(),
      title: title.isEmpty ? '未命名文档' : title,
      docMode: docMode,
      createdAt: now,
      updatedAt: now,
    );
    if (docMode == DocMode.layout) {
      doc.layoutContent = '<page-setting bg="#FDF8F0"/><p>在此开始排版创作…</p>';
    }
    final all = await _all();
    all.add(doc);
    await _db.saveAllDocuments(all);
    return doc;
  }

  Future<void> save(Document doc) async {
    doc.updatedAt = DateTime.now().millisecondsSinceEpoch;
    final all = await _all();
    final idx = all.indexWhere((d) => d.id == doc.id);
    if (idx >= 0) {
      all[idx] = doc;
    } else {
      all.add(doc);
    }
    await _db.saveAllDocuments(all);
  }

  Future<void> delete(String id) async {
    final all = await _all();
    all.removeWhere((d) => d.id == id);
    await _db.saveAllDocuments(all);
  }

  Future<void> deleteBatch(List<String> ids) async {
    final all = await _all();
    all.removeWhere((d) => ids.contains(d.id));
    await _db.saveAllDocuments(all);
  }
}
