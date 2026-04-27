import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/category.dart';
import '../models/expense.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('expenses.db');
    return _database!;
  }

  Future<Database> _initDB(String fileName) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, fileName);
    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE categories (
        id   INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE expenses (
        id         INTEGER PRIMARY KEY AUTOINCREMENT,
        amount     REAL    NOT NULL,
        note       TEXT    NOT NULL,
        categoryId INTEGER NOT NULL,
        FOREIGN KEY (categoryId) REFERENCES categories (id)
      )
    ''');

    // Seed default categories
    final batch = db.batch();
    for (final name in [
      'Ăn uống',
      'Di chuyển',
      'Mua sắm',
      'Giải trí',
      'Sức khoẻ',
      'Khác',
    ]) {
      batch.insert('categories', {'name': name});
    }
    await batch.commit(noResult: true);
  }

  // ── Categories ───────────────────────────────────────────────────────────────

  Future<List<Category>> getAllCategories() async {
    final db = await database;
    final rows = await db.query('categories', orderBy: 'id ASC');
    return rows.map(Category.fromMap).toList();
  }

  Future<int> insertCategory(Category cat) async {
    final db = await database;
    return db.insert('categories', cat.toMap()..remove('id'));
  }

  Future<void> updateCategory(Category cat) async {
    final db = await database;
    await db.update('categories', cat.toMap(),
        where: 'id = ?', whereArgs: [cat.id]);
  }

  Future<void> deleteCategory(int id) async {
    final db = await database;
    await db.delete('categories', where: 'id = ?', whereArgs: [id]);
  }

  // ── Expenses ─────────────────────────────────────────────────────────────────

  Future<List<Expense>> getAllExpenses() async {
    final db = await database;
    final rows = await db.query('expenses', orderBy: 'id DESC');
    return rows.map(Expense.fromMap).toList();
  }

  Future<List<Expense>> getExpensesByCategory(int categoryId) async {
    final db = await database;
    final rows = await db.query('expenses',
        where: 'categoryId = ?',
        whereArgs: [categoryId],
        orderBy: 'id DESC');
    return rows.map(Expense.fromMap).toList();
  }

  Future<int> insertExpense(Expense expense) async {
    final db = await database;
    return db.insert('expenses', expense.toMap()..remove('id'));
  }

  Future<void> updateExpense(Expense expense) async {
    final db = await database;
    await db.update('expenses', expense.toMap(),
        where: 'id = ?', whereArgs: [expense.id]);
  }

  Future<void> deleteExpense(int id) async {
    final db = await database;
    await db.delete('expenses', where: 'id = ?', whereArgs: [id]);
  }

  /// Returns a map of {categoryId: totalAmount} for every category.
  Future<Map<int, double>> getTotalByCategory() async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT categoryId, SUM(amount) as total FROM expenses GROUP BY categoryId',
    );
    return {
      for (final r in rows)
        (r['categoryId'] as int): (r['total'] as num).toDouble(),
    };
  }

  /// Grand total of all expenses.
  Future<double> getGrandTotal() async {
    final db = await database;
    final result =
        await db.rawQuery('SELECT SUM(amount) as total FROM expenses');
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }
}
