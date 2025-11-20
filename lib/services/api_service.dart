import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:resep_indonesia/models/recipe.dart';

class ApiService {
  ApiService._();
  static const String baseUrl = 'https://masak-apa.tomorisakura.vercel.app';

  /// Fetch recipes (page is optional)
  static Future<List<Recipe>> fetchRecipes(
      {int page = 1, int limit = 10}) async {
    final uri = Uri.parse('$baseUrl/api/recipes/$page');
    final resp = await http.get(uri);
    if (resp.statusCode != 200) return [];

    final body = json.decode(resp.body);
    final List items = _extractListFromBody(body);
    return items.map<Recipe>((item) => _parseRecipe(item)).toList();
  }

  static Future<List<Recipe>> searchRecipes(String q) async {
    final uri =
        Uri.parse('$baseUrl/api/search/?q=${Uri.encodeQueryComponent(q)}');
    final resp = await http.get(uri);
    if (resp.statusCode != 200) return [];

    final body = json.decode(resp.body);
    final List items = _extractListFromBody(body);
    return items.map<Recipe>((item) => _parseRecipe(item)).toList();
  }

  static Future<Recipe?> fetchRecipeDetail(String key) async {
    final uri = Uri.parse('$baseUrl/api/recipe/$key');
    final resp = await http.get(uri);
    if (resp.statusCode != 200) return null;

    final body = json.decode(resp.body);
    if (body is Map<String, dynamic>) return _parseRecipe(body);
    return null;
  }

  // Best-effort parser: maps common masak-apa fields to our Recipe model
  static Recipe _parseRecipe(dynamic jsonItem) {
    if (jsonItem is! Map) jsonItem = {};
    final Map<String, dynamic> map = Map<String, dynamic>.from(jsonItem);

    String name = map['title'] ?? map['name'] ?? map['title_recipe'] ?? 'Resep';
      String imageUrl = (map['thumb'] ?? map['image'] ?? map['photo'] ?? '')
          .toString()
          .trim();
    String region = map['area'] ?? map['region'] ?? map['origin'] ?? '';
    String? key = map['key'] ?? map['key_recipe'] ?? map['slug'] ?? map['link'];

    // cookTime may be string like "30 menit" or number
    int cookTime = 0;
    try {
      final times = map['times'] ?? map['cookTime'] ?? '';
      if (times is int) cookTime = times;
      if (times is String) {
        final digits = RegExp(r'\d+').stringMatch(times) ?? '0';
        cookTime = int.tryParse(digits) ?? 0;
      }
    } catch (_) {}

    int servings = 1;
    try {
      final portions = map['servings'] ?? map['portion'] ?? map['serves'] ?? '';
      if (portions is int) servings = portions;
      if (portions is String) {
        final digits = RegExp(r'\d+').stringMatch(portions) ?? '1';
        servings = int.tryParse(digits) ?? 1;
      }
    } catch (_) {}

    double rating = 4.6;
    try {
      final r = map['rating'] ?? map['rate'];
      if (r is num) rating = r.toDouble();
      if (r is String) rating = double.tryParse(r) ?? rating;
    } catch (_) {}

    bool isSpicy = false;
    try {
      final spicy = map['isSpicy'] ?? map['spicy'];
      if (spicy is bool) isSpicy = spicy;
      if (spicy is String)
        isSpicy = spicy.toLowerCase().contains('pedas') || spicy == 'true';
    } catch (_) {}

    String description =
        map['desc'] ?? map['description'] ?? map['short_desc'] ?? '';

    List<String> ingredients = [];
    try {
      final ing = map['ingredients'] ?? map['ingredient'] ?? map['bahan'] ?? [];
      if (ing is List)
        ingredients = List<String>.from(ing.map((e) => e.toString()));
      if (ing is String)
        ingredients = ing
            .split('\n')
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty)
            .toList();
    } catch (_) {}

