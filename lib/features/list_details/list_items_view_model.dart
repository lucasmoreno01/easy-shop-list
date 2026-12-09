import 'package:easy_shop_list/features/list_details/models/list_items_model.dart';
import 'package:easy_shop_list/features/list_details/repositories/list_items_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final listItemsRepositoryProvider = Provider<ListItemsRepository>(
  (ref) => ListItemsRepository(),
);

final listItemsViewModelProvider =
    AsyncNotifierProvider.family<
      ListItemsViewModel,
      List<ListItemsModel>,
      String
    >(ListItemsViewModel.new);

class ListItemsViewModel extends AsyncNotifier<List<ListItemsModel>> {
  static const pageSize = ListItemsRepository.pageSize;

  ListItemsViewModel(this.listId);

  final String listId;
  int totalCount = 0;
  int pricedItemCount = 0;
  double estimatedMinimum = 0;
  bool hasMore = false;
  bool isLoadingMore = false;
  String? loadMoreError;

  ListItemsRepository get _repository => ref.read(listItemsRepositoryProvider);

  @override
  Future<List<ListItemsModel>> build() async {
    totalCount = await _repository.getItemCount(listId);
    estimatedMinimum = await _repository.getEstimatedMinimum(listId);
    pricedItemCount = await _repository.getPricedItemCount(listId);
    final firstPage = await _repository.getItemsPage(
      listId,
      limit: pageSize,
      offset: 0,
    );
    hasMore = firstPage.length < totalCount;
    isLoadingMore = false;
    loadMoreError = null;
    return firstPage;
  }

  Future<void> loadMore() async {
    if (!ref.mounted || isLoadingMore || !hasMore) return;

    final loadedItems = state.value ?? const <ListItemsModel>[];
    isLoadingMore = true;
    loadMoreError = null;
    state = AsyncData([...loadedItems]);
    var updatedItems = loadedItems;

    try {
      debugPrint("Carregando mais produtos para a lista $listId...");
      final nextPage = await _repository.getItemsPage(
        listId,
        limit: pageSize,
        offset: loadedItems.length,
      );
      if (!ref.mounted) return;
      updatedItems = [...loadedItems, ...nextPage];
      hasMore = nextPage.isNotEmpty && updatedItems.length < totalCount;
    } catch (_) {
      if (!ref.mounted) return;
      loadMoreError = 'Não foi possível carregar mais produtos.';
    } finally {
      isLoadingMore = false;
      if (ref.mounted) state = AsyncData(updatedItems);
    }
  }

  Future<String?> createItem({
    required String name,
    required int qtdItens,
    double? price,
  }) async {
    final error = _validateTyped(name: name, quantity: qtdItens, price: price);
    if (error != null) return error;

    final item = ListItemsModel(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name.trim(),
      qtdItens: qtdItens,
      price: price,
    );

    try {
      await _repository.insertItem(listId, item);
      if (!ref.mounted) return null;

      totalCount++;
      estimatedMinimum += (item.price ?? 0) * item.qtdItens;
      if (item.price != null) pricedItemCount++;
      final current = state.value ?? const <ListItemsModel>[];
      final updatedItems = [item, ...current];
      hasMore = updatedItems.length < totalCount;
      state = AsyncData(updatedItems);
      return null;
    } catch (_) {
      return 'Não foi possível salvar o produto.';
    }
  }

  Future<String?> changeItemStatus(String id, bool bought) async {
    try {
      await _repository.setItemBought(listId, id, bought);
      if (!ref.mounted) return null;
      final current = state.value ?? const <ListItemsModel>[];
      final reordered = await _repository.getItemsPage(
        listId,
        limit: current.length,
        offset: 0,
      );
      if (!ref.mounted) return null;
      hasMore = reordered.length < totalCount;
      state = AsyncData(reordered);
      return null;
    } catch (_) {
      return 'Não foi possível atualizar o produto.';
    }
  }

  Future<String?> deleteItem(String id) async {
    final current = state.value ?? const <ListItemsModel>[];
    ListItemsModel? deletedItem;
    for (final item in current) {
      if (item.id == id) {
        deletedItem = item;
        break;
      }
    }

    try {
      await _repository.deleteItem(listId, id);
      if (!ref.mounted) return null;
      if (totalCount > 0) totalCount--;
      if (deletedItem?.price != null) {
        estimatedMinimum -= deletedItem!.price! * deletedItem.qtdItens;
        pricedItemCount--;
      }
      final updatedItems = current.where((item) => item.id != id).toList();
      hasMore = updatedItems.length < totalCount;
      state = AsyncData(updatedItems);
      return null;
    } catch (_) {
      return 'Não foi possível remover o produto.';
    }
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

    final normalizedPrice = price
        .trim()
        .replaceAll('.', '')
        .replaceAll(',', '.');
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
}
