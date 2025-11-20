import 'package:resep_indonesia/models/recipe.dart';

/// Normalizes recipe data so every menu has complete metadata and imagery.
class RecipeResolver {
  RecipeResolver._();

  static final Map<String, Recipe> _fallbackByKey = {
    for (final recipe in recipeList)
      if (recipe.key != null) recipe.key!.toLowerCase(): recipe,
  };

  static final Map<String, Recipe> _fallbackByName = {
    for (final recipe in recipeList) recipe.name.toLowerCase(): recipe,
  };

  static List<Recipe> sanitizeAll(Iterable<Recipe> recipes) {
    return recipes.map(ensureComplete).toList();
  }

  static Recipe ensureComplete(Recipe recipe) {
    final fallback = _lookupFallback(recipe);
    final resolvedImage = _resolveImage(recipe, fallback);
    final resolvedDescription = _resolveDescription(recipe, fallback);
    final resolvedIngredients = _sanitizeList(
      recipe.ingredients,
      fallback?.ingredients,
      'Siapkan bahan sesuai kebutuhan resep.',
    );
    final resolvedSteps = _normalizeSteps(recipe.steps, fallback?.steps);
    final resolvedRegion = recipe.region.trim().isNotEmpty
        ? recipe.region
        : fallback?.region ?? 'Nusantara';
    final difficulty = _resolveDifficulty(recipe, fallback);
    final tags = _resolveTags(recipe, fallback, resolvedRegion);
    final mainIngredients =
        _resolveMainIngredients(recipe, fallback, resolvedIngredients);
    final calories = _resolveCalories(recipe, fallback, mainIngredients);

    return recipe.copyWith(
      imageUrl: resolvedImage,
      description: resolvedDescription,
      ingredients: resolvedIngredients,
      steps: resolvedSteps,
      region: resolvedRegion,
      difficulty: difficulty,
      tags: tags,
      mainIngredients: mainIngredients,
      estimatedCalories: calories,
    );
  }

  static Recipe? _lookupFallback(Recipe recipe) {
    final key = recipe.key?.toLowerCase();
    if (key != null && _fallbackByKey.containsKey(key)) {
      return _fallbackByKey[key];
    }
    return _fallbackByName[recipe.name.toLowerCase()];
  }

  static String _resolveImage(Recipe recipe, Recipe? fallback) {
    final trimmed = recipe.imageUrl.trim();
    if (trimmed.isNotEmpty) return trimmed;

    final key = recipe.key?.toLowerCase();
    if (key != null) {
      final curated = _fallbackByKey[key]?.imageUrl.trim();
      if (curated != null && curated.isNotEmpty) return curated;
    }

    final fromName = _fallbackByName[recipe.name.toLowerCase()]?.imageUrl.trim();
    if (fromName != null && fromName.isNotEmpty) return fromName;

    final fb = fallback?.imageUrl.trim() ?? '';
    if (fb.isNotEmpty) return fb;

    // Default generic placeholder that is not tied to Unsplash
    return 'assets:placeholder_recipe';
  }

  static String _resolveDescription(Recipe recipe, Recipe? fallback) {
    final trimmed = recipe.description.trim();
    if (trimmed.isNotEmpty) return trimmed;
    if (fallback != null && fallback.description.trim().isNotEmpty) {
      return fallback.description.trim();
    }
    return 'Resep ${recipe.name} dengan cita rasa autentik Nusantara.';
  }

  static List<String> _sanitizeList(
    List<String> source,
    List<String>? fallback,
    String filler,
  ) {
    final sanitized = source
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList();
    if (sanitized.isNotEmpty) return sanitized;
    if (fallback != null && fallback.isNotEmpty) {
      return List<String>.from(fallback);
    }
    return [filler];
  }

