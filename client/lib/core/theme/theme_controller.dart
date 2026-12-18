import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _darkModeKey = 'darkModeEnabled';

class ThemeController extends ChangeNotifier {
  ThemeMode mode = ThemeMode.light;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    mode = (prefs.getBool(_darkModeKey) ?? false) ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }

  Future<void> toggle() async {
    mode = mode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_darkModeKey, mode == ThemeMode.dark);
  }
}
