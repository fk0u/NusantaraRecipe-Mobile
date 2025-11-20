import 'package:flutter/material.dart';
import 'package:resep_indonesia/models/recipe.dart';
import 'package:resep_indonesia/pages/detail_page.dart';
import 'package:resep_indonesia/services/favorites_service.dart';
import 'package:resep_indonesia/theme.dart';
import 'package:resep_indonesia/widgets/recipe_image.dart';

class RecipeGrid extends StatefulWidget {
  final List<Recipe> recipes;
  final bool enableScroll;
  final Widget? emptyState;

  const RecipeGrid({
    super.key,
    required this.recipes,
    this.enableScroll = true,
    this.emptyState,
  });

  @override
  State<RecipeGrid> createState() => _RecipeGridState();
}

class _RecipeGridState extends State<RecipeGrid> {
  Set<String> _favorites = {};

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    final favs = await FavoritesService.getFavorites();
    if (!mounted) return;
    setState(() => _favorites = favs);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.recipes.isEmpty) {
      return widget.emptyState ??
          Center(
            child: Text(
              'Belum ada resep untuk kategori ini.',
              style: greyTextStyle.copyWith(fontSize: 16),
            ),
          );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        int crossAxisCount;
        double childAspectRatio;

        if (constraints.maxWidth > 1200) {
          crossAxisCount = 4;
          childAspectRatio = 0.72;
        } else if (constraints.maxWidth > 860) {
          crossAxisCount = 3;
          childAspectRatio = 0.7;
        } else if (constraints.maxWidth > 600) {
          crossAxisCount = 2;
          childAspectRatio = 0.72;
        } else {
          crossAxisCount = 2;
          childAspectRatio = 0.64;
        }

        return GridView.builder(
          padding: EdgeInsets.symmetric(horizontal: edge, vertical: 8),
          physics: widget.enableScroll
              ? const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                )
              : const NeverScrollableScrollPhysics(),
          shrinkWrap: !widget.enableScroll,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            childAspectRatio: childAspectRatio,
            crossAxisSpacing: 18,
            mainAxisSpacing: 18,
          ),
          itemCount: widget.recipes.length,
          itemBuilder: (context, index) {
            final recipe = widget.recipes[index];
            final isFavorite = recipe.key != null &&
                _favorites.contains(recipe.key!);

            return TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: 1.0),
              duration: Duration(milliseconds: 320 + (index % 4) * 70),
              curve: Curves.easeOutCubic,
              builder: (context, value, child) => Transform.scale(
                scale: value,
                child: Opacity(opacity: value, child: child),
              ),
              child: _RecipeCard(
                recipe: recipe,
                isFavorite: isFavorite,
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => DetailPage(recipe: recipe),
                    ),
                  );
                  _loadFavorites();
                },
              ),
            );
          },
        );
      },
    );
  }
}

class _RecipeCard extends StatelessWidget {
  final Recipe recipe;
  final bool isFavorite;
  final VoidCallback onTap;

  const _RecipeCard({
    required this.recipe,
    required this.isFavorite,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Hero(
                      tag: 'recipe-${recipe.key}',
                      child: RecipeImage(
                        imageUrl: recipe.imageUrl,
                        placeholder: Container(color: creamColor),
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        height: 60,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [
                              Colors.black.withAlpha(130),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (isFavorite)
                      Positioned(
                        top: 10,
                        right: 10,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.white.withAlpha((0.9 * 255).round()),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.favorite, color: chiliRed, size: 16),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          recipe.region,
                          style: greyTextStyle.copyWith(fontSize: 10),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          recipe.name,
                          style: blackTextStyle.copyWith(fontSize: 13),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                    Column(
                      children: [
                        Row(
                          children: [
                            Icon(Icons.schedule, color: chiliRed, size: 12),
                            const SizedBox(width: 4),
                            Text(
                              '${recipe.cookTime}m',
                              style: greyTextStyle.copyWith(fontSize: 10),
                            ),
                            const SizedBox(width: 10),
                            Icon(
                              Icons.local_fire_department,
                              color: recipe.isSpicy ? chiliRed : greyColor,
                              size: 12,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.star_rounded,
                                    color: turmericColor, size: 14),
                                const SizedBox(width: 4),
                                Text(
                                  recipe.rating.toStringAsFixed(1),
                                  style: regulerTextStyle.copyWith(fontSize: 11),
                                ),
                              ],
                            ),
                            Text(
                              '${recipe.servings} porsi',
                              style: greyTextStyle.copyWith(fontSize: 10),
                            ),
                          ],
                        ),
                      ],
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
