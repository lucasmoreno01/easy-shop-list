import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();

  Future<Database>? _databaseFuture;

  Future<Database> database() {
    return _databaseFuture ??= _openDatabase();
  }

  Future<String?> getSetting(String key) async {
    final rows = await (await database()).query(
      'app_metadata',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['value'] as String?;
  }

  Future<void> setSetting(String key, String value) async {
    await (await database()).insert(
      'app_metadata',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Database> _openDatabase() async {
    final path = p.join(await getDatabasesPath(), 'easy_shop_list.sqlite');
    final db = await openDatabase(
      path,
      version: 2,
      onConfigure: (database) => database.execute('PRAGMA foreign_keys = ON'),
      onCreate: (database, version) async {
        await database.execute('''
          CREATE TABLE shopping_lists (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            total_price REAL NOT NULL DEFAULT 0,
            deleted_at TEXT,
            position INTEGER NOT NULL DEFAULT 0
          )
        ''');
        await database.execute('''
          CREATE TABLE shopping_items (
            id TEXT PRIMARY KEY,
            list_id TEXT NOT NULL,
            name TEXT NOT NULL,
            quantity INTEGER NOT NULL,
            price REAL,
            bought INTEGER NOT NULL DEFAULT 0,
            FOREIGN KEY (list_id) REFERENCES shopping_lists(id) ON DELETE CASCADE
          )
        ''');
        await database.execute(
          'CREATE INDEX shopping_items_list_status '
          'ON shopping_items(list_id, bought)',
        );
        await database.execute('''
          CREATE TABLE app_metadata (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )
        ''');
      },
      onUpgrade: (database, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await database.execute('DROP INDEX IF EXISTS shopping_items_list');
          await database.execute(
            'CREATE INDEX shopping_items_list_status '
            'ON shopping_items(list_id, bought)',
          );
        }
      },
    );

    return db;
  }
}
