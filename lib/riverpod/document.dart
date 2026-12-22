import 'dart:io';

import 'package:dscan/config/config.dart';
import 'package:dscan/model/document.dart';
import 'package:dscan/model/documentpage.dart';
import 'package:dscan/service/database_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:path_provider/path_provider.dart';

enum ScanSource { gallery, camera }

final databaseProvider = Provider<DatabaseService>((ref) {
  throw UnimplementedError('DatabaseService must be overridden in main()');
});

final documentRiverpod =
    StateNotifierProvider<DocumentRiverpod, List<DocumentModel>>((ref) {
      return DocumentRiverpod(ref.watch(databaseProvider));
    });

class DocumentRiverpod extends StateNotifier<List<DocumentModel>> {
  final DatabaseService _db;

  DocumentRiverpod(this._db) : super(const []) {
    load();
  }

  void load() {
    state = _db.getAllDocuments();
  }

  DocumentModel? byId(int? id) {
    for (final doc in state) {
      if (doc.id == id) return doc;
    }
    return null;
  }

  Future<DocumentModel?> createRootDocument(
    ScanSource source,
    List<String> imagePaths,
  ) async {
    if (imagePaths.isEmpty) return null;

    final now = DateTime.now();
    final id = _db.nextId();

    final pages = <DocumentPageModel>[];
    for (var i = 0; i < imagePaths.length; i++) {
      final savedPath = await persistScanFile(id, imagePaths[i], i);
      pages.add(
        DocumentPageModel(
          documentId: id,
          path: savedPath,
          pageNumber: i + 1,
          createdAt: now,
        ),
      );
    }

    final doc = DocumentModel(
      id: id,
      name: defaultName(source, now),
      path: pages.first.path,
      createdAt: now,
    );
    doc.pages.addAll(pages);

    await _db.saveDocument(doc);
    state = [doc, ...state];

    ConfigGeneral.logger.d(
      'Root document saved: ${doc.name} (${doc.pages.length} pages)',
    );
    return doc;
  }

  Future<DocumentModel?> addChildPages(
    int rootId,
    List<String> imagePaths,
  ) async {
    final doc = byId(rootId);
    if (doc == null || imagePaths.isEmpty) return null;

    final now = DateTime.now();
    for (final imagePath in imagePaths) {
      final savedPath = await persistScanFile(
        doc.id!,
        imagePath,
        doc.pages.length,
      );
      doc.pages.add(
        DocumentPageModel(
          documentId: doc.id,
          path: savedPath,
          pageNumber: doc.pages.length + 1,
          createdAt: now,
        ),
      );
    }

    await _db.saveDocument(doc);
    state = [for (final d in state) d.id == doc.id ? doc : d];

    ConfigGeneral.logger.d(
      'Child pages added to ${doc.name} (${doc.pages.length} total)',
    );
    return doc;
  }

  Future<void> renameDocument(int id, String name) async {
    final old = byId(id);
    if (old == null || name.trim().isEmpty) return;
    final doc = DocumentModel(
      id: old.id,
      name: name.trim(),
      path: old.path,
      createdAt: old.createdAt,
      pages: old.pages,
    );
    await _db.saveDocument(doc);
    state = [for (final d in state) d.id == id ? doc : d];
  }

  Future<void> deleteDocument(int id) async {
    await _db.deleteDocument(id);
    try {
      final baseDir = await getApplicationDocumentsDirectory();
      final docDir = Directory(
        '${baseDir.path}/${ConfigGeneral.scanFolderName}/$id',
      );
      if (docDir.existsSync()) docDir.deleteSync(recursive: true);
    } catch (e) {
      ConfigGeneral.logger.w('Could not delete scan files: $e');
    }
    state = [...state]..removeWhere((doc) => doc.id == id);
  }

  Future<void> deletePages(int rootId, Set<int> pageNumbers) async {
    final doc = byId(rootId);
    if (doc == null || pageNumbers.isEmpty) return;

    final removed = doc.pages
        .where((page) => pageNumbers.contains(page.pageNumber))
        .toList();
    if (removed.isEmpty) return;

    final remaining = doc.pages
        .where((page) => !pageNumbers.contains(page.pageNumber))
        .toList();

    for (final page in removed) {
      try {
        final file = File(page.path);
        if (file.existsSync()) file.deleteSync();
      } catch (e) {
        ConfigGeneral.logger.w('Could not delete page file ${page.path}: $e');
      }
    }

    if (remaining.isEmpty) {
      await deleteDocument(rootId);
      return;
    }

    final pages = <DocumentPageModel>[];
    for (var i = 0; i < remaining.length; i++) {
      final page = remaining[i];
      pages.add(
        DocumentPageModel(
          id: page.id,
          documentId: page.documentId,
          path: page.path,
          pageNumber: i + 1,
          createdAt: page.createdAt,
        ),
      );
    }

    final updated = DocumentModel(
      id: doc.id,
      name: doc.name,
      path: pages.first.path,
      createdAt: doc.createdAt,
      pages: pages,
    );
    await _db.saveDocument(updated);
    state = [for (final d in state) d.id == rootId ? updated : d];

    ConfigGeneral.logger.d(
      'Deleted ${removed.length} page(s) from ${updated.name} (${pages.length} remaining)',
    );
  }

  String defaultName(ScanSource source, DateTime createdAt) =>
      '${source == ScanSource.camera ? 'CameraScan' : 'ImageScan'}'
      '_${createdAt.year}${_twoDigits(createdAt.month)}${_twoDigits(createdAt.day)}'
      '_${_twoDigits(createdAt.hour)}${_twoDigits(createdAt.minute)}${_twoDigits(createdAt.second)}';

  Future<String> persistScanFile(
    int docId,
    String sourcePath,
    int index,
  ) async {
    try {
      final src = File(sourcePath);
      if (!src.existsSync()) return sourcePath;

      final baseDir = await getApplicationDocumentsDirectory();
      final docDir = Directory(
        '${baseDir.path}/${ConfigGeneral.scanFolderName}/$docId',
      );
      if (!docDir.existsSync()) docDir.createSync(recursive: true);

      final ext = sourcePath.toLowerCase().endsWith('.png') ? '.png' : '.jpg';
      final dest =
          '${docDir.path}/page_${DateTime.now().millisecondsSinceEpoch}_$index$ext';
      return (await src.copy(dest)).path;
    } catch (e) {
      ConfigGeneral.logger.w('Failed to persist scan file $sourcePath: $e');
      return sourcePath;
    }
  }

  String _twoDigits(int value) => value.toString().padLeft(2, '0');
}
