import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/category.dart';
import '../models/note.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'notes_category.db');

    return openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // Bật foreign key support
    await db.execute('PRAGMA foreign_keys = ON');

    // Bảng categories
    await db.execute('''
      CREATE TABLE categories (
        id   INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT    NOT NULL UNIQUE
      )
    ''');

    // Bảng notes với foreign key → categories
    await db.execute('''
      CREATE TABLE notes (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        title       TEXT    NOT NULL,
        content     TEXT    NOT NULL,
        category_id INTEGER NOT NULL,
        created_at  INTEGER NOT NULL,
        updated_at  INTEGER NOT NULL,
        FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE CASCADE
      )
    ''');

    // Seed dữ liệu mặc định
    await db.insert('categories', {'name': 'Công việc'});
    await db.insert('categories', {'name': 'Cá nhân'});
    await db.insert('categories', {'name': 'Học tập'});
    await db.insert('categories', {'name': 'Ý tưởng'});
  }

  // ─────────────── CATEGORIES ───────────────

  Future<int> insertCategory(Category cat) async {
    final db = await database;
    return db.insert('categories', cat.toMap(),
        conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<List<Category>> getAllCategories() async {
    final db = await database;
    final maps = await db.query('categories', orderBy: 'name ASC');
    return maps.map((m) => Category.fromMap(m)).toList();
  }

  Future<int> updateCategory(Category cat) async {
    final db = await database;
    return db.update('categories', cat.toMap(),
        where: 'id = ?', whereArgs: [cat.id]);
  }

  Future<int> deleteCategory(int id) async {
    final db = await database;
    // CASCADE sẽ tự xóa notes liên quan
    return db.delete('categories', where: 'id = ?', whereArgs: [id]);
  }

  // ─────────────── NOTES ────────────────────

  Future<int> insertNote(Note note) async {
    final db = await database;
    await db.execute('PRAGMA foreign_keys = ON');
    return db.insert('notes', note.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Lấy tất cả ghi chú, JOIN với categories để có category_name
  Future<List<Note>> getAllNotes({int? categoryId}) async {
    final db = await database;
    await db.execute('PRAGMA foreign_keys = ON');
    final String whereClause =
        categoryId != null ? 'WHERE n.category_id = ?' : '';
    final List<Object?> args = categoryId != null ? [categoryId] : [];

    final maps = await db.rawQuery('''
      SELECT n.*, c.name AS category_name
      FROM notes n
      INNER JOIN categories c ON n.category_id = c.id
      $whereClause
      ORDER BY n.updated_at DESC
    ''', args);

    return maps.map((m) => Note.fromMap(m)).toList();
  }

  Future<int> updateNote(Note note) async {
    final db = await database;
    await db.execute('PRAGMA foreign_keys = ON');
    return db.update('notes', note.toMap(),
        where: 'id = ?', whereArgs: [note.id]);
  }

  Future<int> deleteNote(int id) async {
    final db = await database;
    return db.delete('notes', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> getNoteCountByCategory(int categoryId) async {
    final db = await database;
    final result = await db.rawQuery(
        'SELECT COUNT(*) as count FROM notes WHERE category_id = ?',
        [categoryId]);
    return Sqflite.firstIntValue(result) ?? 0;
  }
}
