import 'package:shared_preferences/shared_preferences.dart';

class FavoritesService {
  FavoritesService._();

  static const _key = 'favorite_recipe_keys';

  static Future<Set<String>> getFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_key) ?? <String>[];
    return list.toSet();
  }

  static Future<void> setFavorite(String recipeKey, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    final set = (prefs.getStringList(_key) ?? <String>[]).toSet();
    if (value)
      set.add(recipeKey);
    else
      set.remove(recipeKey);
    await prefs.setStringList(_key, set.toList());
  }

  static Future<bool> isFavorite(String recipeKey) async {
    final set = await getFavorites();
    return set.contains(recipeKey);
  }
}
