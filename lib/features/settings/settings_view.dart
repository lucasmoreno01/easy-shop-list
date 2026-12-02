import 'package:easy_shop_list/core/theme/theme_mode_provider.dart';
import 'package:easy_shop_list/features/deleted_lists/deleted_lists_view.dart';
import 'package:easy_shop_list/features/settings/settings_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SettingsView extends ConsumerWidget {
  const SettingsView({super.key});

  void _showAboutApp(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'Easy Shop List',
      applicationVersion: 'Versão 0.1.0',
      applicationIcon: Icon(
        Icons.shopping_cart_outlined,
        size: 36,
        color: Theme.of(context).colorScheme.primary,
      ),
      children: const [Text('Organize suas listas de compras em um só lugar.')],
    );
  }

  Future<void> _confirmClearData(BuildContext context, WidgetRef ref) async {
    final shouldClear = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          'Limpar dados?',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        content: const Text(
          'Todas as listas e seus itens serão apagados. Esta ação não pode '
          'ser desfeita.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Limpar dados'),
          ),
        ],
      ),
    );

    if (shouldClear != true || !context.mounted) return;

    try {
      await ref.read(settingsViewModelProvider.notifier).clearAllData();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Todos os dados foram apagados.')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  Future<void> _setDarkMode(
    BuildContext context,
    WidgetRef ref,
    bool isDark,
  ) async {
    try {
      await ref.read(settingsViewModelProvider.notifier).setDarkMode(isDark);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final themeMode = ref.watch(themeModeProvider);
    final isClearingData = ref.watch(settingsViewModelProvider);
    final isDarkMode =
        themeMode == ThemeMode.dark ||
        (themeMode == ThemeMode.system &&
            Theme.of(context).brightness == Brightness.dark);

    return Scaffold(
      appBar: AppBar(title: const Text('Configurações'), centerTitle: false),
      body: ListView(
        children: [
          ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 4,
            ),
            leading: CircleAvatar(
              radius: 18,
              backgroundColor: colors.primary,
              child: const Icon(Icons.info_outline, color: Colors.white),
            ),
            title: const Text('Sobre o App'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showAboutApp(context),
          ),
          const Divider(height: 1, indent: 16, endIndent: 16),

          SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 4,
            ),
            secondary: Icon(Icons.dark_mode_outlined, color: colors.primary),
            title: const Text('Modo escuro'),
            value: isDarkMode,
            onChanged: (isDark) => _setDarkMode(context, ref, isDark),
          ),
          const Divider(height: 1, indent: 16, endIndent: 16),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 4,
            ),

            leading: Icon(Icons.delete_outline),
            title: Text('Limpar Dados'),
            trailing: isClearingData
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.chevron_right),
            onTap: isClearingData
                ? null
                : () => _confirmClearData(context, ref),
          ),
          const Divider(height: 1, indent: 16, endIndent: 16),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 4,
            ),
            leading: Icon(Icons.history_outlined, color: colors.primary),
            title: const Text('Listas apagadas recentemente'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const DeletedListsView()),
            ),
          ),
          const Divider(height: 1, indent: 16, endIndent: 16),
        ],
      ),
    );
  }
}
