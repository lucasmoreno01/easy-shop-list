import 'package:easy_shop_list/core/storage/local_storage.dart';
import 'package:easy_shop_list/features/list_items/models/my_lists_model.dart';

class MyListsRepository {
  static const _key = 'my_lists';

  final LocalStorageService storage;

  MyListsRepository(this.storage);

  Future<List<ListModel>> getLists() async {
    final data = await storage.getList(_key);

    return data.map(ListModel.fromJson).toList();
  }

  Future<void> saveLists(List<ListModel> lists) async {
    final data = lists.map((list) => list.toJson()).toList();

    await storage.saveList(_key, data);
  }

  Future<void> clearLists() => storage.remove(_key);
}
