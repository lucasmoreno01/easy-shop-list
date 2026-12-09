import 'package:easy_shop_list/features/list_details/list_items_view_model.dart';
import 'package:easy_shop_list/features/deleted_lists/deleted_lists_refresh.dart';
import 'package:easy_shop_list/features/list_items/models/my_lists_model.dart';
import 'package:easy_shop_list/features/list_items/repositories/my_list_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final myListsRepositoryProvider = Provider<MyListsRepository>(
  (ref) => MyListsRepository(),
);

final myListsViewModelProvider =
    AsyncNotifierProvider<MyListsViewModel, List<ListModel>>(
      MyListsViewModel.new,
    );

class MyListsViewModel extends AsyncNotifier<List<ListModel>> {
  MyListsRepository get _repository => ref.read(myListsRepositoryProvider);
  Future<void> _pendingMutation = Future<void>.value();

  @override
  Future<List<ListModel>> build() async {
    final itemsRepository = ref.read(listItemsRepositoryProvider);
    final now = DateTime.now();
    await _repository.purgeExpiredDeletedLists(
      now.subtract(MyListsRepository.deletedListsRetention),
    );

    final lists = await _repository.getLists();

    return Future.wait(
      lists.map((list) async {
        final itemCount = await itemsRepository.getItemCount(list.id);
        return ListModel(
          id: list.id,
          name: list.name,
          qtdItens: itemCount,
          totalPrice: list.totalPrice,
        );
      }),
    );
  }

  Future<String?> createList(String name) => _enqueueMutation(() async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'Informe um nome para a lista.';

    final current = await _currentLists();
    if (current == null) return 'Não foi possível carregar as listas.';

    final list = ListModel(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: trimmed,
    );

    return _persist([...current, list]);
  });

  Future<String?> renameList(String id, String name) =>
      _enqueueMutation(() async {
        final trimmed = name.trim();
        if (trimmed.isEmpty) return 'Informe um nome para a lista.';

        final current = await _currentLists();
        if (current == null) return 'Não foi possível carregar as listas.';

        final index = current.indexWhere((list) => list.id == id);
        if (index == -1) return 'Esta lista não está mais disponível.';
        final list = current[index];
        if (list.name == trimmed) return null;

        final updatedLists = [...current];
        updatedLists[index] = list.copyWith(name: trimmed);
        return _persist(updatedLists);
      });

  Future<String?> deleteList(String id) => _enqueueMutation(() async {
    final current = await _currentLists();
    if (current == null) return 'Não foi possível carregar as listas.';

    if (!current.any((list) => list.id == id)) return null;

    final updatedLists = current.where((list) => list.id != id).toList();

    try {
      await _repository.moveListToTrash(id, DateTime.now());
      if (ref.mounted) {
        state = AsyncData(updatedLists);
        ref.read(deletedListsRefreshProvider.notifier).refresh();
      }
      return null;
    } catch (_) {
      return 'Não foi possível mover a lista para a lixeira.';
    }
  });

  Future<String?> clearAllData() => _enqueueMutation(() async {
    final current = await _currentLists();
    if (current == null) return 'Não foi possível carregar as listas.';
    final deletedLists = await _repository.getDeletedLists();

    try {
      final itemsRepository = ref.read(listItemsRepositoryProvider);
      for (final list in [...current, ...deletedLists]) {
        await itemsRepository.clearItems(list.id);
      }
      await _repository.clearLists();

      if (!ref.mounted) return null;
      state = const AsyncData([]);
      for (final list in [...current, ...deletedLists]) {
        ref.invalidate(listItemsViewModelProvider(list.id));
      }
      return null;
    } catch (e) {
      throw Exception('Falha ao apagar os dados: $e');
    }
  });

  // Cada operação lê o estado resultante da anterior antes de salvar a coleção.
  Future<String?> _enqueueMutation(Future<String?> Function() mutation) {
    final result = _pendingMutation.then((_) => mutation());
    _pendingMutation = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return result;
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
