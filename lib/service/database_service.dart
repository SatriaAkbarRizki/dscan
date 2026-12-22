import 'dart:convert';

import 'package:dscan/config/config.dart';
import 'package:dscan/model/document.dart';
import 'package:hive_flutter/hive_flutter.dart';

class DatabaseService {
  late final Box<String> _box;

  Future<void> init() async {
    await Hive.initFlutter();
    _box = await Hive.openBox<String>(ConfigGeneral.documentBoxName);
  }

  int nextId() {
    if (_box.isEmpty) return 1;
    final maxKey = _box.keys.cast<int>().reduce((a, b) => a > b ? a : b);
    return maxKey + 1;
  }

  List<DocumentModel> getAllDocuments() {
    final documents = _box.values
        .map(
          (raw) =>
              DocumentModel.fromJson(jsonDecode(raw) as Map<String, dynamic>),
        )
        .toList();
    documents.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return documents;
  }

  DocumentModel? getDocument(int id) {
    final raw = _box.get(id);
    if (raw == null) return null;
    return DocumentModel.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> saveDocument(DocumentModel doc) async {
    await _box.put(doc.id, jsonEncode(doc.toJson()));
  }

  Future<void> deleteDocument(int id) => _box.delete(id);
}
