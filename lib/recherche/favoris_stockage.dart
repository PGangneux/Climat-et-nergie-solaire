import 'package:shared_preferences/shared_preferences.dart';
 
/// Lecture et écriture des favoris sur l'appareil.
class FavorisStockage {
  static const _cle = 'favoris';
 
  Future<Set<String>> charger() async {
    final prefs = await SharedPreferences.getInstance();
    return {...?prefs.getStringList(_cle)};
  }
 
  Future<void> enregistrer(Set<String> favoris) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_cle, favoris.toList());
  }
}
 