  static List<String> _normalizeSteps(
    List<String> rawSteps,
    List<String>? fallback,
  ) {
    final base = _sanitizeList(
      rawSteps,
      fallback,
      'Ikuti langkah memasak sesuai panduan chef.',
    );
    return List<String>.generate(base.length, (index) {
      final stripped =
          base[index].replaceFirst(RegExp(r'^\d+[\).\s-]*'), '').trim();
      if (stripped.isEmpty) {
        return '${index + 1}. Lakukan langkah memasak berikutnya.';
      }
      final capitalized =
          '${stripped[0].toUpperCase()}${stripped.substring(1)}';
      return '${index + 1}. $capitalized';
    });
  }

  static RecipeDifficulty _resolveDifficulty(Recipe recipe, Recipe? fallback) {
    if (recipe.difficulty != RecipeDifficulty.medium) {
      return recipe.difficulty;
    }
    if (fallback != null && fallback.difficulty != RecipeDifficulty.medium) {
      return fallback.difficulty;
    }

    final minutes = recipe.cookTime > 0
        ? recipe.cookTime
        : fallback?.cookTime ?? 30;
    if (minutes <= 30) return RecipeDifficulty.easy;
    if (minutes <= 75) return RecipeDifficulty.medium;
    return RecipeDifficulty.hard;
  }

  static List<String> _resolveTags(
    Recipe recipe,
    Recipe? fallback,
    String resolvedRegion,
  ) {
    final tags = <String>{
      ...recipe.tags.map(_normalizeTag),
      if (fallback != null) ...fallback.tags.map(_normalizeTag),
    };

    tags.add(resolvedRegion);
    tags.add(recipe.isSpicy ? 'Pedas' : 'Non Pedas');

    final lowerName = recipe.name.toLowerCase();
    if (lowerName.contains('soto') || lowerName.contains('sop')) {
      tags.add('Hidangan Berkuah');
    } else if (lowerName.contains('es') || lowerName.contains('cendol')) {
      tags.add('Minuman & Pencuci Mulut');
    } else if (lowerName.contains('kue')) {
      tags.add('Kudapan');
    } else {
      tags.add('Menu Utama');
    }

    return tags.where((element) => element.isNotEmpty).toList();
  }

  static String _normalizeTag(String tag) {
    final trimmed = tag.trim();
    if (trimmed.isEmpty) return '';
    return trimmed[0].toUpperCase() + trimmed.substring(1);
  }

  static List<String> _resolveMainIngredients(
    Recipe recipe,
    Recipe? fallback,
    List<String> resolvedIngredients,
  ) {
    final ingredients = <String>{
      ...recipe.mainIngredients.map(_standardizeIngredient),
      if (fallback != null)
        ...fallback.mainIngredients.map(_standardizeIngredient),
      ..._guessIngredients(resolvedIngredients),
    };
    return ingredients.where((element) => element.isNotEmpty).toList();
  }

  static Iterable<String> _guessIngredients(List<String> ingredients) sync* {
    for (final item in ingredients) {
      final normalized = item
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-zA-Z\s]'), ' ')
          .trim();
      if (normalized.isEmpty) continue;
      final tokens = normalized
          .split(RegExp(r'\s+'))
          .where((tok) => tok.length > 2)
          .toList();
      if (tokens.isEmpty) continue;
      yield tokens.take(2).join(' ');
    }
  }

  static String _standardizeIngredient(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    return trimmed.split(RegExp(r'\s+')).map((word) {
      if (word.isEmpty) return word;
      return word[0].toUpperCase() + word.substring(1).toLowerCase();
    }).join(' ');
  }

  static int _resolveCalories(
    Recipe recipe,
    Recipe? fallback,
    List<String> mainIngredients,
  ) {
    if (recipe.estimatedCalories > 0) return recipe.estimatedCalories;
    if (fallback != null && fallback.estimatedCalories > 0) {
      return fallback.estimatedCalories;
    }

    final density = recipe.isSpicy ? 40 : 20;
    final base = (recipe.servings * 220) + (recipe.cookTime * 2) + density;
    final bonus = mainIngredients.length * 15;
    final total = base + bonus;
    // Rough estimate per recipe (not per serving)
    return total.clamp(200, 1200).toInt();
  }
}
