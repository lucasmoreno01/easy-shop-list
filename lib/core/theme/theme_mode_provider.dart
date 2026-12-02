import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final themeModeProvider =
    NotifierProvider<ThemeModeController, ThemeMode>(ThemeModeController.new);

class ThemeModeController extends Notifier<ThemeMode> {
  static const _themeModeKey = 'theme_mode';

  final SharedPreferencesAsync _preferences = SharedPreferencesAsync();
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
      await _preferences.setString(_themeModeKey, themeMode.name);
      if (ref.mounted) state = themeMode;
    } catch (_) {
      _userSelectedTheme = previousUserSelection;
      rethrow;
    }
  }

  Future<void> _loadSavedThemeMode() async {
    try {
      final savedThemeMode = await _preferences.getString(_themeModeKey);
      if (!ref.mounted || _userSelectedTheme || savedThemeMode == null) return;

      state = ThemeMode.values.firstWhere(
        (themeMode) => themeMode.name == savedThemeMode,
        orElse: () => ThemeMode.system,
      );
    } catch (_) {
      // Mantém o tema do sistema se não for possível ler a preferência.
    }
  }
}
