import 'package:easy_shop_list/core/theme/theme_mode_provider.dart';
import 'package:easy_shop_list/core/widgets/app_bottom_navigation_bar.dart';
import 'package:easy_shop_list/features/list_items/my_lists_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SettingsView extends ConsumerStatefulWidget {
  const SettingsView({super.key});

  @override
  ConsumerState<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends ConsumerState<SettingsView> {
  bool _isClearingData = false;

  void _showAboutApp() {
    showAboutDialog(
      context: context,
      applicationName: 'Easy Shop List',
      applicationVersion: 'Versão 0.1.0',
      applicationIcon: Icon(
        Icons.shopping_basket_outlined,
        size: 36,
        color: Theme.of(context).colorScheme.primary,
      ),
      children: const [
        Text('Organize suas listas de compras em um só lugar.'),
      ],
    );
  }

  Future<void> _confirmClearData() async {
    final shouldClear = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Limpar dados?'),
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

    if (shouldClear != true || !mounted) return;

    setState(() => _isClearingData = true);
    final error = await ref
        .read(myListsViewModelProvider.notifier)
        .clearAllData();
    if (!mounted) return;

    setState(() => _isClearingData = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error ?? 'Todos os dados foram apagados.'),
      ),
    );
  }

  Future<void> _setDarkMode(bool isDark) async {
    try {
      await ref
          .read(themeModeProvider.notifier)
          .setThemeMode(isDark ? ThemeMode.dark : ThemeMode.light);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível salvar o tema.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final themeMode = ref.watch(themeModeProvider);
    final isDarkMode = themeMode == ThemeMode.dark ||
        (themeMode == ThemeMode.system &&
            Theme.of(context).brightness == Brightness.dark);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Configurações'),
        centerTitle: false,
      ),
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
            onTap: _showAboutApp,
          ),
          const Divider(height: 1, indent: 16, endIndent: 16),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 4,
            ),
            leading: Icon(Icons.delete_outline, color: colors.error),
            title: const Text('Limpar Dados'),
            trailing: _isClearingData
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.chevron_right),
            onTap: _isClearingData ? null : _confirmClearData,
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
            onChanged: _setDarkMode,
          ),
          const Divider(height: 1, indent: 16, endIndent: 16),
        ],
      ),
      bottomNavigationBar: AppBottomNavigationBar(
        selectedIndex: 1,
        onDestinationSelected: (index) {
          if (index == 0) Navigator.of(context).pop();
        },
      ),
    );
  }
}
