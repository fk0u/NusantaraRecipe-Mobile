import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:resep_indonesia/models/recipe.dart';
import 'package:resep_indonesia/pages/detail_page.dart';
import 'package:resep_indonesia/services/api_service.dart';
import 'package:resep_indonesia/services/discovery_preferences.dart';
import 'package:resep_indonesia/services/recipe_resolver.dart';
import 'package:resep_indonesia/theme.dart';
import 'package:resep_indonesia/widgets/recipe_grid.dart';
import 'package:resep_indonesia/widgets/recipe_image.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final PageController _heroController;
  final TextEditingController _searchController = TextEditingController();

  late final List<_CategoryFilter> _filters = [
    _CategoryFilter('Semua', (recipe) => true),
    _CategoryFilter('Pedas', (recipe) => recipe.isSpicy),
    _CategoryFilter('Cepat saji', (recipe) => recipe.cookTime <= 30),
    _CategoryFilter('Tradisional', (recipe) => recipe.cookTime >= 45),
    _CategoryFilter('Penutup', _isDessert),
  ];

  int _selectedFilter = 0;
  List<Recipe> _recipes = RecipeResolver.sanitizeAll(recipeList);
  String _searchQuery = '';
  String _sortBy = 'rating';
  bool _isLoading = false;
  String? _errorMessage;
  Set<RecipeDifficulty> _difficultyFilters = <RecipeDifficulty>{};
  Set<String> _ingredientFilters = <String>{};
  String _regionFilter = 'Semua';
  bool _spicyOnly = false;
  int _cookTimeLimit = 0;
  int _calorieLimit = 0;
  bool _advancedFiltersExpanded = true;

  @override
  void initState() {
    super.initState();
    _heroController = PageController(viewportFraction: 0.85);
    _searchController.addListener(_handleSearchChange);
    _applyLocalRecipes();
    _loadDiscoveryPreferences();
    _loadRecipes();
  }

  @override
  void reassemble() {
    super.reassemble();
    if (kDebugMode) {
      setState(_applyLocalRecipes);
    }
  }

  @override
  void dispose() {
    _searchController.removeListener(_handleSearchChange);
    _heroController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _handleSearchChange() {
    final query = _searchController.text.trim();
    if (query == _searchQuery) return;
    setState(() => _searchQuery = query);
  }

  int get _cookTimeCeiling {
    if (_recipes.isEmpty) return 180;
    final values = _recipes
        .map((recipe) => recipe.cookTime)
        .where((value) => value > 0)
        .toList();
    if (values.isEmpty) return 180;
    return values.reduce(math.max);
  }

  int get _calorieCeiling {
    if (_recipes.isEmpty) return 900;
    final values = _recipes
        .map((recipe) => recipe.estimatedCalories)
        .where((value) => value > 0)
        .toList();
    if (values.isEmpty) return 900;
    return values.reduce(math.max);
  }

  List<String> get _regionOptions {
    final regions = <String>{'Semua'};
    for (final recipe in _recipes) {
      final region = recipe.region.trim();
      if (region.isNotEmpty) regions.add(region);
    }
    final list = regions.toList()
      ..remove('Semua')
      ..sort();
    list.insert(0, 'Semua');
    return list;
  }

  List<String> get _popularIngredients {
    final counts = <String, int>{};
    for (final recipe in _recipes) {
      for (final ingredient in recipe.mainIngredients) {
        final normalized = ingredient.trim();
        if (normalized.isEmpty) continue;
        counts[normalized] = (counts[normalized] ?? 0) + 1;
      }
    }
    final sorted = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return sorted.map((entry) => entry.key).take(8).toList();
  }

  bool get _hasAdvancedFilters {
    final cookLimited =
        _cookTimeLimit > 0 && _cookTimeLimit < _cookTimeCeiling;
    final calorieLimited =
        _calorieLimit > 0 && _calorieLimit < _calorieCeiling;
    return _difficultyFilters.isNotEmpty ||
        _ingredientFilters.isNotEmpty ||
        _regionFilter != 'Semua' ||
        _spicyOnly ||
        cookLimited ||
        calorieLimited;
  }

  bool get _hasQuickFilter => _selectedFilter != 0;

  List<_ActiveFilterToken> get _activeFilterTokens {
    final tokens = <_ActiveFilterToken>[];

    if (_searchQuery.isNotEmpty) {
      tokens.add(
        _ActiveFilterToken(
          label: 'Cari: "$_searchQuery"',
          onRemove: _clearSearchQuery,
        ),
      );
    }

    if (_hasQuickFilter) {
      tokens.add(
        _ActiveFilterToken(
          label: 'Kategori: ${_filters[_selectedFilter].label}',
          onRemove: _resetQuickFilter,
        ),
      );
    }

    for (final difficulty in RecipeDifficulty.values) {
      if (!_difficultyFilters.contains(difficulty)) continue;
      tokens.add(
        _ActiveFilterToken(
          label: 'Kesulitan: ${_difficultyLabel(difficulty)}',
          onRemove: () => _toggleDifficulty(difficulty),
        ),
      );
    }

    if (_regionFilter != 'Semua') {
      tokens.add(
        _ActiveFilterToken(
          label: 'Daerah: $_regionFilter',
          onRemove: () => _selectRegion('Semua'),
        ),
      );
    }

    if (_spicyOnly) {
      tokens.add(
        _ActiveFilterToken(
          label: 'Pedas saja',
          onRemove: () => _setSpicyOnly(false),
        ),
      );
    }

    final sortedIngredients = _ingredientFilters.toList()..sort();
    for (final ingredient in sortedIngredients) {
      tokens.add(
        _ActiveFilterToken(
          label: 'Bahan: $ingredient',
          onRemove: () => _toggleIngredient(ingredient),
        ),
      );
    }

    final hasCookLimit =
        _cookTimeLimit > 0 && _cookTimeLimit < _cookTimeCeiling;
    if (hasCookLimit) {
      tokens.add(
        _ActiveFilterToken(
          label: '≤ $_cookTimeLimit mnt',
          onRemove: () => _setCookTimeLimit(_cookTimeCeiling),
        ),
      );
    }

    final hasCalorieLimit =
        _calorieLimit > 0 && _calorieLimit < _calorieCeiling;
    if (hasCalorieLimit) {
      tokens.add(
        _ActiveFilterToken(
          label: '≤ $_calorieLimit kkal',
          onRemove: () => _setCalorieLimit(_calorieCeiling),
        ),
      );
    }

    return tokens;
  }

  Future<void> _loadDiscoveryPreferences() async {
    final prefs = await DiscoveryPreferencesService.load(
      cookTimeLimit: _cookTimeCeiling,
      calorieLimit: _calorieCeiling,
    );
    if (!mounted) return;
    setState(() {
      _selectedFilter = prefs.quickFilterIndex.clamp(0, _filters.length - 1);
      _sortBy = prefs.sortBy;
      _difficultyFilters = {...prefs.difficulties};
      _ingredientFilters = {...prefs.ingredients};
      _regionFilter = prefs.region;
      _spicyOnly = prefs.spicyOnly;
      _cookTimeLimit = prefs.cookTimeLimit;
      _calorieLimit = prefs.calorieLimit;
      _advancedFiltersExpanded = prefs.advancedPanelExpanded;
    });
  }

  void _persistDiscoveryPreferences() {
    DiscoveryPreferencesService.save(
      DiscoveryPreferences(
        difficulties: _difficultyFilters,
        ingredients: _ingredientFilters,
        region: _regionFilter,
        spicyOnly: _spicyOnly,
        cookTimeLimit: _cookTimeLimit,
        calorieLimit: _calorieLimit,
        quickFilterIndex: _selectedFilter,
        sortBy: _sortBy,
        advancedPanelExpanded: _advancedFiltersExpanded,
      ),
    );
  }

  void _refreshFilterBounds() {
    final cookMax = _cookTimeCeiling;
    final calorieMax = _calorieCeiling;
    if (_cookTimeLimit == 0 || _cookTimeLimit > cookMax) {
      _cookTimeLimit = cookMax;
    }
    if (_calorieLimit == 0 || _calorieLimit > calorieMax) {
      _calorieLimit = calorieMax;
    }
  }

  void _updateRecipes(List<Recipe> source) {
    _recipes = RecipeResolver.sanitizeAll(source);
    _refreshFilterBounds();
  }

  void _clearAdvancedFilters() {
    _difficultyFilters.clear();
    _ingredientFilters.clear();
    _regionFilter = 'Semua';
    _spicyOnly = false;
    _cookTimeLimit = _cookTimeCeiling;
    _calorieLimit = _calorieCeiling;
  }

  void _resetAdvancedFilters() {
    setState(_clearAdvancedFilters);
    _persistDiscoveryPreferences();
  }

  void _resetQuickFilter() {
    if (!_hasQuickFilter) return;
    setState(() => _selectedFilter = 0);
    _persistDiscoveryPreferences();
  }

  void _clearSearchQuery() {
    if (_searchQuery.isEmpty) return;
    setState(() {
      _searchController.clear();
      _searchQuery = '';
    });
  }

  void _resetAllFilters() {
    setState(() {
      _selectedFilter = 0;
      _searchController.clear();
      _searchQuery = '';
      _clearAdvancedFilters();
      _advancedFiltersExpanded = true;
    });
    _persistDiscoveryPreferences();
  }

  void _setAdvancedFiltersExpanded(bool expanded) {
    if (_advancedFiltersExpanded == expanded) return;
    setState(() => _advancedFiltersExpanded = expanded);
    _persistDiscoveryPreferences();
  }

  void _toggleAdvancedFiltersExpanded() {
    _setAdvancedFiltersExpanded(!_advancedFiltersExpanded);
  }

  void _toggleDifficulty(RecipeDifficulty difficulty) {
    setState(() {
      if (_difficultyFilters.contains(difficulty)) {
        _difficultyFilters.remove(difficulty);
      } else {
        _difficultyFilters.add(difficulty);
      }
    });
    _persistDiscoveryPreferences();
  }

  void _toggleIngredient(String ingredient) {
    setState(() {
      if (_ingredientFilters.contains(ingredient)) {
        _ingredientFilters.remove(ingredient);
      } else {
        _ingredientFilters.add(ingredient);
      }
    });
    _persistDiscoveryPreferences();
  }

  void _selectRegion(String region) {
    setState(() => _regionFilter = region);
    _persistDiscoveryPreferences();
  }

  void _setSpicyOnly(bool value) {
    setState(() => _spicyOnly = value);
    _persistDiscoveryPreferences();
  }

  void _setCookTimeLimit(int minutes) {
    final capped = minutes.clamp(0, _cookTimeCeiling);
    setState(() => _cookTimeLimit = capped);
    _persistDiscoveryPreferences();
  }

  void _setCalorieLimit(int calories) {
    final capped = calories.clamp(0, _calorieCeiling);
    setState(() => _calorieLimit = capped);
    _persistDiscoveryPreferences();
  }

  String _normalizeToken(String value) => value.toLowerCase().trim();

  bool _matchesSearch(Recipe recipe, String keyword) {
    final lower = keyword.toLowerCase();
    if (recipe.name.toLowerCase().contains(lower)) return true;
    if (recipe.region.toLowerCase().contains(lower)) return true;
    if (recipe.description.toLowerCase().contains(lower)) return true;
    if (recipe.tags.any((tag) => tag.toLowerCase().contains(lower))) {
      return true;
    }
    if (recipe.mainIngredients
        .any((ing) => ing.toLowerCase().contains(lower))) {
      return true;
    }
    return false;
  }

  bool _matchesIngredientFilter(Recipe recipe) {
    if (_ingredientFilters.isEmpty) return true;
    final normalizedIngredients =
        recipe.mainIngredients.map(_normalizeToken).toSet();
    for (final ingredient in _ingredientFilters) {
      if (normalizedIngredients.contains(_normalizeToken(ingredient))) {
        return true;
      }
    }
    return false;
  }

  String _resultSummary(int count) {
    if (count == 0) {
      return 'Belum ada resep yang cocok dengan preferensi saat ini.';
    }

    final base = count == 1 ? '1 resep ditemukan' : '$count resep ditemukan';
    if (_searchQuery.isNotEmpty) {
      return '$base untuk "$_searchQuery"';
    }
    if (_hasAdvancedFilters || _hasQuickFilter) {
      return '$base yang sesuai filter aktif.';
    }
    return '$base siap kamu coba.';
  }

  List<Recipe> get _visibleRecipes {
    Iterable<Recipe> filtered = _recipes.where(_filters[_selectedFilter].matcher);

    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((recipe) => _matchesSearch(recipe, _searchQuery));
    }

    if (_regionFilter != 'Semua') {
      filtered = filtered.where(
        (recipe) => recipe.region.toLowerCase() == _regionFilter.toLowerCase(),
      );
    }

    if (_difficultyFilters.isNotEmpty) {
      filtered = filtered.where(
        (recipe) => _difficultyFilters.contains(recipe.difficulty),
      );
    }

    if (_spicyOnly) {
      filtered = filtered.where((recipe) => recipe.isSpicy);
    }

    if (_ingredientFilters.isNotEmpty) {
      filtered = filtered.where(_matchesIngredientFilter);
    }

    if (_cookTimeLimit > 0 && _cookTimeLimit < _cookTimeCeiling) {
      filtered = filtered.where((recipe) => recipe.cookTime <= _cookTimeLimit);
    }

    if (_calorieLimit > 0 && _calorieLimit < _calorieCeiling) {
      filtered = filtered.where(
        (recipe) => recipe.estimatedCalories <= _calorieLimit,
      );
    }

    final sorted = filtered.toList();
    sorted.sort((a, b) {
      switch (_sortBy) {
        case 'cookTime':
          return a.cookTime.compareTo(b.cookTime);
        case 'name':
          return a.name.compareTo(b.name);
        default:
          return b.rating.compareTo(a.rating);
      }
    });
    return sorted;
  }

  bool _isDessert(Recipe recipe) {
    const indicators = [
      'es ',
      'es-',
      'kue',
      'cake',
      'puding',
      'kolak',
      'lapis',
      'klepon',
      'dadar',
      'manis',
    ];
    final lower = recipe.name.toLowerCase();
    return indicators.any((keyword) => lower.contains(keyword));
  }

  void _applyLocalRecipes() {
    _updateRecipes(recipeList);
  }

  Future<void> _loadRecipes({bool triggeredByRefresh = false}) async {
    if (!triggeredByRefresh) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final remote = await ApiService.fetchRecipes(page: 1);
      if (!mounted) return;
      if (remote.isNotEmpty) {
        setState(() {
          _updateRecipes(remote);
          _errorMessage = null;
        });
      } else {
        setState(() {
          _updateRecipes(recipeList);
          _errorMessage =
              'Menggunakan koleksi offline karena server belum menyediakan data.';
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage =
            'Gagal memuat resep terbaru. Menampilkan koleksi offline.';
        _updateRecipes(recipeList);
      });
    } finally {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  Future<void> _onRefresh() => _loadRecipes(triggeredByRefresh: true);

  @override
  Widget build(BuildContext context) {
    const double edge = 24;
    final recipes = _visibleRecipes;
    final heroRecipes = _recipes.take(5).toList();
    final quickBites =
        _recipes.where((recipe) => recipe.cookTime <= 35).take(8).toList();
    final desserts = _recipes.where(_isDessert).take(10).toList();
    final activeTokens = _activeFilterTokens;
    final resultSummary = _resultSummary(recipes.length);

    Recipe? minCook;
    Recipe? topRating;
    if (recipes.isNotEmpty) {
      minCook = recipes.reduce(
        (a, b) => a.cookTime <= b.cookTime ? a : b,
      );
      topRating = recipes.reduce(
        (a, b) => a.rating >= b.rating ? a : b,
      );
    }

    return Scaffold(
      backgroundColor: creamColor,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final bool isWide = constraints.maxWidth >= 768;
            const double maxContentWidth = 960;
            final double extraSpace = constraints.maxWidth > maxContentWidth
                ? (constraints.maxWidth - maxContentWidth) / 2
                : 0;
            final double horizontalPadding = edge + extraSpace;

            return RefreshIndicator(
              onRefresh: _onRefresh,
              edgeOffset: 16,
              displacement: 32,
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        horizontalPadding,
                        isWide ? 32 : 24,
                        horizontalPadding,
                        12,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Nusantara Recipe',
                            style: blackTextStyle.copyWith(
                              fontSize: isWide ? 36 : 28,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Eksplor hidangan otentik dari Sabang sampai Merauke.',
                            style: greyTextStyle.copyWith(fontSize: 15),
                          ),
                          const SizedBox(height: 24),
                          _SearchField(
                            controller: _searchController,
                            query: _searchQuery,
                            onClear: () {
                              _searchController.clear();
                              FocusScope.of(context).unfocus();
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_isLoading)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          horizontalPadding,
                          0,
                          horizontalPadding,
                          16,
                        ),
                        child: const LinearProgressIndicator(minHeight: 4),
                      ),
                    ),
                  if (_errorMessage != null)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          horizontalPadding,
                          0,
                          horizontalPadding,
                          16,
                        ),
                        child: _ErrorBanner(
                          message: _errorMessage!,
                          onRetry: () => _loadRecipes(),
                        ),
                      ),
                    ),
                  SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.only(bottom: 24),
                    child: heroRecipes.isEmpty
                        ? const SizedBox.shrink()
                        : SizedBox(
                            height: isWide ? 280 : 250,
                            child: PageView.builder(
                              controller: _heroController,
                              itemCount: heroRecipes.length,
                              itemBuilder: (context, index) => _HeroRecipeCard(
                                recipe: heroRecipes[index],
                                controller: _heroController,
                                index: index,
                                onTap: () => _openRecipe(heroRecipes[index]),
                              ),
                            ),
                          ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                    ),
                    child: _FilterChips(
                      filters: _filters,
                      selectedIndex: _selectedFilter,
                      onSelected: (index) {
                        setState(() => _selectedFilter = index);
                        _persistDiscoveryPreferences();
                      },
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      horizontalPadding,
                      16,
                      horizontalPadding,
                      0,
                    ),
                    child: ClipRect(
                      child: AnimatedCrossFade(
                        firstChild: KeyedSubtree(
                          key: const ValueKey('advanced-expanded'),
                          child: _AdvancedFilterPanel(
                            selectedDifficulties: _difficultyFilters,
                            onDifficultyToggle: _toggleDifficulty,
                            availableRegions: _regionOptions,
                            selectedRegion: _regionFilter,
                            onRegionSelected: _selectRegion,
                            popularIngredients: _popularIngredients,
                            selectedIngredients: _ingredientFilters,
                            onIngredientToggle: _toggleIngredient,
                            spicyOnly: _spicyOnly,
                            onSpicyChanged: _setSpicyOnly,
                            cookTimeLimit: _cookTimeLimit,
                            cookTimeCeiling: _cookTimeCeiling,
                            onCookTimeChanged: _setCookTimeLimit,
                            calorieLimit: _calorieLimit,
                            calorieCeiling: _calorieCeiling,
                            onCalorieChanged: _setCalorieLimit,
                            filtersActive: _hasAdvancedFilters,
                            onReset: _resetAdvancedFilters,
                            onToggleVisibility: () =>
                                _setAdvancedFiltersExpanded(false),
                          ),
                        ),
                        secondChild: KeyedSubtree(
                          key: const ValueKey('advanced-collapsed'),
                          child: _CollapsedFilterPanel(
                            hasActiveFilters: _hasAdvancedFilters,
                            onExpand: () =>
                                _setAdvancedFiltersExpanded(true),
                            onReset: _hasAdvancedFilters
                                ? _resetAdvancedFilters
                                : null,
                          ),
                        ),
                        crossFadeState: _advancedFiltersExpanded
                            ? CrossFadeState.showFirst
                            : CrossFadeState.showSecond,
                        duration: const Duration(milliseconds: 280),
                        firstCurve: Curves.easeOutCubic,
                        secondCurve: Curves.easeInCubic,
                        sizeCurve: Curves.easeInOut,
                        alignment: Alignment.topCenter,
                      ),
                    ),
                  ),
                ),
                if (activeTokens.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        horizontalPadding,
                        12,
                        horizontalPadding,
                        0,
                      ),
                      child: _ActiveFilterSummary(
                        tokens: activeTokens,
                        onClear: _resetAllFilters,
                      ),
                    ),
                  ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      horizontalPadding,
                      22,
                      horizontalPadding,
                      6,
                    ),
                    child: _InsightRow(
                      recipeCount: recipes.length,
                      fastestRecipe: minCook,
                      heroRecipe: topRating,
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: _SectionHeader(
                    horizontalPadding: horizontalPadding,
                    title: 'Quick Bites',
                    subtitle: 'Menu siap saji < 35 menit',
                    trailing: IconButton(
                      onPressed: () => setState(() => _sortBy = 'cookTime'),
                      icon: Icon(Icons.flash_on, color: chiliRed),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 170,
                    child: ListView.separated(
                      padding: EdgeInsets.symmetric(
                        horizontal: horizontalPadding,
                      ),
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      itemBuilder: (context, index) {
                        final recipe = quickBites[index];
                        return _MiniRecipeCard(
                          recipe: recipe,
                          onTap: () => _openRecipe(recipe),
                        );
                      },
                      separatorBuilder: (_, __) => const SizedBox(width: 16),
                      itemCount: quickBites.length,
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: _SectionHeader(
                    horizontalPadding: horizontalPadding,
                    title: 'Dessert & Manis',
                    subtitle: 'Penutup dingin dan legit favorit',
                    trailing: IconButton(
                      onPressed: () => setState(() => _selectedFilter = 4),
                      icon: Icon(Icons.icecream, color: turmericColor),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 120,
                    child: ListView.builder(
                      padding: EdgeInsets.symmetric(
                        horizontal: horizontalPadding,
                      ),
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      itemCount: desserts.length,
                      itemBuilder: (context, index) {
                        final recipe = desserts[index];
                        return _DessertChip(
                          recipe: recipe,
                          onTap: () => _openRecipe(recipe),
                        );
                      },
                    ),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    24,
                    horizontalPadding,
                    12,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Pilihan Populer',
                              style: regulerTextStyle.copyWith(fontSize: 18),
                            ),
                            _SortMenu(
                              sortBy: _sortBy,
                              onChanged: (value) {
                                setState(() => _sortBy = value);
                                _persistDiscoveryPreferences();
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          resultSummary,
                          style: greyTextStyle.copyWith(fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.symmetric(
                    horizontal: horizontalPadding == edge ? 0 : horizontalPadding - edge,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: RecipeGrid(
                      recipes: recipes,
                      enableScroll: false,
                      emptyState: _DiscoveryEmptyState(
                        query: _searchQuery,
                        hasQuery: _searchQuery.isNotEmpty,
                        hasAdvancedFilters: _hasAdvancedFilters,
                        hasQuickFilter: _hasQuickFilter,
                        onClearAll: _hasAdvancedFilters || _hasQuickFilter
                            ? _resetAllFilters
                            : null,
                        onClearQuery: _searchQuery.isNotEmpty ? _clearSearchQuery : null,
                        onClearQuickFilter: _hasQuickFilter ? _resetQuickFilter : null,
                      ),
                    ),
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 80)),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  void _openRecipe(Recipe recipe) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => DetailPage(recipe: recipe)),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorBanner({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: chiliRed.withAlpha(20),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded, color: chiliRed),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: regulerTextStyle.copyWith(
                color: chiliRed,
                height: 1.4,
              ),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: const Text('Coba Lagi'),
          ),
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  final TextEditingController controller;
  final String query;
  final VoidCallback onClear;

  const _SearchField({
    required this.controller,
    required this.query,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: whiteColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha((0.05 * 255).round()),
            blurRadius: 25,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(Icons.search, color: greyColor),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: controller,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration.collapsed(
                hintText: 'Cari resep favoritmu...',
                hintStyle: greyTextStyle,
              ),
              style: greyTextStyle,
            ),
          ),
          if (query.isNotEmpty)
            IconButton(
              onPressed: onClear,
              icon: Icon(Icons.close, color: greyColor),
            )
          else
            Icon(Icons.mic_none, color: chiliRed),
        ],
      ),
    );
  }
}

class _HeroRecipeCard extends StatelessWidget {
  final Recipe recipe;
  final PageController controller;
  final int index;
  final VoidCallback onTap;

  const _HeroRecipeCard({
    required this.recipe,
    required this.controller,
    required this.index,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        var value = 1.0;
        if (controller.position.haveDimensions) {
          final page = controller.page ?? controller.initialPage.toDouble();
          value = (1 - (page - index).abs() * 0.08).clamp(0.9, 1.0);
        }
        return Transform.scale(scale: value, child: child);
      },
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: LinearGradient(
              colors: [
                Colors.black.withAlpha((0.75 * 255).round()),
                Colors.black.withAlpha((0.35 * 255).round()),
              ],
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
            ),
            image: DecorationImage(
              image: NetworkImage(recipe.imageUrl),
              fit: BoxFit.cover,
              colorFilter: ColorFilter.mode(
                Colors.black.withAlpha((0.25 * 255).round()),
                BlendMode.srcOver,
              ),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Align(
                  alignment: Alignment.topRight,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha((0.85 * 255).round()),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.star, size: 14, color: turmericColor),
                        const SizedBox(width: 4),
                        Text(
                          recipe.rating.toStringAsFixed(1),
                          style: blackTextStyle.copyWith(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      recipe.region,
                      style: whiteTextStyle.copyWith(fontSize: 13),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      recipe.name,
                      style: whiteTextStyle.copyWith(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _HeroBadge(
                          icon: Icons.schedule,
                          label: '${recipe.cookTime} mnt',
                        ),
                        const SizedBox(width: 12),
                        _HeroBadge(
                          icon: Icons.restaurant,
                          label: '${recipe.servings} org',
                        ),
                        const SizedBox(width: 12),
                        _HeroBadge(
                          icon: Icons.local_fire_department,
                          label: recipe.isSpicy ? 'Pedas' : 'Ringan',
                          iconColor: recipe.isSpicy ? chiliRed : Colors.white,
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? iconColor;

  const _HeroBadge({
    required this.icon,
    required this.label,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha((0.15 * 255).round()),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: iconColor ?? Colors.white, size: 14),
          const SizedBox(width: 6),
          Text(
            label,
            style: whiteTextStyle.copyWith(fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _FilterChips extends StatelessWidget {
  final List<_CategoryFilter> filters;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const _FilterChips({
    required this.filters,
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemBuilder: (context, index) {
          final selected = index == selectedIndex;
          return ChoiceChip(
            label: Text(filters[index].label),
            selected: selected,
            onSelected: (_) => onSelected(index),
            selectedColor: chiliRed,
            labelStyle: TextStyle(
              color: selected ? whiteColor : greyColor,
              fontWeight: FontWeight.w600,
            ),
            backgroundColor: whiteColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(
                color: selected
                    ? chiliRed
                    : greyColor.withAlpha((0.35 * 255).round()),
              ),
            ),
          );
        },
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemCount: filters.length,
      ),
    );
  }
}

class _AdvancedFilterPanel extends StatelessWidget {
  final Set<RecipeDifficulty> selectedDifficulties;
  final ValueChanged<RecipeDifficulty> onDifficultyToggle;
  final List<String> availableRegions;
  final String selectedRegion;
  final ValueChanged<String> onRegionSelected;
  final List<String> popularIngredients;
  final Set<String> selectedIngredients;
  final ValueChanged<String> onIngredientToggle;
  final bool spicyOnly;
  final ValueChanged<bool> onSpicyChanged;
  final int cookTimeLimit;
  final int cookTimeCeiling;
  final ValueChanged<int> onCookTimeChanged;
  final int calorieLimit;
  final int calorieCeiling;
  final ValueChanged<int> onCalorieChanged;
  final bool filtersActive;
  final VoidCallback onReset;
  final VoidCallback onToggleVisibility;

  const _AdvancedFilterPanel({
    required this.selectedDifficulties,
    required this.onDifficultyToggle,
    required this.availableRegions,
    required this.selectedRegion,
    required this.onRegionSelected,
    required this.popularIngredients,
    required this.selectedIngredients,
    required this.onIngredientToggle,
    required this.spicyOnly,
    required this.onSpicyChanged,
    required this.cookTimeLimit,
    required this.cookTimeCeiling,
    required this.onCookTimeChanged,
    required this.calorieLimit,
    required this.calorieCeiling,
    required this.onCalorieChanged,
    required this.filtersActive,
    required this.onReset,
    required this.onToggleVisibility,
  });

  @override
  Widget build(BuildContext context) {
    final cookMax = cookTimeCeiling > 0 ? cookTimeCeiling : 120;
    final caloriesMax = calorieCeiling > 0 ? calorieCeiling : 900;
    final cookValue = (cookTimeLimit > 0 ? cookTimeLimit : cookMax).clamp(0, cookMax);
    final calorieValue =
        (calorieLimit > 0 ? calorieLimit : caloriesMax).clamp(0, caloriesMax);
    final cookSliderMin = 10.0;
    final cookSliderMax = math.max(cookSliderMin + 5, cookMax.toDouble());
    final calorieSliderMin = 200.0;
    final calorieSliderMax = math.max(calorieSliderMin + 50, caloriesMax.toDouble());
    final cookLabel = cookValue >= cookMax
        ? 'Semua durasi'
        : '≤ $cookValue menit';
    final calorieLabel = calorieValue >= caloriesMax
        ? 'Semua kalori'
        : '≤ $calorieValue kkal';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: whiteColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha((0.03 * 255).round()),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Filter lanjutan',
                style: blackTextStyle.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              if (filtersActive)
                TextButton.icon(
                  onPressed: onReset,
                  icon: const Icon(Icons.restart_alt, size: 18),
                  label: const Text('Reset'),
                ),
              IconButton(
                onPressed: onToggleVisibility,
                tooltip: 'Sembunyikan filter',
                icon: const Icon(Icons.expand_less),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const _FilterSectionLabel('Tingkat kesulitan'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: RecipeDifficulty.values.map((difficulty) {
              final active = selectedDifficulties.contains(difficulty);
              return FilterChip(
                selected: active,
                label: Text(_difficultyLabel(difficulty)),
                onSelected: (_) => onDifficultyToggle(difficulty),
                selectedColor: chiliRed.withAlpha((0.15 * 255).round()),
                checkmarkColor: chiliRed,
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          const _FilterSectionLabel('Daerah & selera'),
          InputDecorator(
            decoration: InputDecoration(
              filled: true,
              fillColor: creamColor.withAlpha((0.6 * 255).round()),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 4,
              ),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: selectedRegion,
                isExpanded: true,
                onChanged: (value) {
                  if (value != null) onRegionSelected(value);
                },
                items: availableRegions
                    .map(
                      (region) => DropdownMenuItem(
                        value: region,
                        child: Text(region),
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
          SwitchListTile.adaptive(
            value: spicyOnly,
            onChanged: onSpicyChanged,
            contentPadding: EdgeInsets.zero,
            title: Text(
              'Hanya menu pedas',
              style: blackTextStyle.copyWith(fontSize: 13),
            ),
            subtitle: Text(
              'Aktifkan untuk menampilkan kuliner bercita rasa kuat',
              style: greyTextStyle.copyWith(fontSize: 11),
            ),
            activeThumbColor: chiliRed,
            activeTrackColor: chiliRed.withAlpha((0.2 * 255).round()),
          ),
          if (popularIngredients.isNotEmpty) ...[
            const SizedBox(height: 8),
            const _FilterSectionLabel('Bahan favorit'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: popularIngredients.map((ingredient) {
                final selected = selectedIngredients.contains(ingredient);
                return FilterChip(
                  label: Text(ingredient),
                  selected: selected,
                  onSelected: (_) => onIngredientToggle(ingredient),
                  selectedColor: turmericColor.withAlpha((0.15 * 255).round()),
                  checkmarkColor: turmericColor,
                );
              }).toList(),
            ),
          ],
          const SizedBox(height: 16),
          _SliderFilter(
            label: 'Durasi memasak',
            valueLabel: cookLabel,
            min: cookSliderMin,
            max: cookSliderMax,
            value: cookValue.toDouble().clamp(cookSliderMin, cookSliderMax),
            onChanged: (value) => onCookTimeChanged(value.round()),
            icon: Icons.schedule,
          ),
          const SizedBox(height: 12),
          _SliderFilter(
            label: 'Estimasi kalori',
            valueLabel: calorieLabel,
            min: calorieSliderMin,
            max: calorieSliderMax,
            value: calorieValue
                .toDouble()
                .clamp(calorieSliderMin, calorieSliderMax),
            onChanged: (value) => onCalorieChanged(value.round()),
            icon: Icons.local_fire_department,
          ),
        ],
      ),
    );
  }
}

class _CollapsedFilterPanel extends StatelessWidget {
  final bool hasActiveFilters;
  final VoidCallback onExpand;
  final VoidCallback? onReset;

  const _CollapsedFilterPanel({
    required this.hasActiveFilters,
    required this.onExpand,
    this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onExpand,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            color: whiteColor,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha((0.03 * 255).round()),
                blurRadius: 18,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            children: [
              Icon(Icons.tune, color: chiliRed),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Filter lanjutan disembunyikan',
                      style: blackTextStyle.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hasActiveFilters
                          ? 'Beberapa filter aktif saat ini'
                          : 'Tidak ada filter aktif',
                      style: greyTextStyle.copyWith(fontSize: 12),
                    ),
                  ],
                ),
              ),
              if (hasActiveFilters && onReset != null)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: TextButton(
                    onPressed: onReset,
                    child: const Text('Reset'),
                  ),
                ),
              IconButton(
                onPressed: onExpand,
                tooltip: 'Tampilkan filter',
                icon: const Icon(Icons.expand_more),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterSectionLabel extends StatelessWidget {
  final String label;

  const _FilterSectionLabel(this.label);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        label,
        style: regulerTextStyle.copyWith(
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _SliderFilter extends StatelessWidget {
  final String label;
  final String valueLabel;
  final double min;
  final double max;
  final double value;
  final ValueChanged<double> onChanged;
  final IconData icon;

  const _SliderFilter({
    required this.label,
    required this.valueLabel,
    required this.min,
    required this.max,
    required this.value,
    required this.onChanged,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final span = (max - min).abs();
    int? divisions;
    if (span >= 1) {
      divisions = span <= 60 ? span.round() : 40;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: chiliRed),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                style: blackTextStyle.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            Text(
              valueLabel,
              style: greyTextStyle.copyWith(fontSize: 12),
            ),
          ],
        ),
        Slider(
          min: min,
          max: max,
          value: value.clamp(min, max),
          divisions: divisions,
          activeColor: chiliRed,
          label: valueLabel,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

String _difficultyLabel(RecipeDifficulty difficulty) {
  switch (difficulty) {
    case RecipeDifficulty.easy:
      return 'Mudah';
    case RecipeDifficulty.medium:
      return 'Menengah';
    case RecipeDifficulty.hard:
      return 'Tantangan';
  }
}

class _ActiveFilterSummary extends StatelessWidget {
  final List<_ActiveFilterToken> tokens;
  final VoidCallback onClear;

  const _ActiveFilterSummary({
    required this.tokens,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: whiteColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha((0.03 * 255).round()),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Filter aktif',
                style: blackTextStyle.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: onClear,
                child: const Text('Bersihkan semua'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: tokens
                .map(
                  (token) => InputChip(
                    label: Text(token.label),
                    onDeleted: token.onRemove,
                    deleteIcon: const Icon(Icons.close, size: 16),
                    backgroundColor: creamColor,
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _ActiveFilterToken {
  final String label;
  final VoidCallback onRemove;

  const _ActiveFilterToken({
    required this.label,
    required this.onRemove,
  });
}

class _DiscoveryEmptyState extends StatelessWidget {
  final bool hasQuery;
  final bool hasAdvancedFilters;
  final bool hasQuickFilter;
  final String query;
  final VoidCallback? onClearAll;
  final VoidCallback? onClearQuery;
  final VoidCallback? onClearQuickFilter;

  const _DiscoveryEmptyState({
    required this.hasQuery,
    required this.hasAdvancedFilters,
    required this.hasQuickFilter,
    required this.query,
    this.onClearAll,
    this.onClearQuery,
    this.onClearQuickFilter,
  });

  @override
  Widget build(BuildContext context) {
    final title = hasQuery
        ? 'Tidak ada hasil untuk "${query.trim()}"'
        : 'Belum ada resep yang cocok';
    final subtitle = hasAdvancedFilters || hasQuickFilter
        ? 'Longgarkan filter atau ubah kategori untuk menemukan inspirasi baru.'
        : 'Gunakan kata kunci berbeda atau jelajahi kategori lain.';

    final tips = <String>[];
    if (hasAdvancedFilters) {
      tips.add('Naikkan batas durasi/kalori atau hapus filter bahan tertentu.');
    }
    if (hasQuickFilter) {
      tips.add('Kembalikan kategori ke "Semua" untuk melihat seluruh koleksi.');
    }
    if (hasQuery) {
      tips.add('Periksa ejaan atau coba nama bahan, daerah, atau rasa lain.');
    }

    final actions = <Widget>[];
    if (onClearAll != null && (hasAdvancedFilters || hasQuickFilter || hasQuery)) {
      actions.add(
        FilledButton.icon(
          onPressed: onClearAll,
          icon: const Icon(Icons.restart_alt_rounded),
          label: const Text('Bersihkan semua filter'),
        ),
      );
    }
    if (hasQuery && onClearQuery != null) {
      actions.add(
        OutlinedButton.icon(
          onPressed: onClearQuery,
          icon: const Icon(Icons.backspace_rounded),
          label: const Text('Kosongkan pencarian'),
        ),
      );
    }
    if (hasQuickFilter && onClearQuickFilter != null) {
      actions.add(
        OutlinedButton.icon(
          onPressed: onClearQuickFilter,
          icon: const Icon(Icons.layers_clear_rounded),
          label: const Text('Kategori "Semua"'),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: whiteColor,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha((0.04 * 255).round()),
              blurRadius: 28,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: creamColor,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.search_off_rounded, color: chiliRed),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: blackTextStyle.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: greyTextStyle.copyWith(fontSize: 13, height: 1.4),
            ),
            if (actions.isNotEmpty) ...[
              const SizedBox(height: 18),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: actions,
              ),
            ],
            if (tips.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text(
                'Tips penyaringan',
                style: blackTextStyle.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              ...tips.map(
                (tip) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.check_circle_outline,
                          size: 16, color: greenColor),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          tip,
                          style: greyTextStyle.copyWith(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InsightRow extends StatelessWidget {
  final int recipeCount;
  final Recipe? fastestRecipe;
  final Recipe? heroRecipe;

  const _InsightRow({
    required this.recipeCount,
    required this.fastestRecipe,
    required this.heroRecipe,
  });

  @override
  Widget build(BuildContext context) {
    final cards = <Widget>[
      _HighlightStat(
        title: 'Koleksi aktif',
        value: '$recipeCount resep',
        icon: Icons.list_alt,
        color: chiliRed,
      ),
      if (fastestRecipe != null)
        _HighlightStat(
          title: 'Paling cepat',
          value: '${fastestRecipe!.cookTime} menit',
          icon: Icons.timelapse,
          color: greenColor,
        ),
      if (heroRecipe != null)
        _HighlightStat(
          title: 'Rating tinggi',
          value: heroRecipe!.name,
          icon: Icons.workspace_premium,
          color: turmericColor,
        ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 640) {
          return Row(
            children: [
              for (var i = 0; i < cards.length; i++)
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: i == cards.length - 1 ? 0 : 12),
                    child: cards[i],
                  ),
                ),
            ],
          );
        }

        return SizedBox(
          height: 150,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.zero,
            itemBuilder: (context, index) => SizedBox(
              width: 190,
              child: cards[index],
            ),
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemCount: cards.length,
          ),
        );
      },
    );
  }
}

class _HighlightStat extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _HighlightStat({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 180,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: whiteColor,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha((0.04 * 255).round()),
            blurRadius: 20,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 10),
          Text(
            title,
            style: greyTextStyle.copyWith(fontSize: 12),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: blackTextStyle.copyWith(fontSize: 14),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final double horizontalPadding;
  final String title;
  final String subtitle;
  final Widget trailing;

  const _SectionHeader({
    required this.horizontalPadding,
    required this.title,
    required this.subtitle,
    required this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        horizontalPadding,
        24,
        horizontalPadding,
        12,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: regulerTextStyle.copyWith(fontSize: 18),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: greyTextStyle.copyWith(fontSize: 13),
                ),
              ],
            ),
          ),
          trailing,
        ],
      ),
    );
  }
}

class _MiniRecipeCard extends StatelessWidget {
  final Recipe recipe;
  final VoidCallback onTap;

  const _MiniRecipeCard({
    required this.recipe,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 230,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          color: whiteColor,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha((0.05 * 255).round()),
              blurRadius: 20,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(22),
              ),
              child: RecipeImage(
                imageUrl: recipe.imageUrl,
                width: 90,
                height: double.infinity,
                placeholder: Container(color: creamColor),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      recipe.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: blackTextStyle.copyWith(fontSize: 14),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(Icons.schedule, size: 12, color: chiliRed),
                        const SizedBox(width: 4),
                        Text(
                          '${recipe.cookTime} mnt',
                          style: greyTextStyle.copyWith(fontSize: 11),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      recipe.region,
                      style: greyTextStyle.copyWith(fontSize: 11),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DessertChip extends StatelessWidget {
  final Recipe recipe;
  final VoidCallback onTap;

  const _DessertChip({
    required this.recipe,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 150,
      margin: const EdgeInsets.only(right: 12),
      child: Material(
        color: whiteColor,
        borderRadius: BorderRadius.circular(18),
        elevation: 0,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: RecipeImage(
                      imageUrl: recipe.imageUrl,
                      width: double.infinity,
                      placeholder: Container(color: creamColor),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  recipe.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: blackTextStyle.copyWith(fontSize: 13),
                ),
                const SizedBox(height: 2),
                Text(
                  recipe.region,
                  style: greyTextStyle.copyWith(fontSize: 11),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SortMenu extends StatelessWidget {
  final String sortBy;
  final ValueChanged<String> onChanged;

  const _SortMenu({
    required this.sortBy,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      onSelected: onChanged,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      icon: Icon(Icons.sort, color: chiliRed, size: 22),
      itemBuilder: (context) => [
        _buildItem('rating', 'Rating tertinggi', Icons.star),
        _buildItem('name', 'Nama A-Z', Icons.sort_by_alpha),
        _buildItem('cookTime', 'Tercepat', Icons.schedule),
      ],
    );
  }

  PopupMenuEntry<String> _buildItem(String value, String label, IconData icon) {
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 16, color: sortBy == value ? chiliRed : greyColor),
          const SizedBox(width: 8),
          Text(label),
        ],
      ),
    );
  }
}

class _CategoryFilter {
  final String label;
  final bool Function(Recipe recipe) matcher;

  const _CategoryFilter(this.label, this.matcher);
}
