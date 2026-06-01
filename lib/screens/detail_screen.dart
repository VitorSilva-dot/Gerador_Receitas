import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';
import 'package:provider/provider.dart';
import '../models/meal.dart';
import '../providers/auth_provider.dart';
import '../providers/favorites_provider.dart';
import '../providers/ratings_provider.dart';
import '../providers/recipe_provider.dart';
import '../providers/wishlist_provider.dart';

class DetailScreen extends StatefulWidget {
  final String mealId;
  final String mealName;

  const DetailScreen({super.key, required this.mealId, required this.mealName});

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  Meal? _meal;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    try {
      final provider = context.read<RecipeProvider>();
      final meal = await provider.getMealDetail(widget.mealId);
      if (mounted) {
        setState(() {
          _meal = meal;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Não foi possível carregar a receita.';
          _loading = false;
        });
      }
    }
  }

  MealSummary get _summary =>
      MealSummary(id: _meal!.id, name: _meal!.name, thumbnail: _meal!.thumbnail);

  Future<void> _toggleFavorite() async {
    final auth = context.read<AuthProvider>();
    if (!auth.isAuthenticated) return;
    final fav = context.read<FavoritesProvider>();
    await fav.toggleFavorite(auth.userId!, _summary);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(fav.isFavorite(_meal!.id)
          ? 'Adicionado aos favoritos!'
          : 'Removido dos favoritos'),
      duration: const Duration(seconds: 2),
      behavior: SnackBarBehavior.floating,
    ));
  }

  Future<void> _toggleWishlist() async {
    final auth = context.read<AuthProvider>();
    if (!auth.isAuthenticated) return;
    final wl = context.read<WishlistProvider>();
    await wl.toggle(auth.userId!, _summary);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(wl.isInWishlist(_meal!.id)
          ? 'Adicionado às próximas receitas!'
          : 'Removido das próximas receitas'),
      duration: const Duration(seconds: 2),
      behavior: SnackBarBehavior.floating,
    ));
  }

  Future<void> _openRatingDialog() async {
    final auth = context.read<AuthProvider>();
    if (!auth.isAuthenticated) return;

    final ratingsProvider = context.read<RatingsProvider>();
    final current = ratingsProvider.ratingFor(_meal!.id);

    await showDialog<void>(
      context: context,
      builder: (ctx) => _RatingDialog(
        mealName: _meal!.name,
        initialRating: current ?? 0,
        onSave: (rating, comment) async {
          await ratingsProvider.saveRating(
            auth.userId!, _summary, rating, comment);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('Avaliação salva!'),
              duration: Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
            ));
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: _loading
          ? _buildLoading(theme)
          : _error != null
              ? _buildError(theme)
              : _buildContent(theme, _meal!),
    );
  }

  Widget _buildLoading(ThemeData theme) {
    return CustomScrollView(
      slivers: [
        SliverAppBar(
          expandedHeight: 280,
          pinned: true,
          flexibleSpace: FlexibleSpaceBar(
            background: Shimmer.fromColors(
              baseColor: Colors.grey.shade300,
              highlightColor: Colors.grey.shade100,
              child: Container(color: Colors.white),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.all(24),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              _shimmerBox(height: 28, width: 200),
              const SizedBox(height: 12),
              _shimmerBox(height: 16),
              const SizedBox(height: 8),
              _shimmerBox(height: 16),
              const SizedBox(height: 8),
              _shimmerBox(height: 16, width: 140),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _shimmerBox({double height = 16, double? width}) {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade300,
      highlightColor: Colors.grey.shade100,
      child: Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }

  Widget _buildError(ThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline_rounded, size: 64, color: theme.colorScheme.error),
            const SizedBox(height: 16),
            Text(_error!, textAlign: TextAlign.center, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () {
                setState(() {
                  _loading = true;
                  _error = null;
                });
                _loadDetail();
              },
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(ThemeData theme, Meal meal) {
    return CustomScrollView(
      slivers: [
        _buildSliverAppBar(theme, meal),
        SliverPadding(
          padding: const EdgeInsets.all(20),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              _buildInfoRow(theme, meal),
              if (meal.tags.isNotEmpty) ...[
                const SizedBox(height: 12),
                _buildTags(theme, meal),
              ],
              const SizedBox(height: 24),
              _buildSectionTitle(theme, Icons.shopping_basket_rounded, 'Ingredientes'),
              const SizedBox(height: 12),
              _buildIngredientsList(theme, meal),
              const SizedBox(height: 28),
              _buildSectionTitle(theme, Icons.format_list_numbered_rounded, 'Modo de preparo'),
              const SizedBox(height: 12),
              _buildSteps(theme, meal),
              const SizedBox(height: 32),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _buildSliverAppBar(ThemeData theme, Meal meal) {
    return SliverAppBar(
      expandedHeight: 300,
      pinned: true,
      stretch: true,
      backgroundColor: theme.colorScheme.surface,
      actions: [
        // Avaliação
        Consumer<RatingsProvider>(
          builder: (context, ratings, _) {
            final rated = ratings.hasRated(meal.id);
            final stars = ratings.ratingFor(meal.id) ?? 0;
            return IconButton(
              tooltip: rated ? 'Editar avaliação ($stars★)' : 'Avaliar receita',
              icon: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (child, anim) =>
                    ScaleTransition(scale: anim, child: child),
                child: Icon(
                  rated ? Icons.star_rounded : Icons.star_border_rounded,
                  key: ValueKey(rated),
                  color: Colors.amber,
                  shadows: const [Shadow(blurRadius: 4, color: Colors.black38)],
                ),
              ),
              onPressed: _openRatingDialog,
            );
          },
        ),
        // Próximas receitas
        Consumer<WishlistProvider>(
          builder: (context, wl, _) {
            final inWl = wl.isInWishlist(meal.id);
            return IconButton(
              tooltip: inWl ? 'Remover das próximas' : 'Fazer depois',
              icon: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (child, anim) =>
                    ScaleTransition(scale: anim, child: child),
                child: Icon(
                  inWl ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                  key: ValueKey(inWl),
                  color: inWl ? const Color(0xFF00A290) : Colors.white,
                  shadows: const [Shadow(blurRadius: 4, color: Colors.black38)],
                ),
              ),
              onPressed: _toggleWishlist,
            );
          },
        ),
        // Favorito
        Consumer<FavoritesProvider>(
          builder: (context, fav, _) {
            final isFav = fav.isFavorite(meal.id);
            return IconButton(
              tooltip: isFav ? 'Remover dos favoritos' : 'Salvar nos favoritos',
              icon: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (child, anim) =>
                    ScaleTransition(scale: anim, child: child),
                child: Icon(
                  isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  key: ValueKey(isFav),
                  color: isFav ? Colors.red : Colors.white,
                  shadows: const [Shadow(blurRadius: 4, color: Colors.black38)],
                ),
              ),
              onPressed: _toggleFavorite,
            );
          },
        ),
        const SizedBox(width: 4),
      ],
      flexibleSpace: FlexibleSpaceBar(
        title: Text(
          meal.name,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            shadows: [Shadow(blurRadius: 6, color: Colors.black54)],
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        background: Hero(
          tag: 'meal-${meal.id}',
          child: Stack(
            fit: StackFit.expand,
            children: [
              CachedNetworkImage(
                imageUrl: meal.thumbnail,
                fit: BoxFit.cover,
                placeholder: (context, url) =>
                    Container(color: theme.colorScheme.surfaceContainerHighest),
                errorWidget: (context, url, err) => Container(
                  color: theme.colorScheme.surfaceContainerHighest,
                  child: Icon(Icons.restaurant_menu, size: 64, color: theme.colorScheme.outline),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.black.withValues(alpha: 0.6)],
                    stops: const [0.5, 1.0],
                  ),
                ),
              ),
            ],
          ),
        ),
        stretchModes: const [StretchMode.zoomBackground],
      ),
    );
  }

  Widget _buildInfoRow(ThemeData theme, Meal meal) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (meal.category.isNotEmpty)
          _infoChip(theme, Icons.category_rounded, meal.category),
        if (meal.area.isNotEmpty)
          _infoChip(theme, Icons.flag_rounded, meal.area),
        _infoChip(theme, Icons.timer_outlined, '~${meal.estimatedMinutes} min'),
      ],
    );
  }

  Widget _infoChip(ThemeData theme, IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: theme.colorScheme.primary),
          const SizedBox(width: 4),
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTags(ThemeData theme, Meal meal) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: meal.tags
          .map((t) => Chip(
                label: Text(t, style: theme.textTheme.labelSmall),
                backgroundColor: theme.colorScheme.secondaryContainer,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                padding: const EdgeInsets.symmetric(horizontal: 4),
              ))
          .toList(),
    );
  }

  Widget _buildSectionTitle(ThemeData theme, IconData icon, String title) {
    return Row(
      children: [
        Icon(icon, color: theme.colorScheme.primary, size: 22),
        const SizedBox(width: 8),
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
      ],
    );
  }

  Widget _buildIngredientsList(ThemeData theme, Meal meal) {
    return Column(
      children: meal.ingredients.asMap().entries.map((entry) {
        final isEven = entry.key % 2 == 0;
        final ing = entry.value;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: isEven
                ? theme.colorScheme.surfaceContainerLowest
                : theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  ing.name,
                  style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              Text(
                ing.measure,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSteps(ThemeData theme, Meal meal) {
    final steps = meal.instructionSteps;
    return Column(
      children: steps.asMap().entries.map((entry) {
        final stepNum = entry.key + 1;
        final text = entry.value;
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    '$stepNum',
                    style: TextStyle(
                      color: theme.colorScheme.onPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    text,
                    style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

// ── Rating Dialog ────────────────────────────────────────────────────────────

class _RatingDialog extends StatefulWidget {
  final String mealName;
  final int initialRating;
  final Future<void> Function(int rating, String? comment) onSave;

  const _RatingDialog({
    required this.mealName,
    required this.initialRating,
    required this.onSave,
  });

  @override
  State<_RatingDialog> createState() => _RatingDialogState();
}

class _RatingDialogState extends State<_RatingDialog> {
  late int _selectedRating;
  final _commentController = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _selectedRating = widget.initialRating;
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_selectedRating == 0) return;
    setState(() => _saving = true);
    await widget.onSave(
      _selectedRating,
      _commentController.text.trim().isEmpty
          ? null
          : _commentController.text.trim(),
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(
        'Avaliar receita',
        style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.mealName,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 20),
            Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) {
                  final star = i + 1;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedRating = star),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 150),
                        child: Icon(
                          star <= _selectedRating
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          key: ValueKey('$star-${star <= _selectedRating}'),
                          color: Colors.amber,
                          size: 40,
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: 6),
            Center(
              child: Text(
                _selectedRating == 0
                    ? 'Toque nas estrelas para avaliar'
                    : _labels[_selectedRating - 1],
                style: theme.textTheme.bodySmall?.copyWith(
                  color: _selectedRating == 0
                      ? theme.colorScheme.outline
                      : Colors.amber.shade700,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _commentController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Deixe um comentário (opcional)...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: theme.colorScheme.surfaceContainerHighest,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: (_saving || _selectedRating == 0) ? null : _save,
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF00A290),
          ),
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                )
              : const Text('Salvar'),
        ),
      ],
    );
  }

  static const _labels = [
    'Péssima',
    'Ruim',
    'Regular',
    'Boa',
    'Excelente!',
  ];
}
