import 'package:easy_shop_list/features/deleted_lists/deleted_lists_view_model.dart';
import 'package:easy_shop_list/features/list_items/models/my_lists_model.dart';
import 'package:easy_shop_list/features/list_items/repositories/my_list_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class DeletedListsView extends ConsumerWidget {
  const DeletedListsView({super.key});

  Future<void> _restoreList(
    BuildContext context,
    WidgetRef ref,
    ListModel list,
  ) async {
    final error = await ref
        .read(deletedListsViewModelProvider.notifier)
        .restoreList(list.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error ?? 'Lista restaurada.')),
    );
  }

  Future<void> _permanentlyDeleteList(
    BuildContext context,
    WidgetRef ref,
    ListModel list,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Excluir lista definitivamente?'),
        content: Text(
          '"${list.name}" e todos os itens dela serão apagados sem possibilidade de restauração.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Excluir definitivamente'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final error = await ref
        .read(deletedListsViewModelProvider.notifier)
        .permanentlyDeleteList(list.id);
    if (!context.mounted) return;
    if (error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deletedListsAsync = ref.watch(deletedListsViewModelProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Listas excluídas')),
      body: deletedListsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Center(
          child: Text('Não foi possível carregar as listas excluídas.'),
        ),
        data: (lists) {
          if (lists.isEmpty) return const _EmptyDeletedListsState();

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: lists.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final list = lists[index];
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.folder_delete_outlined),
                  title: Text(list.name),
                  subtitle: Text(_expirationLabel(list.deletedAt)),
                  trailing: PopupMenuButton<String>(
                    tooltip: 'Ações da lista',
                    onSelected: (action) {
                      if (action == 'restore') {
                        _restoreList(context, ref, list);
                      } else {
                        _permanentlyDeleteList(context, ref, list);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'restore',
                        child: Text('Restaurar'),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('Excluir definitivamente'),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  String _expirationLabel(DateTime? deletedAt) {
    if (deletedAt == null) return 'Será excluída após 30 dias';

    final expiry = deletedAt.add(MyListsRepository.deletedListsRetention);
    final remainingDays = expiry.difference(DateTime.now()).inDays;
    if (remainingDays <= 0) return 'Será excluída em menos de 1 dia';
    return 'Exclusão definitiva em $remainingDays ${remainingDays == 1 ? 'dia' : 'dias'}';
  }
}

class _EmptyDeletedListsState extends StatelessWidget {
  const _EmptyDeletedListsState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.folder_delete_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              'Nenhuma lista excluída',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'As listas removidas ficarão aqui por até 30 dias e poderão ser restauradas.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}
