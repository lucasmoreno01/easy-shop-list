import 'package:easy_shop_list/core/widgets/app_empty_state.dart';
import 'package:easy_shop_list/features/list_details/list_items_view_model.dart';
import 'package:easy_shop_list/features/list_details/models/list_items_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';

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

    return Scaffold(
      appBar: AppBar(title: const Text('Itens da Lista'), centerTitle: false),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (notifier.pricedItemCount > 0)
              Card(
                child: ExpansionTile(
                  initiallyExpanded: true,
                  leading: const Icon(Icons.calculate_outlined),
                  title: Text(
                    'Mínimo estimado',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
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
                      'R\$ ${notifier.estimatedMinimum.toStringAsFixed(2).replaceAll('.', ',')}',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.bold),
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
                children: [
                  Flexible(
                    child: Text(
                      'Adicionar item à lista',
                      textAlign: TextAlign.center,
                    ),
                  ),
                  Icon(Icons.add),
                ],
              ),
            ),

            const SizedBox(height: 16),
            Row(
              spacing: 12,
              children: [
                Expanded(
                  child: Text(
                    'Itens da lista',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Expanded(
                  child: Text(
                    'Total de itens: ${notifier.totalCount}',
                    textAlign: TextAlign.end,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            Expanded(
              child: itemsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) => Center(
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
                    return const AppEmptyState(
                      icon: Icons.shopping_basket_outlined,
                      title: 'Nenhum item na lista ainda',
                      description:
                          'Toque em “Adicionar item à lista” para começar.',
                    );
                  }
                  return NotificationListener<ScrollNotification>(
                    onNotification: (notification) {
                      if (notification.metrics.extentAfter < 250) {
                        notifier.loadMore();
                      }
                      return false;
                    },
                    child: ListView.separated(
                      itemCount:
                          items.length +
                          (notifier.isLoadingMore ||
                                  notifier.loadMoreError != null
                              ? 1
                              : 0),
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        if (index >= items.length) {
                          if (notifier.loadMoreError != null) {
                            return Center(
                              child: TextButton(
                                onPressed: notifier.loadMore,
                                child: const Text('Tentar carregar novamente'),
                              ),
                            );
                          }
                          return const Padding(
                            padding: EdgeInsets.all(16),
                            child: Center(
                              child: CircularProgressIndicator(),
                            ),
                          );
                        }

                        final item = items[index];
                        return _ItemRow(
                          item: item,
                          onToggle: (bought) async {
                            final error = await notifier.changeItemStatus(
                              item.id,
                              bought,
                            );
                            if (!context.mounted) return;
                            await _showError(context, error);
                          },
                          onRemove: () async {
                            final shouldRemove = await showDialog<bool>(
                              context: context,
                              builder: (dialogContext) => AlertDialog(
                                title: Text(
                                  'Remover item?',
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                                content: Text(
                                  'Deseja remover "${item.name}" da lista?',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.of(
                                      dialogContext,
                                    ).pop(false),
                                    child: const Text(
                                      'Cancelar',
                                      style: TextStyle(color: Colors.black),
                                    ),
                                  ),
                                  FilledButton(
                                    style: ButtonStyle(
                                      backgroundColor:
                                          WidgetStateProperty.all(
                                        Theme.of(context).colorScheme.error,
                                      ),
                                    ),
                                    onPressed: () => Navigator.of(
                                      dialogContext,
                                    ).pop(true),
                                    child: const Text('Remover'),
                                  ),
                                ],
                              ),
                            );
                            if (shouldRemove != true || !context.mounted) return;

                            final error = await notifier.deleteItem(item.id);
                            if (!context.mounted) return;
                            await _showError(context, error);
                          },
                        );
                      },
                    ),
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

class _ItemRow extends StatelessWidget {
  const _ItemRow({
    required this.item,
    required this.onToggle,
    required this.onRemove,
  });

  final ListItemsModel item;
  final Future<void> Function(bool bought) onToggle;
  final Future<void> Function() onRemove;

  @override
  Widget build(BuildContext context) {
    final price = item.price;
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Checkbox(
            value: item.bought,
            onChanged: (value) => onToggle(value ?? false),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    decoration: item.bought
                        ? TextDecoration.lineThrough
                        : TextDecoration.none,
                    decorationColor: colors.onSurfaceVariant,
                  ),
                ),
                Text(
                  'Qtd.: ${item.qtdItens}',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          if (price != null) ...[
            const SizedBox(width: 12),
            Text(
              'R\$ ${price.toStringAsFixed(2).replaceAll('.', ',')}',
              textAlign: TextAlign.end,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
          IconButton(
            tooltip: 'Remover item',
            icon: const Icon(Icons.close),
            onPressed: onRemove,
          ),
        ],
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

    final priceText = priceController.text
        .trim()
        .replaceAll('.', '')
        .replaceAll(',', '.');

    Navigator.pop(context, {
      'name': nameController.text.trim(),
      'quantity': int.parse(quantityController.text.trim()),
      'price': priceText.isEmpty ? null : double.parse(priceText),
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        'Adicionar item',
        style: Theme.of(context).textTheme.titleLarge,
      ),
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
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Quantidade ',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              Text(
                "(Unidade, Gramas, Litros, etc...)",
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          TextField(
            controller: quantityController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (_) => setState(() => errorMessage = null),
          ),
          const SizedBox(height: 8),
          Text(
            'Preço (opcional)',
            style: Theme.of(context).textTheme.labelLarge,
          ),
          TextField(
            controller: priceController,
            keyboardType: TextInputType.number,
            inputFormatters: [_BrazilianCurrencyInputFormatter()],
            decoration: const InputDecoration(prefixText: 'R\$ '),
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

class _BrazilianCurrencyInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    final centsValue = int.tryParse(digits);
    if (centsValue == null) return oldValue;

    final whole = (centsValue ~/ 100).toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );
    final cents = (centsValue % 100).toString().padLeft(2, '0');
    final formatted = '$whole,$cents';

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
