import 'package:easy_shop_list/core/storage/local_storage.dart';
import 'package:easy_shop_list/features/list_details/list_items_view_model.dart';
import 'package:easy_shop_list/features/list_details/repositories/list_items_repository.dart';
import 'package:easy_shop_list/features/list_items/models/my_lists_model.dart';
import 'package:easy_shop_list/features/list_items/my_lists_view_model.dart';
import 'package:easy_shop_list/features/list_items/repositories/my_list_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final deletedListsRepositoryProvider = Provider<MyListsRepository>(
  (ref) => MyListsRepository(LocalStorageService()),
);

final deletedListsViewModelProvider =
    AsyncNotifierProvider<DeletedListsViewModel, List<ListModel>>(
      DeletedListsViewModel.new,
    );

class DeletedListsViewModel extends AsyncNotifier<List<ListModel>> {
  MyListsRepository get _listsRepository =>
      ref.read(deletedListsRepositoryProvider);

  @override
  Future<List<ListModel>> build() async {
    final deletedLists = await _listsRepository.getDeletedLists();
    final now = DateTime.now();
    final expired = deletedLists.where((list) {
      final deletedAt = list.deletedAt;
      return deletedAt == null ||
          now.difference(deletedAt) >= MyListsRepository.deletedListsRetention;
    }).toList();
    final activeTrash = deletedLists
        .where((list) => !expired.any((item) => item.id == list.id))
        .toList();

    if (expired.isNotEmpty) {
      final itemsRepository = ref.read(listItemsRepositoryProvider);
      for (final list in expired) {
        await itemsRepository.clearItems(list.id);
      }
      await _listsRepository.saveDeletedLists(activeTrash);
    }
    return activeTrash;
  }

  Future<String?> restoreList(String id) async {
    final deletedLists = await _currentDeletedLists();
    if (deletedLists == null) return 'Não foi possível carregar a lixeira.';

    ListModel? target;
    for (final list in deletedLists) {
      if (list.id == id) {
        target = list;
        break;
      }
    }
    if (target == null) return 'Esta lista não está mais na lixeira.';

    try {
      final currentLists = await ref
          .read(myListsRepositoryProvider)
          .getLists();
      final restored = target.copyWith(clearDeletedAt: true);
      await ref.read(myListsRepositoryProvider).saveLists([
        ...currentLists,
        restored,
      ]);

      final remaining = deletedLists.where((list) => list.id != id).toList();
      await _listsRepository.saveDeletedLists(remaining);
      if (!ref.mounted) return null;
      state = AsyncData(remaining);
      ref.invalidate(myListsViewModelProvider);
      ref.invalidate(listItemsViewModelProvider(id));
      return null;
    } catch (_) {
      return 'Não foi possível restaurar a lista.';
    }
  }

  Future<String?> permanentlyDeleteList(String id) async {
    final deletedLists = await _currentDeletedLists();
    if (deletedLists == null) return 'Não foi possível carregar a lixeira.';

    final remaining = deletedLists.where((list) => list.id != id).toList();
    try {
      await _listsRepository.saveDeletedLists(remaining);
      await ref.read(listItemsRepositoryProvider).clearItems(id);
      if (ref.mounted) state = AsyncData(remaining);
      return null;
    } catch (_) {
      try {
        await _listsRepository.saveDeletedLists(deletedLists);
      } catch (_) {}
      return 'Não foi possível excluir a lista definitivamente.';
    }
  }

  Future<List<ListModel>?> _currentDeletedLists() async {
    try {
      return await future;
    } catch (_) {
      return null;
    }
  }
}
