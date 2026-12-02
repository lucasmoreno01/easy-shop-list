

import 'package:easy_shop_list/core/storage/local_storage.dart';
import 'package:easy_shop_list/features/list_details/models/list_items_model.dart';

class ListItemsRepository {
  final LocalStorageService storage;

  ListItemsRepository(this.storage);

  Future<List<ListItemsModel>> getItems(String listId) async {
    final data = await storage.getList('items_$listId');

    return data.map(ListItemsModel.fromJson).toList();
  }

  Future<void> saveItems(
    String listId,
    List<ListItemsModel> items,
  ) async {
    final data = items.map((item) => item.toJson()).toList();

    await storage.saveList('items_$listId', data);
  }

  Future<void> clearItems(String listId) => storage.remove('items_$listId');
}
