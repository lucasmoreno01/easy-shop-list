import 'package:easy_shop_list/core/storage/app_database.dart';
import 'package:easy_shop_list/features/list_details/models/list_items_model.dart';
import 'package:sqflite/sqflite.dart';

class ListItemsRepository {
  static const pageSize = 10;

  ListItemsRepository();

  Future<Database> get _db => AppDatabase.instance.database();

  Future<List<ListItemsModel>> getItems(String listId) async {
    final rows = await (await _db).query(
      'shopping_items',
      where: 'list_id = ?',
      whereArgs: [listId],
      orderBy: 'bought ASC, rowid DESC',
    );
    return rows.map(_itemFromRow).toList();
  }

  Future<List<ListItemsModel>> getItemsPage(
    String listId, {
    required int limit,
    required int offset,
  }) async {
    final rows = await (await _db).query(
      'shopping_items',
      where: 'list_id = ?',
      whereArgs: [listId],
      orderBy: 'bought ASC, rowid DESC',
      limit: limit,
      offset: offset,
    );
    return rows.map(_itemFromRow).toList();
  }

  Future<int> getItemCount(String listId) async {
    final rows = await (await _db).rawQuery(
      'SELECT COUNT(*) AS item_count FROM shopping_items WHERE list_id = ?',
      [listId],
    );
    return Sqflite.firstIntValue(rows) ?? 0;
  }

  Future<double> getEstimatedMinimum(String listId) async {
    final rows = await (await _db).rawQuery(
      'SELECT COALESCE(SUM(price * quantity), 0) AS estimated_minimum '
      'FROM shopping_items WHERE list_id = ? AND price IS NOT NULL',
      [listId],
    );
    return (rows.first['estimated_minimum'] as num?)?.toDouble() ?? 0;
  }

  Future<int> getPricedItemCount(String listId) async {
    final rows = await (await _db).rawQuery(
      'SELECT COUNT(*) AS item_count FROM shopping_items '
      'WHERE list_id = ? AND price IS NOT NULL',
      [listId],
    );
    return Sqflite.firstIntValue(rows) ?? 0;
  }

  Future<void> insertItem(String listId, ListItemsModel item) async {
    await (await _db).insert('shopping_items', {
      'id': item.id,
      'list_id': listId,
      'name': item.name,
      'quantity': item.qtdItens,
      'price': item.price,
      'bought': item.bought ? 1 : 0,
    });
  }

  Future<void> setItemBought(String listId, String id, bool bought) async {
    await (await _db).update(
      'shopping_items',
      {'bought': bought ? 1 : 0},
      where: 'id = ? AND list_id = ?',
      whereArgs: [id, listId],
    );
  }

  Future<void> deleteItem(String listId, String id) async {
    await (await _db).delete(
      'shopping_items',
      where: 'id = ? AND list_id = ?',
      whereArgs: [id, listId],
    );
  }

  Future<void> saveItems(
    String listId,
    List<ListItemsModel> items,
  ) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.delete(
        'shopping_items',
        where: 'list_id = ?',
        whereArgs: [listId],
      );
      for (final item in items) {
        await txn.insert('shopping_items', _itemToRow(listId, item));
      }
    });
  }

  Future<void> clearItems(String listId) async {
    await (await _db).delete(
      'shopping_items',
      where: 'list_id = ?',
      whereArgs: [listId],
    );
  }

  ListItemsModel _itemFromRow(Map<String, Object?> row) {
    return ListItemsModel(
      id: row['id'] as String,
      name: row['name'] as String,
      qtdItens: row['quantity'] as int,
      price: (row['price'] as num?)?.toDouble(),
      bought: (row['bought'] as int? ?? 0) == 1,
    );
  }

  Map<String, Object?> _itemToRow(String listId, ListItemsModel item) {
    return {
      'id': item.id,
      'list_id': listId,
      'name': item.name,
      'quantity': item.qtdItens,
      'price': item.price,
      'bought': item.bought ? 1 : 0,
    };
  }
}
