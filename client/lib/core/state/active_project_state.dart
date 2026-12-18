import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _activeProjectIdKey = 'activeProjectId';

/// Tüm modüllerde (Gelir/Gider, Şantiye Defteri, Hakediş vb.) ortak olarak
/// kullanılabilecek, kullanıcının seçtiği "aktif proje" bilgisini tutar.
class ActiveProjectState extends ChangeNotifier {
  String? activeProjectId;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    activeProjectId = prefs.getString(_activeProjectIdKey);
    notifyListeners();
  }

  Future<void> setActiveProjectId(String? id) async {
    activeProjectId = id;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    if (id == null) {
      await prefs.remove(_activeProjectIdKey);
    } else {
      await prefs.setString(_activeProjectIdKey, id);
    }
  }
}
