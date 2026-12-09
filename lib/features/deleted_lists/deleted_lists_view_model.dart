import 'package:easy_shop_list/features/list_details/list_items_view_model.dart';
import 'package:easy_shop_list/features/deleted_lists/deleted_lists_refresh.dart';
import 'package:easy_shop_list/features/list_items/models/my_lists_model.dart';
import 'package:easy_shop_list/features/list_items/my_lists_view_model.dart';
import 'package:easy_shop_list/features/list_items/repositories/my_list_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final deletedListsRepositoryProvider = Provider<MyListsRepository>(
  (ref) => MyListsRepository(),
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
    ref.watch(deletedListsRefreshProvider);
    await _listsRepository.purgeExpiredDeletedLists(
      DateTime.now().subtract(MyListsRepository.deletedListsRetention),
    );
    return _listsRepository.getDeletedLists();
  }

  Future<String?> restoreList(String id) async {
    final deletedLists = await _currentDeletedLists();
    if (deletedLists == null) return 'Não foi possível carregar a lixeira.';

    if (!deletedLists.any((list) => list.id == id)) {
      return 'Esta lista não está mais na lixeira.';
    }

    try {
      await ref.read(myListsRepositoryProvider).restoreDeletedList(id);
      final remaining = deletedLists.where((list) => list.id != id).toList();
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

    try {
      await _listsRepository.permanentlyDeleteList(id);
      final remaining = deletedLists.where((list) => list.id != id).toList();
      if (ref.mounted) state = AsyncData(remaining);
      return null;
    } catch (_) {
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
