
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class LocalStorageService {
  final SharedPreferencesAsync _preferences = SharedPreferencesAsync();

  Future<List<Map<String, dynamic>>> getList(String key) async {
    final data = await _preferences.getString(key);

    if (data == null) return [];

    final decoded = jsonDecode(data) as List;

    return decoded
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  Future<void> saveList(
    String key,
    List<Map<String, dynamic>> data,
  ) async {
    await _preferences.setString(key, jsonEncode(data));
  }

  Future<void> remove(String key) async {
    await _preferences.remove(key);
  }
}
