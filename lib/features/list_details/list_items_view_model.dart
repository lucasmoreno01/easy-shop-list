import 'package:easy_shop_list/core/storage/local_storage.dart';
import 'package:easy_shop_list/features/list_details/models/list_items_model.dart';
import 'package:easy_shop_list/features/list_details/repositories/list_items_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final listItemsRepositoryProvider = Provider<ListItemsRepository>(
  (ref) => ListItemsRepository(LocalStorageService()),
);

final listItemsViewModelProvider = AsyncNotifierProvider.family<
    ListItemsViewModel,
    List<ListItemsModel>,
    String>(
  ListItemsViewModel.new,
);

class ListItemsViewModel extends AsyncNotifier<List<ListItemsModel>> {
  ListItemsViewModel(this.listId);

  final String listId;

  ListItemsRepository get _repository => ref.read(listItemsRepositoryProvider);

  /// Estado inicial: AsyncLoading até o repositório responder.
  @override
  Future<List<ListItemsModel>> build() => _repository.getItems(listId);

  Future<String?> createItem({
    required String name,
    required int qtdItens,
    double? price,
  }) async {
    final error = _validateTyped(name: name, quantity: qtdItens, price: price);
    if (error != null) return error;

    final current = await _currentItems();
    if (current == null) return 'Não foi possível carregar a lista.';

    final item = ListItemsModel(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name.trim(),
      qtdItens: qtdItens,
      price: price,
    );

    return _persist([...current, item]);
  }

  Future<String?> changeItemStatus(String id, bool bought) async {
    final current = await _currentItems();
    if (current == null) return 'Não foi possível carregar a lista.';

    final updatedItems = current.map((item) {
      if (item.id == id) {
        return ListItemsModel(
          id: item.id,
          name: item.name,
          qtdItens: item.qtdItens,
          price: item.price,
          bought: bought,
        );
      }

      return item;
    }).toList();

    return _persist(updatedItems);
  }

  Future<String?> deleteItem(String id) async {
    final current = await _currentItems();
    if (current == null) return 'Não foi possível carregar a lista.';

    final updatedItems = current.where((item) => item.id != id).toList();

    return _persist(updatedItems);
  }

  /// Valida entradas vindas de campos de texto (formulário).
  String? validateItem({
    required String name,
    required String quantity,
    required String price,
  }) {
    if (name.trim().isEmpty) return 'Informe o nome do item.';

    final parsedQuantity = int.tryParse(quantity.trim());
    if (parsedQuantity == null || parsedQuantity <= 0) {
      return 'Informe uma quantidade válida.';
    }

    final normalizedPrice = price.trim().replaceAll(',', '.');
    if (normalizedPrice.isNotEmpty) {
      final parsedPrice = double.tryParse(normalizedPrice);
      if (parsedPrice == null || !parsedPrice.isFinite || parsedPrice < 0) {
        return 'Informe um preço válido.';
      }
    }

    return null;
  }

  /// Valida valores já tipados, sem converter de volta para String.
  String? _validateTyped({
    required String name,
    required int quantity,
    double? price,
  }) {
    if (name.trim().isEmpty) return 'Informe o nome do item.';

    if (quantity <= 0) return 'Informe uma quantidade válida.';

    if (price != null && (!price.isFinite || price < 0)) {
      return 'Informe um preço válido.';
    }

    return null;
  }

  /// Aguarda o carregamento inicial. Retorna null se ele falhou, para não
  /// sobrescrever os dados salvos com uma lista incompleta.
  Future<List<ListItemsModel>?> _currentItems() async {
    try {
      return await future;
    } catch (_) {
      return null;
    }
  }

  /// Salva e só então atualiza o estado. Retorna mensagem de erro ou null.
  Future<String?> _persist(List<ListItemsModel> updatedItems) async {
    try {
      await _repository.saveItems(listId, updatedItems);
      if (!ref.mounted) return null;
      state = AsyncData(updatedItems);
      return null;
    } catch (_) {
      return 'Não foi possível salvar as alterações.';
    }
  }
}