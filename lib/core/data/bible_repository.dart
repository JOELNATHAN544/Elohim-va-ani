import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../models/verse.dart';

/// Read access to Bible text. UI code depends on this interface only, so the
/// data source (local SQLite today, maybe a server later) can change freely.
abstract class BibleRepository {
  Future<List<Verse>> chapter({
    required String translation,
    required int book,
    required int chapter,
  });

  Future<Verse?> verse({
    required String translation,
    required int book,
    required int chapter,
    required int verse,
  });
}

/// Bible text stored in a SQLite database bundled as an asset.
class SqliteBibleRepository implements BibleRepository {
  SqliteBibleRepository._(this._db);

  final Database _db;

  static const _assetPath = 'assets/db/bible.db';
  static const _fileName = 'bible.db';

  /// Copies the bundled database to the app's storage on first run, then opens it.
  static Future<SqliteBibleRepository> open() async {
    final dir = await getDatabasesPath();
    final target = p.join(dir, _fileName);

    if (!await File(target).exists()) {
      await Directory(dir).create(recursive: true);
      final data = await rootBundle.load(_assetPath);
      await File(target).writeAsBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        flush: true,
      );
    }
    return SqliteBibleRepository._(await openDatabase(target, readOnly: true));
  }

  @override
  Future<List<Verse>> chapter({
    required String translation,
    required int book,
    required int chapter,
  }) async {
    final rows = await _db.query(
      'verses',
      where: 'translation = ? AND book = ? AND chapter = ?',
      whereArgs: [translation, book, chapter],
      orderBy: 'verse',
    );
    return rows.map(Verse.fromMap).toList();
  }

  @override
  Future<Verse?> verse({
    required String translation,
    required int book,
    required int chapter,
    required int verse,
  }) async {
    final rows = await _db.query(
      'verses',
      where: 'translation = ? AND book = ? AND chapter = ? AND verse = ?',
      whereArgs: [translation, book, chapter, verse],
      limit: 1,
    );
    return rows.isEmpty ? null : Verse.fromMap(rows.first);
  }
}
