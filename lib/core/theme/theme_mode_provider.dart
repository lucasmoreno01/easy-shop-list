import 'package:easy_shop_list/core/storage/app_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(
  ThemeModeController.new,
);

class ThemeModeController extends Notifier<ThemeMode> {
  bool _userSelectedTheme = false;

  @override
  ThemeMode build() {
    _loadSavedThemeMode();
    return ThemeMode.system;
  }

  Future<void> setThemeMode(ThemeMode themeMode) async {
    final previousUserSelection = _userSelectedTheme;
    _userSelectedTheme = true;

    try {
      await AppDatabase.instance.setSetting('theme_mode', themeMode.name);
      if (ref.mounted) state = themeMode;
    } catch (_) {
      _userSelectedTheme = previousUserSelection;
      rethrow;
    }
  }

  Future<void> _loadSavedThemeMode() async {
    try {
      final savedThemeMode = await AppDatabase.instance.getSetting(
        'theme_mode',
      );
      if (!ref.mounted || _userSelectedTheme || savedThemeMode == null) return;

      state = ThemeMode.values.firstWhere(
        (themeMode) => themeMode.name == savedThemeMode,
        orElse: () => ThemeMode.system,
      );
    } catch (e) {
      throw Exception('Falha ao carregar o tema salvo: $e');
    }
  }
}
