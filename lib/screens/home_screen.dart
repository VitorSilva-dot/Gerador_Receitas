import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/recipe_provider.dart';
import '../widgets/meal_card.dart';
import 'detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _controller = TextEditingController();

  void _addIngredient(String value) {
    if (value.trim().isEmpty) return;
    final provider = context.read<RecipeProvider>();
    provider.addIngredient(value);
    _controller.clear();
  }

  void _search() {
    final provider = context.read<RecipeProvider>();
    if (provider.ingredients.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Adicione pelo menos um ingrediente!')),
      );
      return;
    }
    provider.searchRecipes();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RecipeProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _buildHeader(theme, provider)),
          if (provider.translatedIngredients.isNotEmpty)
            SliverToBoxAdapter(child: _buildTranslationBanner(theme, provider)),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            sliver: SliverToBoxAdapter(
              child: Text(
                'RECEITAS ENCONTRADAS (${provider.results.length})',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1B4332),
                ),
              ),
            ),
          ),
          _buildResults(theme, provider),
          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }

  Widget _buildHeader(ThemeData theme, RecipeProvider provider) {
    final isLoading = provider.state == SearchState.loading;

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 64, 24, 32),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF00B4DB), // Teal
            Color(0xFF00A290), // Greenish Teal
          ],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.kitchen_rounded, color: Colors.white, size: 48),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'O QUE TEM NA\nGELADEIRA?',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Cozinhe sem desperdício!',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          const Text(
            'SEUS INGREDIENTES 🥬',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            enabled: !isLoading,
            textCapitalization: TextCapitalization.words,
            onSubmitted: _addIngredient,
            decoration: InputDecoration(
              hintText: 'digite: frango, arroz, cebola...',
              hintStyle: const TextStyle(color: Colors.black54),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(20),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              suffixIcon: Padding(
                padding: const EdgeInsets.all(6.0),
                child: FilledButton(
                  onPressed: isLoading ? null : () => _addIngredient(_controller.text),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF00796B), // Dark green button
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text('Adicionar'),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (provider.ingredients.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: provider.ingredients.map((i) {
                return Chip(
                  label: Text(i),
                  onDeleted: () => provider.removeIngredient(i),
                  deleteIcon: const Icon(Icons.close, size: 18),
                );
              }).toList(),
            ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: isLoading ? null : _search,
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFFF8A00), // Laranja
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(56),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28),
              ),
              elevation: 4,
            ),
            child: isLoading
                ? const SizedBox(
                    height: 24,
                    width: 24,
                    child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white),
                  )
                : const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'GERAR RECEITAS',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                        ),
                      ),
                      SizedBox(width: 8),
                      Icon(Icons.restaurant_menu),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildTranslationBanner(ThemeData theme, RecipeProvider provider) {
    final translations = provider.translatedIngredients;
    final parts = translations.map((t) => '"${t.original}" → ${t.english}').join('  •  ');

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFFCC02), width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.translate_rounded, size: 18, color: Color(0xFFF57F17)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Traduzido automaticamente: $parts',
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF5D4037),
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResults(ThemeData theme, RecipeProvider provider) {
    if (provider.state == SearchState.idle) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Center(
            child: Text(
              'Adicione ingredientes e toque em "Gerar Receitas".',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ),
        ),
      );
    }

    if (provider.state == SearchState.error) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            provider.errorMessage,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.red),
          ),
        ),
      );
    }

    if (provider.results.isEmpty && provider.state == SearchState.success) {
      return const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Center(
            child: Text('Nenhuma receita encontrada.'),
          ),
        ),
      );
    }

    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          final meal = provider.results[index];
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: MealCard(
              meal: meal,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => DetailScreen(mealId: meal.id, mealName: meal.name)),
              ),
            ),
          );
        },
        childCount: provider.results.length,
      ),
    );
  }
}
