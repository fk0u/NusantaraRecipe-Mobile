import 'dart:convert';

import 'package:resep_indonesia/models/recipe.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DiscoveryPreferences {
  final Set<RecipeDifficulty> difficulties;
  final Set<String> ingredients;
  final String region;
  final bool spicyOnly;
  final int cookTimeLimit;
  final int calorieLimit;
  final int quickFilterIndex;
  final String sortBy;
  final bool advancedPanelExpanded;

  const DiscoveryPreferences({
    required this.difficulties,
    required this.ingredients,
    required this.region,
    required this.spicyOnly,
    required this.cookTimeLimit,
    required this.calorieLimit,
    required this.quickFilterIndex,
    required this.sortBy,
    required this.advancedPanelExpanded,
  });

  factory DiscoveryPreferences.defaults({
    required int cookTimeLimit,
    required int calorieLimit,
  }) {
    return DiscoveryPreferences(
      difficulties: <RecipeDifficulty>{},
      ingredients: <String>{},
      region: 'Semua',
      spicyOnly: false,
      cookTimeLimit: cookTimeLimit,
      calorieLimit: calorieLimit,
      quickFilterIndex: 0,
      sortBy: 'rating',
      advancedPanelExpanded: true,
    );
  }

  DiscoveryPreferences copyWith({
    Set<RecipeDifficulty>? difficulties,
    Set<String>? ingredients,
    String? region,
    bool? spicyOnly,
    int? cookTimeLimit,
    int? calorieLimit,
    int? quickFilterIndex,
    String? sortBy,
    bool? advancedPanelExpanded,
  }) {
    return DiscoveryPreferences(
      difficulties: difficulties ?? this.difficulties,
      ingredients: ingredients ?? this.ingredients,
      region: region ?? this.region,
      spicyOnly: spicyOnly ?? this.spicyOnly,
      cookTimeLimit: cookTimeLimit ?? this.cookTimeLimit,
      calorieLimit: calorieLimit ?? this.calorieLimit,
      quickFilterIndex: quickFilterIndex ?? this.quickFilterIndex,
      sortBy: sortBy ?? this.sortBy,
      advancedPanelExpanded:
          advancedPanelExpanded ?? this.advancedPanelExpanded,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'difficulties': difficulties.map((e) => e.name).toList(),
      'ingredients': ingredients.toList(),
      'region': region,
      'spicyOnly': spicyOnly,
      'cookTimeLimit': cookTimeLimit,
      'calorieLimit': calorieLimit,
      'quickFilterIndex': quickFilterIndex,
      'sortBy': sortBy,
      'advancedPanelExpanded': advancedPanelExpanded,
    };
  }

  factory DiscoveryPreferences.fromJson(
    Map<String, dynamic> json, {
    required int cookTimeLimit,
    required int calorieLimit,
  }) {
    final difficulties = <RecipeDifficulty>{};
    final rawDiffs = json['difficulties'];
    if (rawDiffs is List) {
      for (final entry in rawDiffs) {
        if (entry is! String) continue;
        final match = RecipeDifficulty.values.firstWhere(
          (element) => element.name == entry,
          orElse: () => RecipeDifficulty.medium,
        );
        difficulties.add(match);
      }
    }

    final ingredients = <String>{};
    final rawIng = json['ingredients'];
    if (rawIng is List) {
      for (final entry in rawIng) {
        if (entry is! String) continue;
        if (entry.trim().isEmpty) continue;
        ingredients.add(entry);
      }
    }

    final advancedExpandedRaw = json['advancedPanelExpanded'];
    final advancedPanelExpanded =
        advancedExpandedRaw is bool ? advancedExpandedRaw : true;

    return DiscoveryPreferences(
      difficulties: difficulties,
      ingredients: ingredients,
      region: (json['region'] ?? 'Semua').toString(),
      spicyOnly: json['spicyOnly'] == true,
      cookTimeLimit: _parseInt(json['cookTimeLimit'], cookTimeLimit),
      calorieLimit: _parseInt(json['calorieLimit'], calorieLimit),
      quickFilterIndex: (json['quickFilterIndex'] as int?) ?? 0,
      sortBy: (json['sortBy'] as String?) ?? 'rating',
      advancedPanelExpanded: advancedPanelExpanded,
    );
  }
}

class DiscoveryPreferencesService {
  DiscoveryPreferencesService._();

  static const _prefsKey = 'discovery_preferences_v1';

  static Future<DiscoveryPreferences> load({
    required int cookTimeLimit,
    required int calorieLimit,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null) {
      return DiscoveryPreferences.defaults(
        cookTimeLimit: cookTimeLimit,
        calorieLimit: calorieLimit,
      );
    }
    try {
      final map = jsonDecode(raw);
      if (map is Map<String, dynamic>) {
        final loaded = DiscoveryPreferences.fromJson(
          map,
          cookTimeLimit: cookTimeLimit,
          calorieLimit: calorieLimit,
        );
        return DiscoveryPreferences(
          difficulties: loaded.difficulties,
          ingredients: loaded.ingredients,
          region: loaded.region,
          spicyOnly: loaded.spicyOnly,
          cookTimeLimit:
              loaded.cookTimeLimit.clamp(0, cookTimeLimit).toInt(),
          calorieLimit: loaded.calorieLimit.clamp(0, calorieLimit).toInt(),
          quickFilterIndex: loaded.quickFilterIndex,
          sortBy: loaded.sortBy,
          advancedPanelExpanded: loaded.advancedPanelExpanded,
        );
      }
    } catch (_) {}
    return DiscoveryPreferences.defaults(
      cookTimeLimit: cookTimeLimit,
      calorieLimit: calorieLimit,
    );
  }

  static Future<void> save(DiscoveryPreferences prefs) async {
    final storage = await SharedPreferences.getInstance();
    await storage.setString(_prefsKey, jsonEncode(prefs.toJson()));
  }
}

int _parseInt(dynamic value, int fallback) {
  if (value is num) return value.round();
  if (value is String) {
    final parsed = int.tryParse(value);
    if (parsed != null) return parsed;
  }
  return fallback;
}
