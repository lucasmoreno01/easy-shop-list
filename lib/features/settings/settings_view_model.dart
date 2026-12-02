import 'package:easy_shop_list/core/theme/theme_mode_provider.dart';
import 'package:easy_shop_list/features/list_items/my_lists_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final settingsViewModelProvider =
    NotifierProvider<SettingsViewModel, bool>(SettingsViewModel.new);

class SettingsViewModel extends Notifier<bool> {
  @override
  bool build() => false;

  Future<String?> clearAllData() async {
    if (state) return null;

    state = true;
    final error = await ref
        .read(myListsViewModelProvider.notifier)
        .clearAllData();
    if (ref.mounted) state = false;
    return error;
  }

  Future<void> setDarkMode(bool isDark) async {
    try {
      await ref
          .read(themeModeProvider.notifier)
          .setThemeMode(isDark ? ThemeMode.dark : ThemeMode.light);
    } catch (e) {
      throw Exception('Não foi possível salvar o tema: $e');
    }
  }
}
