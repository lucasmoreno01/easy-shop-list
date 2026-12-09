import 'package:easy_shop_list/core/storage/app_database.dart';
import 'package:easy_shop_list/features/list_items/models/my_lists_model.dart';
import 'package:sqflite/sqflite.dart';

class MyListsRepository {
  static const deletedListsRetention = Duration(days: 30);

  MyListsRepository();

  Future<Database> get _db => AppDatabase.instance.database();

  Future<List<ListModel>> getLists() async {
    final rows = await (await _db).query(
      'shopping_lists',
      where: 'deleted_at IS NULL',
      orderBy: 'position ASC',
    );
    return rows.map(_listFromRow).toList();
  }

  Future<void> saveLists(List<ListModel> lists) async {
    final db = await _db;
    await db.transaction((txn) async {
      for (var index = 0; index < lists.length; index++) {
        final list = lists[index];
        final values = _listToRow(
          list.copyWith(clearDeletedAt: true),
          position: index,
        );
        final existing = await txn.query(
          'shopping_lists',
          columns: ['id'],
          where: 'id = ?',
          whereArgs: [list.id],
          limit: 1,
        );
        if (existing.isEmpty) {
          await txn.insert('shopping_lists', values);
        } else {
          await txn.update(
            'shopping_lists',
            values,
            where: 'id = ?',
            whereArgs: [list.id],
          );
        }
      }

      final activeRows = await txn.query(
        'shopping_lists',
        columns: ['id'],
        where: 'deleted_at IS NULL',
      );
      final incomingIds = lists.map((list) => list.id).toSet();
      for (final row in activeRows) {
        final id = row['id'] as String;
        if (!incomingIds.contains(id)) {
          await txn.delete(
            'shopping_lists',
            where: 'id = ? AND deleted_at IS NULL',
            whereArgs: [id],
          );
        }
      }
    });
  }

  Future<List<ListModel>> getDeletedLists() async {
    final rows = await (await _db).query(
      'shopping_lists',
      where: 'deleted_at IS NOT NULL',
      orderBy: 'deleted_at DESC',
    );
    return rows.map(_listFromRow).toList();
  }

  Future<void> moveListToTrash(String id, DateTime deletedAt) async {
    final updated = await (await _db).update(
      'shopping_lists',
      {'deleted_at': deletedAt.toIso8601String()},
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [id],
    );
    if (updated == 0) throw StateError('Lista não encontrada.');
  }

  Future<void> restoreDeletedList(String id) async {
    final db = await _db;
    await db.transaction((txn) async {
      final position = await _nextPosition(txn);
      final updated = await txn.update(
        'shopping_lists',
        {'deleted_at': null, 'position': position},
        where: 'id = ? AND deleted_at IS NOT NULL',
        whereArgs: [id],
      );
      if (updated == 0) throw StateError('Lista não encontrada na lixeira.');
    });
  }

  Future<void> permanentlyDeleteList(String id) async {
    final deleted = await (await _db).delete(
      'shopping_lists',
      where: 'id = ? AND deleted_at IS NOT NULL',
      whereArgs: [id],
    );
    if (deleted == 0) throw StateError('Lista não encontrada na lixeira.');
  }

  Future<List<String>> purgeExpiredDeletedLists(DateTime cutoff) async {
    final db = await _db;
    return db.transaction((txn) async {
      final rows = await txn.query(
        'shopping_lists',
        columns: ['id', 'deleted_at'],
        where: 'deleted_at IS NOT NULL',
      );
      final expiredIds = <String>[];
      for (final row in rows) {
        final deletedAt = DateTime.tryParse(row['deleted_at'] as String? ?? '');
        if (deletedAt == null || !deletedAt.isAfter(cutoff)) {
          expiredIds.add(row['id'] as String);
          await txn.delete(
            'shopping_lists',
            where: 'id = ? AND deleted_at IS NOT NULL',
            whereArgs: [row['id']],
          );
        }
      }
      return expiredIds;
    });
  }

  Future<void> clearLists() async {
    final db = await _db;
    await db.delete('shopping_lists');
  }

  Future<int> _nextPosition(Transaction txn) async {
    final rows = await txn.rawQuery(
      'SELECT COALESCE(MAX(position), -1) + 1 AS next_position '
      'FROM shopping_lists WHERE deleted_at IS NULL',
    );
    return rows.first['next_position'] as int;
  }

  Map<String, Object?> _listToRow(ListModel list, {required int position}) {
    return {
      'id': list.id,
      'name': list.name,
      'total_price': list.totalPrice,
      'deleted_at': list.deletedAt?.toIso8601String(),
      'position': position,
    };
  }

  ListModel _listFromRow(Map<String, Object?> row) {
    return ListModel(
      id: row['id'] as String,
      name: row['name'] as String,
      totalPrice: (row['total_price'] as num?)?.toDouble() ?? 0,
      deletedAt: row['deleted_at'] == null
          ? null
          : DateTime.tryParse(row['deleted_at'] as String),
    );
  }
}
