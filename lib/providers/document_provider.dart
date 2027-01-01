import 'package:flutter/foundation.dart';

import '../db/repositories/document_repository.dart';
import '../models/document.dart';
import '../models/doc_mode.dart';

/// 当前编辑文档 Provider
class DocumentProvider with ChangeNotifier {
  Document? _current;
  bool _loading = false;

  Document? get current => _current;
  bool get loading => _loading;
  bool get hasDocument => _current != null;

  Future<void> load(String id) async {
    _loading = true;
    notifyListeners();
    _current = await DocumentRepository.instance.getById(id);
    _loading = false;
    notifyListeners();
  }

  Future<void> createNew({
    required String title,
    DocMode docMode = DocMode.normalWrite,
  }) async {
    _loading = true;
    notifyListeners();
    _current = await DocumentRepository.instance.create(
      title: title,
      docMode: docMode,
    );
    _loading = false;
    notifyListeners();
  }

  Future<void> saveCurrent({String? newContent}) async {
    if (_current == null) return;
    if (newContent != null) _current!.setCurrentContent(newContent);
    _current!.updatedAt = DateTime.now().millisecondsSinceEpoch;
    await DocumentRepository.instance.save(_current!);
    notifyListeners();
  }

  Future<void> switchMode(DocMode newMode) async {
    if (_current == null || _current!.docMode == newMode) return;
    _current!.docMode = newMode;
    _current!.updatedAt = DateTime.now().millisecondsSinceEpoch;
    await DocumentRepository.instance.save(_current!);
    notifyListeners();
  }

  /// 显式写入排版内容 —— 不受当前 docMode 影响
  Future<void> setLayoutContent(String content) async {
    if (_current == null) return;
    _current!.layoutContent = content;
    _current!.updatedAt = DateTime.now().millisecondsSinceEpoch;
    await DocumentRepository.instance.save(_current!);
    notifyListeners();
  }

  /// 显式写入纯文本内容 —— 不受当前 docMode 影响
  Future<void> setRawTextContent(String content) async {
    if (_current == null) return;
    _current!.rawTextContent = content;
    _current!.updatedAt = DateTime.now().millisecondsSinceEpoch;
    await DocumentRepository.instance.save(_current!);
    notifyListeners();
  }

  Future<void> publish({bool publish = true}) async {
    if (_current == null) return;
    _current!.isPublished = publish;
    _current!.updatedAt = DateTime.now().millisecondsSinceEpoch;
    await DocumentRepository.instance.save(_current!);
    notifyListeners();
  }

  void clear() {
    _current = null;
    notifyListeners();
  }
}
