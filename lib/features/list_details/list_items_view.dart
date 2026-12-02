import 'package:easy_shop_list/features/list_details/list_items_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ListItemsView extends ConsumerWidget {
  const ListItemsView({super.key, required this.listId});

  final String listId;

  Future<void> _showError(BuildContext context, String? error) async {
    if (error != null && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  Future<void> openAddItemDialog(BuildContext context, WidgetRef ref) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => _ListItemsDialog(listId: listId),
    );

    if (result == null || !context.mounted) return;

    final error = await ref
        .read(listItemsViewModelProvider(listId).notifier)
        .createItem(
          name: result['name'] as String,
          qtdItens: result['quantity'] as int,
          price: result['price'] as double?,
        );

    if (!context.mounted) return;
    await _showError(context, error);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final itemsAsync = ref.watch(listItemsViewModelProvider(listId));
    final notifier = ref.read(listItemsViewModelProvider(listId).notifier);

    final itemsWithPrice = (itemsAsync.value ?? []).where(
      (item) => item.price != null,
    );

    final estimatedTotal = itemsWithPrice.fold<double>(
      0,
      (total, item) => total + item.price! * item.qtdItens,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Itens da Lista'), centerTitle: false),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (itemsWithPrice.isNotEmpty)
              Card(
                child: ExpansionTile(
                  initiallyExpanded: true,
                  leading: const Icon(Icons.calculate_outlined),
                  title: const Text('Total estimado'),
                  expandedAlignment: Alignment.centerLeft,

                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide.none,
                  ),

                  collapsedShape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide.none,
                  ),

                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  children: [
                    Text(
                      'R\$ ${estimatedTotal.toStringAsFixed(2).replaceAll('.', ',')}',
                    ),
                  ],
                ),
              ),
            ElevatedButton(
              // Desabilitado enquanto carrega ou se o carregamento falhou
              onPressed: itemsAsync.hasValue
                  ? () => openAddItemDialog(context, ref)
                  : null,
              child: const Row(
                spacing: 8,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [Text('Adicionar item à lista'), Icon(Icons.add)],
              ),
            ),

            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Itens da lista',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  'Total de itens: ${itemsAsync.value?.length ?? 0}',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ],
            ),
            const SizedBox(height: 8),

            Expanded(
              child: itemsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, __) => Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Não foi possível carregar os itens.'),
                      const SizedBox(height: 8),
                      OutlinedButton(
                        onPressed: () =>
                            ref.invalidate(listItemsViewModelProvider(listId)),
                        child: const Text('Tentar novamente'),
                      ),
                    ],
                  ),
                ),
                data: (items) {
                  if (items.isEmpty) {
                    // TODO: Criar um stateless wudget pra isso aqui e estikizar como na home
                    return const Center(
                      child: Text('Nenhum item na lista ainda.'),
                    );
                  }

                  // TODO: Estilizar card, add dismissable e colocar preço, se tiver
                  return ListView.separated(
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return ListTile(
                        leading: Checkbox(
                          value: item.bought,
                          onChanged: (value) async {
                            final error = await notifier.changeItemStatus(
                              item.id,
                              value ?? false,
                            );
                            if (!context.mounted) return;
                            await _showError(context, error);
                          },
                        ),
                        title: Text(item.name),
                        subtitle: Text('Quantidade: ${item.qtdItens}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            final error = await notifier.deleteItem(item.id);
                            if (!context.mounted) return;
                            await _showError(context, error);
                          },
                        ),
                      );
                    },
                  );
                },
              ),
            ),

            // TODO: Add Botão para remover todos os items e um para finalizar a lista onde ela e apagada e volta pra home
          ],
        ),
      ),
    );
  }
}

class _ListItemsDialog extends ConsumerStatefulWidget {
  const _ListItemsDialog({required this.listId});

  final String listId;

  @override
  ConsumerState<_ListItemsDialog> createState() => _ListItemsDialogState();
}

class _ListItemsDialogState extends ConsumerState<_ListItemsDialog> {
  final nameController = TextEditingController();
  final quantityController = TextEditingController(text: '1');
  final priceController = TextEditingController();

  String? errorMessage;

  @override
  void dispose() {
    nameController.dispose();
    quantityController.dispose();
    priceController.dispose();
    super.dispose();
  }

  void addItem() {
    final viewModel = ref.read(
      listItemsViewModelProvider(widget.listId).notifier,
    );

    final error = viewModel.validateItem(
      name: nameController.text,
      quantity: quantityController.text,
      price: priceController.text,
    );

    if (error != null) {
      setState(() => errorMessage = error);
      return;
    }

    final priceText = priceController.text.trim().replaceAll(',', '.');

    Navigator.pop(context, {
      'name': nameController.text.trim(),
      'quantity': int.parse(quantityController.text.trim()),
      'price': priceText.isEmpty ? null : double.parse(priceText),
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Adicionar item'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Nome do item', style: Theme.of(context).textTheme.labelLarge),
          TextField(
            controller: nameController,
            onChanged: (_) => setState(() => errorMessage = null),
          ),
          const SizedBox(height: 8),
          Text('Quantidade', style: Theme.of(context).textTheme.labelLarge),
          TextField(
            controller: quantityController,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() => errorMessage = null),
          ),
          const SizedBox(height: 8),
          Text(
            'Preço (opcional)',
            style: Theme.of(context).textTheme.labelLarge,
          ),
          TextField(
            controller: priceController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() => errorMessage = null),
          ),
          if (errorMessage != null) ...[
            const SizedBox(height: 12),
            Text(
              errorMessage!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(onPressed: addItem, child: const Text('Adicionar')),
      ],
    );
  }
}
