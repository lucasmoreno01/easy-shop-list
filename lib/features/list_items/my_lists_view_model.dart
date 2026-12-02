import 'package:easy_shop_list/core/storage/local_storage.dart';
import 'package:easy_shop_list/features/list_details/list_items_view_model.dart';
import 'package:easy_shop_list/features/list_items/models/my_lists_model.dart';
import 'package:easy_shop_list/features/list_items/repositories/my_list_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final myListsRepositoryProvider = Provider<MyListsRepository>(
  (ref) => MyListsRepository(LocalStorageService()),
);

final myListsViewModelProvider =
    AsyncNotifierProvider<MyListsViewModel, List<ListModel>>(
  MyListsViewModel.new,
);

class MyListsViewModel extends AsyncNotifier<List<ListModel>> {
  MyListsRepository get _repository => ref.read(myListsRepositoryProvider);

  @override
  Future<List<ListModel>> build() async {
    final lists = await _repository.getLists();
    final itemsRepository = ref.read(listItemsRepositoryProvider);

    return Future.wait(
      lists.map((list) async {
        final items = await itemsRepository.getItems(list.id);
        return ListModel(
          id: list.id,
          name: list.name,
          qtdItens: items.length,
          totalPrice: list.totalPrice,
        );
      }),
    );
  }

  Future<String?> createList(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'Informe um nome para a lista.';

    final current = await _currentLists();
    if (current == null) return 'Não foi possível carregar as listas.';

    final list = ListModel(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: trimmed,
    );

    return _persist([...current, list]);
  }

  Future<String?> deleteList(String id) async {
    final current = await _currentLists();
    if (current == null) return 'Não foi possível carregar as listas.';

    final updatedLists = current.where((list) => list.id != id).toList();

    final error = await _persist(updatedLists);
    if (error != null) return error;
    if (!ref.mounted) return null;

    await ref.read(listItemsRepositoryProvider).clearItems(id);

    if (ref.mounted) ref.invalidate(listItemsViewModelProvider(id));

    return null;
  }

  Future<String?> clearAllData() async {
    final current = await _currentLists();
    if (current == null) return 'Não foi possível carregar as listas.';

    try {
      final itemsRepository = ref.read(listItemsRepositoryProvider);
      for (final list in current) {
        await itemsRepository.clearItems(list.id);
      }
      await _repository.clearLists();

      if (!ref.mounted) return null;
      state = const AsyncData([]);
      for (final list in current) {
        ref.invalidate(listItemsViewModelProvider(list.id));
      }
      return null;
    } catch (e) {
      throw Exception('Falha ao apagar os dados: $e');
    }
  }

  /// Aguarda o carregamento inicial. Retorna null se ele falhou, para não
  /// sobrescrever os dados salvos com uma lista incompleta.
  Future<List<ListModel>?> _currentLists() async {
    try {
      return await future;
    } catch (_) {
      return null;
    }
  }

  Future<String?> _persist(List<ListModel> updatedLists) async {
    try {
      await _repository.saveLists(updatedLists);
      if (!ref.mounted) return null;
      state = AsyncData(updatedLists);
      return null;
    } catch (e) {
      throw Exception('Falha ao salvar as listas: $e');
    }
  }
}