    List<String> steps = [];
    try {
      final st = map['steps'] ??
          map['step'] ??
          map['instructions'] ??
          map['cara'] ??
          [];
      if (st is List) steps = List<String>.from(st.map((e) => e.toString()));
      if (st is String)
        steps = st
            .split(RegExp(r'\r?\n'))
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty)
            .toList();
    } catch (_) {}

      // Use the imageUrl directly without a placeholder
      if (imageUrl.isEmpty) {
        imageUrl = ''; // Handle missing image case appropriately
      }

    return Recipe(
      key: key,
      name: name,
      imageUrl: imageUrl,
      region: region.isNotEmpty ? region : 'Indonesia',
      cookTime: cookTime > 0 ? cookTime : 30,
      servings: servings,
      rating: rating,
      isSpicy: isSpicy,
      description: description.toString(),
      ingredients:
          ingredients.isNotEmpty ? ingredients : ['Bahan sesuai resep'],
      steps: steps.isNotEmpty ? steps : ['Langkah mengikuti resep.'],
      difficulty: _difficultyFromMap(map, cookTime),
      tags: _extractTags(map, region, isSpicy),
      mainIngredients: _extractMainIngredients(ingredients),
      estimatedCalories: _parseCalories(map, servings, cookTime),
    );
  }

  // Utility: extract a List of items from various API response shapes.
  static List _extractListFromBody(dynamic body) {
    if (body is List) return body;
    if (body is Map) {
      // common wrappers
      if (body['results'] is List) return body['results'];
      if (body['data'] is List) return body['data'];
      if (body['recipes'] is List) return body['recipes'];

      // fallback: find first List value in the map
      for (final v in body.values) {
        if (v is List) return v;
      }
    }
    return <dynamic>[];
  }

  static RecipeDifficulty _difficultyFromMap(
    Map<String, dynamic> map,
    int cookTime,
  ) {
    final raw = (map['difficulty'] ?? map['dificulty'] ?? '').toString().toLowerCase();
    if (raw.contains('mudah') || raw.contains('easy')) {
      return RecipeDifficulty.easy;
    }
    if (raw.contains('sulit') || raw.contains('hard')) {
      return RecipeDifficulty.hard;
    }
    if (raw.contains('sedang') || raw.contains('medium')) {
      return RecipeDifficulty.medium;
    }

    if (cookTime <= 30 && cookTime > 0) return RecipeDifficulty.easy;
    if (cookTime >= 90) return RecipeDifficulty.hard;
    return RecipeDifficulty.medium;
  }

  static List<String> _extractTags(
    Map<String, dynamic> map,
    String region,
    bool isSpicy,
  ) {
    final tags = <String>{};
    void addValue(dynamic value) {
      if (value == null) return;
      if (value is List) {
        for (final item in value) addValue(item);
        return;
      }
      final text = value.toString().trim();
      if (text.isEmpty) return;
      tags.add(text[0].toUpperCase() + text.substring(1));
    }

    addValue(region);
    addValue(map['category']);
    addValue(map['cuisine']);
    addValue(map['needItem']);
    addValue(map['tags']);
    tags.add(isSpicy ? 'Pedas' : 'Non Pedas');

    return tags.where((element) => element.isNotEmpty).toList();
  }

  static List<String> _extractMainIngredients(List<String> ingredients) {
    if (ingredients.isEmpty) return const [];
    final normalized = <String>{};
    for (final raw in ingredients) {
      final clean = raw.replaceAll(RegExp(r'^[0-9.,/\-]+'), '').trim();
      if (clean.isEmpty) continue;
      final words = clean.split(RegExp(r'\s+'));
      if (words.isEmpty) continue;
      final candidate = words.take(2).join(' ').trim();
      if (candidate.isEmpty) continue;
      normalized.add(candidate[0].toUpperCase() + candidate.substring(1));
      if (normalized.length >= 6) break;
    }
    return normalized.toList();
  }

  static int _parseCalories(Map<String, dynamic> map, int servings, int cookTime) {
    final nutrition = map['calories'] ?? map['calorie'] ?? map['nutrition'];
    if (nutrition is num) return nutrition.clamp(100, 1500).round();
    if (nutrition is String) {
      final digits = RegExp(r'\d+').stringMatch(nutrition);
      if (digits != null) {
        final value = int.tryParse(digits);
        if (value != null) return value.clamp(120, 1500);
      }
    }

    final base = (servings * 200) + (cookTime * 3);
    return base.clamp(180, 1200);
  }
}
