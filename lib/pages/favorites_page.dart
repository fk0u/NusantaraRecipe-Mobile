import 'package:flutter/material.dart';
import 'package:resep_indonesia/models/recipe.dart';
import 'package:resep_indonesia/theme.dart';
import 'package:resep_indonesia/services/favorites_service.dart';
import 'package:resep_indonesia/pages/detail_page.dart';
import 'package:resep_indonesia/widgets/recipe_image.dart';

class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key});

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  List<Recipe> _favoriteRecipes = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    if (mounted) {
      setState(() => _loading = true);
    }
    final keys = await FavoritesService.getFavorites();
    final recipes = recipeList.where((r) => keys.contains(r.key)).toList();
    if (!mounted) return;
    setState(() {
      _favoriteRecipes = recipes;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: creamColor,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: edge),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: edge),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Resep Favorit',
                    style: blackTextStyle.copyWith(fontSize: 26),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Kumpulan resep yang sudah kamu simpan.',
                    style: greyTextStyle.copyWith(fontSize: 15),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _favoriteRecipes.isEmpty
                      ? _FavoritesEmptyState(
                          onRefreshRequested: _loadFavorites,
                          onExplore: () => Navigator.of(context).maybePop(),
                        )
                      : _buildFavoritesList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFavoritesList() {
    return RefreshIndicator(
      onRefresh: _loadFavorites,
      child: ListView.builder(
        padding: EdgeInsets.symmetric(horizontal: edge, vertical: 8),
        itemCount: _favoriteRecipes.length,
        itemBuilder: (context, index) {
          final recipe = _favoriteRecipes[index];
          return _FavoriteRecipeCard(
            recipe: recipe,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => DetailPage(recipe: recipe),
                ),
              ).then((_) => _loadFavorites());
            },
          );
        },
      ),
    );
  }
}

// Stateless Widget untuk card recipe favorit
class _FavoriteRecipeCard extends StatelessWidget {
  final Recipe recipe;
  final VoidCallback onTap;

  const _FavoriteRecipeCard({
    required this.recipe,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: whiteColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: blackColor.withAlpha((0.05 * 255).round()),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: RecipeImage(
                    imageUrl: recipe.imageUrl,
                    width: 100,
                    height: 100,
                    placeholder: Container(
                      width: 100,
                      height: 100,
                      color: creamColor,
                      child: Icon(Icons.restaurant, color: chiliRed),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                // Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        recipe.name,
                        style: blackTextStyle.copyWith(fontSize: 16),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      _RecipeInfoRow(
                        icon: Icons.location_on,
                        text: recipe.region,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          _RecipeInfoRow(
                            icon: Icons.access_time,
                            text: '${recipe.cookTime} min',
                          ),
                          const SizedBox(width: 12),
                          _RecipeInfoRow(
                            icon: Icons.star,
                            text: recipe.rating.toString(),
                          ),
                        ],
                      ),
                      if (recipe.isSpicy) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.local_fire_department,
                              size: 14,
                              color: chiliRed,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Pedas',
                              style: regulerTextStyle.copyWith(
                                fontSize: 12,
                                color: chiliRed,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FavoritesEmptyState extends StatelessWidget {
  final Future<void> Function()? onRefreshRequested;
  final VoidCallback? onExplore;

  const _FavoritesEmptyState({
    this.onRefreshRequested,
    this.onExplore,
  });

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefreshRequested ?? () async {},
      displacement: 48,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: edge, vertical: 32),
        children: [
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: whiteColor,
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha((0.04 * 255).round()),
                  blurRadius: 30,
                  offset: const Offset(0, 18),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: creamColor,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.favorite_border, color: chiliRed),
                ),
                const SizedBox(height: 18),
                Text(
                  'Belum ada resep favorit',
                  style: blackTextStyle.copyWith(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Simpan resep kesukaanmu dengan mengetuk ikon hati pada halaman resep.',
                  style: greyTextStyle.copyWith(fontSize: 13, height: 1.5),
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    if (onExplore != null)
                      FilledButton.icon(
                        onPressed: onExplore,
                        icon: const Icon(Icons.explore),
                        label: const Text('Jelajahi resep'),
                      ),
                    OutlinedButton.icon(
                      onPressed: onRefreshRequested == null
                          ? null
                          : () => onRefreshRequested!.call(),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Segarkan daftar'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Stateless Widget untuk info row
class _RecipeInfoRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _RecipeInfoRow({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: greyColor),
        const SizedBox(width: 4),
        Text(
          text,
          style: greyTextStyle.copyWith(fontSize: 12),
        ),
      ],
    );
  }
}
