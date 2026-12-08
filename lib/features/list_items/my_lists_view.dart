import 'package:easy_shop_list/core/widgets/app_empty_state.dart';
import 'package:easy_shop_list/features/list_details/list_items_view.dart';
import 'package:easy_shop_list/features/list_items/my_lists_view_model.dart';
import 'package:easy_shop_list/features/settings/settings_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class MyListsView extends ConsumerWidget {
  const MyListsView({super.key});

  Future<void> _showListNameDialog(
    BuildContext context, {
    required Future<String?> Function(String) onSave,
    String? initialName,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ListNameDialog(initialName: initialName, onSave: onSave),
    );
  }

  Future<void> _confirmDeleteList(
    BuildContext context,
    WidgetRef ref,
    String listId,
    String listName,
  ) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          'Excluir lista?',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        content: Text(
          'Deseja mover "$listName" para as listas excluídas? Ela poderá ser restaurada por até 30 dias.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              'Cancelar',
              style: TextStyle(color: Theme.of(context).colorScheme.primary),
            ),
          ),
          FilledButton(
            style: ButtonStyle(
              backgroundColor: WidgetStateProperty.all(
                Theme.of(context).colorScheme.error,
              ),
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );

    if (shouldDelete != true || !context.mounted) return;

    final error = await ref
        .read(myListsViewModelProvider.notifier)
        .deleteList(listId);
    if (error != null && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lists = ref.watch(myListsViewModelProvider);
    final notifier = ref.read(myListsViewModelProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Minhas Listas'),
        centerTitle: false,
        actions: [
          IconButton(
            tooltip: 'Configurações',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const SettingsView())),
          ),
        ],
      ),
      body: lists.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const _ListsErrorState(),
        data: (items) => items.isEmpty
            ? const AppEmptyState(
                icon: Icons.shopping_basket_outlined,
                title: 'Nenhuma lista por aqui',
                description:
                    'Toque em “Nova lista” para organizar suas próximas compras.',
              )
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final list = items[index];
                  return Card(
                    child: ListTile(
                      onTap: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ListItemsView(listId: list.id),
                          ),
                        );
                        if (context.mounted) {
                          ref.invalidate(myListsViewModelProvider);
                        }
                      },
                      leading: Icon(
                        Icons.shopping_cart_outlined,
                        size: 32,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      title: Text(
                        list.name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      subtitle: Row(children: [Text('${list.qtdItens} itens')]),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Renomear lista',
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () => _showListNameDialog(
                              context,
                              initialName: list.name,
                              onSave: (name) =>
                                  notifier.renameList(list.id, name),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Excluir lista',
                            icon: Icon(
                              Icons.delete_outline,
                              color: Theme.of(context).colorScheme.error,
                            ),
                            onPressed: () => _confirmDeleteList(
                              context,
                              ref,
                              list.id,
                              list.name,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () =>
            _showListNameDialog(context, onSave: notifier.createList),
        icon: const Icon(Icons.add),
        label: const Text('Nova lista'),
      ),
    );
  }
}

class _ListNameDialog extends StatefulWidget {
  const _ListNameDialog({this.initialName, required this.onSave});

  final String? initialName;
  final Future<String?> Function(String) onSave;

  @override
  State<_ListNameDialog> createState() => _ListNameDialogState();
}

class _ListNameDialogState extends State<_ListNameDialog> {
  late final _nameController = TextEditingController(text: widget.initialName);
  final _formKey = GlobalKey<FormState>();
  bool _isSaving = false;
  String? _saveError;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
      _saveError = null;
    });

    String? error;
    try {
      error = await widget.onSave(_nameController.text.trim());
    } catch (_) {
      error = 'Não foi possível salvar a lista.';
    }
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _isSaving = false;
      _saveError = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isRenaming = widget.initialName != null;

    return PopScope(
      canPop: !_isSaving,
      child: AlertDialog(
        scrollable: true,
        title: Text(
          isRenaming ? 'Renomear lista' : 'Criar lista',
          style: theme.textTheme.headlineLarge,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Form(
              key: _formKey,
              child: TextFormField(
                controller: _nameController,
                autofocus: true,
                enabled: !_isSaving,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Nome da lista',
                  hintText: 'Ex.: Compras da semana',
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Informe um nome para a lista'
                    : null,
                onFieldSubmitted: (_) => _submit(),
              ),
            ),
            if (_saveError case final error?) ...[
              const SizedBox(height: 8),
              Text(error, style: TextStyle(color: theme.colorScheme.error)),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: _isSaving ? null : _submit,
            child: Text(
              _isSaving ? 'Salvando…' : (isRenaming ? 'Salvar' : 'Criar'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ListsErrorState extends StatelessWidget {
  const _ListsErrorState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(
          'Não foi possível carregar suas listas.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ),
    );
  }
}
