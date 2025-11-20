import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:resep_indonesia/models/recipe.dart';
import 'package:resep_indonesia/services/favorites_service.dart';
import 'package:resep_indonesia/theme.dart';
import 'package:resep_indonesia/widgets/recipe_image.dart';

class DetailPage extends StatefulWidget {
  final Recipe recipe;

  const DetailPage({super.key, required this.recipe});

  @override
  State<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<DetailPage> {
  late final ScrollController _scrollController;
  double _titleOpacity = 0;
  bool _isFavorite = false;
  bool _favoriteLoaded = false;

  String get _recipeKey => widget.recipe.key ?? widget.recipe.name;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController()..addListener(_handleScroll);
    _loadFavorite();
  }

  @override
  void dispose() {
    _scrollController.removeListener(_handleScroll);
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadFavorite() async {
    final isFav = await FavoritesService.isFavorite(_recipeKey);
    if (!mounted) return;
    setState(() {
      _isFavorite = isFav;
      _favoriteLoaded = true;
    });
  }

  void _handleScroll() {
    final nextOpacity = ((_scrollController.offset - 140) / 90)
        .clamp(0.0, 1.0);
    if (nextOpacity != _titleOpacity) {
      setState(() => _titleOpacity = nextOpacity);
    }
  }

  Future<void> _toggleFavorite() async {
    if (!_favoriteLoaded) return;
    final next = !_isFavorite;
    setState(() => _isFavorite = next);
    await FavoritesService.setFavorite(_recipeKey, next);
    _showSnackBar(
      next ? 'Ditambahkan ke favorit.' : 'Dihapus dari favorit.',
    );
  }

  void _copyShareText() {
    final recipe = widget.recipe;
    final text =
        'Coba masak ${recipe.name} asal ${recipe.region}! Butuh ${recipe.cookTime} menit untuk ${recipe.servings} porsi.';
    Clipboard.setData(ClipboardData(text: text));
    _showSnackBar('Teks resep siap dibagikan.');
  }

  void _showQuickGuide() {
    final steps = widget.recipe.steps;
    final completedSteps = <int>{};
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return DraggableScrollableSheet(
              initialChildSize: 0.5,
              minChildSize: 0.4,
              maxChildSize: 0.85,
              builder: (context, scroll) {
                final progress = steps.isEmpty
                    ? 0.0
                    : completedSteps.length / steps.length;
                final nextIndex = completedSteps.length < steps.length
                    ? completedSteps.length
                    : steps.length - 1;

                return Container(
                  decoration: BoxDecoration(
                    color: whiteColor,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(32),
                    ),
                  ),
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 50,
                        height: 4,
                        decoration: BoxDecoration(
                          color: greyColor.withAlpha(120),
                          borderRadius: BorderRadius.circular(100),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Panduan Masak Sistematis',
                        style: blackTextStyle.copyWith(fontSize: 18),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${completedSteps.length}/${steps.length} langkah selesai',
                        style: greyTextStyle.copyWith(fontSize: 13),
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 6,
                          color: chiliRed,
                          backgroundColor: creamColor,
                        ),
                      ),
                      if (steps.isNotEmpty && completedSteps.length < steps.length)
                        Padding(
                          padding: const EdgeInsets.only(top: 12, bottom: 4),
                          child: Text(
                            'Langkah berikutnya:',
                            style: regulerTextStyle.copyWith(fontSize: 13),
                          ),
                        ),
                      if (steps.isNotEmpty && completedSteps.length < steps.length)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: creamColor,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            steps[nextIndex],
                            style: regulerTextStyle.copyWith(
                              fontSize: 14,
                              height: 1.4,
                            ),
                          ),
                        ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: ListView.separated(
                          controller: scroll,
                          itemBuilder: (context, index) {
                            final isDone = completedSteps.contains(index);
                            return CheckboxListTile(
                              value: isDone,
                              onChanged: (value) {
                                setSheetState(() {
                                  if (value ?? false) {
                                    completedSteps.add(index);
                                  } else {
                                    completedSteps.remove(index);
                                  }
                                });
                              },
                              controlAffinity: ListTileControlAffinity.leading,
                              secondary: CircleAvatar(
                                backgroundColor:
                                    isDone ? chiliRed : creamColor,
                                child: Text(
                                  '${index + 1}',
                                  style: isDone
                                      ? whiteTextStyle
                                      : blackTextStyle,
                                ),
                              ),
                              title: Text(
                                steps[index],
                                style: regulerTextStyle.copyWith(
                                  height: 1.4,
                                  decoration: isDone
                                      ? TextDecoration.lineThrough
                                      : TextDecoration.none,
                                ),
                              ),
                            );
                          },
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemCount: steps.length,
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: blackColor,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final recipe = widget.recipe;
    return Scaffold(
      backgroundColor: creamColor,
      body: SafeArea(
        top: false,
        child: CustomScrollView(
          controller: _scrollController,
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverAppBar(
              pinned: true,
              expandedHeight: 360,
              backgroundColor: creamColor,
              automaticallyImplyLeading: false,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded),
                onPressed: () => Navigator.of(context).pop(),
              ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.share_rounded),
                  onPressed: _copyShareText,
                ),
                const SizedBox(width: 8),
              ],
              title: Opacity(
                opacity: _titleOpacity,
                child: Text(
                  recipe.name,
                  style: blackTextStyle.copyWith(fontSize: 16),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              flexibleSpace: FlexibleSpaceBar(
                background: _HeroHeader(
                  recipe: recipe,
                  isFavorite: _isFavorite,
                  onFavoriteTap: _toggleFavorite,
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(edge, 24, edge, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Heading(recipe: recipe),
                    const SizedBox(height: 24),
                    _StatCards(recipe: recipe),
                    const SizedBox(height: 24),
                    _SectionTitle(
                      title: 'Catatan Rasa',
                      subtitle: 'Kenali cita rasa dan tekstur sebelum memasak',
                    ),
                    const SizedBox(height: 12),
                    _FlavorNote(text: recipe.description),
                    const SizedBox(height: 24),
                    _SectionTitle(
                      title: 'Bahan Utama',
                      subtitle: 'Pastikan semua bahan segar siap di meja',
                    ),
                    const SizedBox(height: 12),
                    _IngredientList(ingredients: recipe.ingredients),
                    const SizedBox(height: 24),
                    _SectionTitle(
                      title: 'Langkah Memasak',
                      subtitle: 'Ikuti alur memasak yang mudah diikuti',
                    ),
                    const SizedBox(height: 12),
                    _StepTimeline(steps: recipe.steps),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(edge, 0, edge, 16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: whiteColor,
              borderRadius: BorderRadius.circular(30),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(25),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Row(
              children: [
                InkWell(
                  onTap: _toggleFavorite,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeInOut,
                    height: 52,
                    width: 52,
                    decoration: BoxDecoration(
                      color: _isFavorite ? chiliRed : creamColor,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _isFavorite
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: _isFavorite ? whiteColor : chiliRed,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _showQuickGuide,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: chiliRed,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    child: Text(
                      'Mulai Masak',
                      style: whiteTextStyle.copyWith(fontSize: 16),
                    ),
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

class _HeroHeader extends StatelessWidget {
  final Recipe recipe;
  final bool isFavorite;
  final VoidCallback onFavoriteTap;

  const _HeroHeader({
    required this.recipe,
    required this.isFavorite,
    required this.onFavoriteTap,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Hero(
          tag: 'recipe-${recipe.key}',
          child: RecipeImage(
            imageUrl: recipe.imageUrl,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            placeholder: Container(
              color: Colors.grey.shade200,
              child: const Center(
                child: Icon(Icons.restaurant, size: 40),
              ),
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withAlpha(40),
                Colors.black.withAlpha(180),
              ],
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(edge, 80, edge, 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(60),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.location_on, color: whiteColor, size: 16),
                    const SizedBox(width: 6),
                    Text(
                      recipe.region,
                      style: whiteTextStyle.copyWith(fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Text(
                recipe.name,
                style: whiteTextStyle.copyWith(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.star_rounded, color: turmericColor),
                  const SizedBox(width: 6),
                  Text(
                    recipe.rating.toStringAsFixed(1),
                    style: whiteTextStyle.copyWith(fontSize: 16),
                  ),
                  const SizedBox(width: 16),
                  Icon(Icons.schedule, color: whiteColor),
                  const SizedBox(width: 6),
                  Text(
                    '${recipe.cookTime} menit',
                    style: whiteTextStyle.copyWith(fontSize: 16),
                  ),
                ],
              ),
            ],
          ),
        ),
        Positioned(
          top: MediaQuery.of(context).padding.top + 16,
          right: edge,
          child: InkWell(
            onTap: onFavoriteTap,
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.black.withAlpha(120),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isFavorite ? Icons.favorite : Icons.favorite_border,
                color: whiteColor,
              ),
            ),
          ),
        ),
      ],
    );
  }

}

class _Heading extends StatelessWidget {
  final Recipe recipe;

  const _Heading({required this.recipe});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          recipe.name,
          style: blackTextStyle.copyWith(fontSize: 24),
        ),
        const SizedBox(height: 8),
        Text(
          'Asal ${recipe.region} • ${recipe.servings} porsi',
          style: greyTextStyle.copyWith(fontSize: 14),
        ),
      ],
    );
  }
}

class _StatCards extends StatelessWidget {
  final Recipe recipe;

  const _StatCards({required this.recipe});

  @override
  Widget build(BuildContext context) {
    final cards = [
      _StatItem(
        icon: Icons.local_fire_department,
        label: recipe.isSpicy ? 'Pedas' : 'Tidak Pedas',
        value: recipe.isSpicy ? 'Level Rawit' : 'Kalem',
        color: recipe.isSpicy ? chiliRed : greenColor,
      ),
      _StatItem(
        icon: Icons.schedule,
        label: 'Durasi',
        value: '${recipe.cookTime} menit',
        color: turmericColor,
      ),
      _StatItem(
        icon: Icons.room_service,
        label: 'Porsi',
        value: '${recipe.servings} orang',
        color: greenColor,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 600;
        return Wrap(
          spacing: 16,
          runSpacing: 16,
          alignment: WrapAlignment.spaceBetween,
          children: cards
              .map(
                (card) => SizedBox(
                  width: isWide
                      ? (constraints.maxWidth - 32) / 3
                      : (constraints.maxWidth - 16) / 2,
                  child: card,
                ),
              )
              .toList(),
        );
      },
    );
  }
}

class _StatItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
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
            color: Colors.black.withAlpha(8),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withAlpha(40),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: greyTextStyle.copyWith(fontSize: 12)),
                const SizedBox(height: 4),
                Text(value, style: blackTextStyle.copyWith(fontSize: 15)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SectionTitle({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: blackTextStyle.copyWith(fontSize: 18),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: greyTextStyle.copyWith(fontSize: 13),
        ),
      ],
    );
  }
}

class _FlavorNote extends StatelessWidget {
  final String text;

  const _FlavorNote({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: whiteColor,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Text(
        text,
        style: regulerTextStyle.copyWith(height: 1.5),
      ),
    );
  }
}

class _IngredientList extends StatelessWidget {
  final List<String> ingredients;

  const _IngredientList({required this.ingredients});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: whiteColor,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          for (final ingredient in ingredients)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    margin: const EdgeInsets.only(top: 8),
                    decoration: BoxDecoration(
                      color: chiliRed,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      ingredient,
                      style: regulerTextStyle.copyWith(height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _StepTimeline extends StatelessWidget {
  final List<String> steps;

  const _StepTimeline({required this.steps});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: List.generate(steps.length, (index) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: chiliRed,
                    child: Text(
                      '${index + 1}',
                      style: whiteTextStyle.copyWith(fontSize: 12),
                    ),
                  ),
                  if (index != steps.length - 1)
                    Container(
                      width: 2,
                      height: 48,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: chiliRed.withAlpha(80),
                    ),
                ],
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Container(
                  margin: const EdgeInsets.only(bottom: 24),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: whiteColor,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: index.isEven
                        ? [
                            BoxShadow(
                              color: Colors.black.withAlpha(8),
                              blurRadius: 20,
                              offset: const Offset(0, 12),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    steps[index],
                    style: regulerTextStyle.copyWith(height: 1.5),
                  ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}
