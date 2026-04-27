import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/word.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('dictionary.db');
    return _database!;
  }

  Future<Database> _initDB(String fileName) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, fileName);
    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE dictionary (
        id      INTEGER PRIMARY KEY AUTOINCREMENT,
        word    TEXT NOT NULL COLLATE NOCASE,
        meaning TEXT NOT NULL
      )
    ''');
    await db.execute('CREATE INDEX idx_word ON dictionary(word COLLATE NOCASE)');
  }

  // ── Seeding ──────────────────────────────────────────────────────────────────

  /// Returns true if the dictionary table already has rows.
  Future<bool> isSeeded() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) AS cnt FROM dictionary');
    return (result.first['cnt'] as int) > 0;
  }

  /// Reads the bundled JSON asset and bulk-inserts into SQLite.
  /// Should be called once on first launch.
  Future<int> seedFromAsset() async {
    final jsonString =
        await rootBundle.loadString('assets/dictionary.json');
    final List<dynamic> jsonList = json.decode(jsonString) as List<dynamic>;
    final words = jsonList
        .map((e) => Word.fromJson(e as Map<String, dynamic>))
        .toList();

    final db = await database;
    final batch = db.batch();
    for (final w in words) {
      batch.insert('dictionary', w.toMap()..remove('id'));
    }
    await batch.commit(noResult: true);
    return words.length;
  }

  // ── Search ───────────────────────────────────────────────────────────────────

  /// Full-text starts-with search on `word` column (case-insensitive).
  /// Falls back to contains-search when [query] has ≥ 2 chars.
  Future<List<Word>> search(String query) async {
    if (query.trim().isEmpty) return [];
    final db = await database;
    final q = query.trim().toLowerCase();

    // Starts-with hits first, then contains – unified via UNION
    final rows = await db.rawQuery('''
      SELECT * FROM (
        SELECT *, 0 AS rank FROM dictionary
          WHERE lower(word) LIKE ?
        UNION
        SELECT *, 1 AS rank FROM dictionary
          WHERE lower(word) LIKE ? AND lower(word) NOT LIKE ?
        UNION
        SELECT *, 2 AS rank FROM dictionary
          WHERE lower(meaning) LIKE ? AND lower(word) NOT LIKE ?
      )
      ORDER BY rank, word COLLATE NOCASE
      LIMIT 50
    ''', [
      '$q%',          // starts-with word
      '%$q%', '$q%',  // contains word (not already matched)
      '%$q%', '%$q%', // contains meaning
    ]);

    return rows.map(Word.fromMap).toList();
  }

  /// Fetch a single word by exact id.
  Future<Word?> getById(int id) async {
    final db = await database;
    final rows = await db.query('dictionary', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : Word.fromMap(rows.first);
  }

  /// Returns total word count.
  Future<int> wordCount() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) AS cnt FROM dictionary');
    return result.first['cnt'] as int;
  }
}
