import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/recipe_provider.dart';
import '../services/meal_service.dart';
import '../widgets/meal_card.dart';
import 'detail_screen.dart';

class ResultsScreen extends StatelessWidget {
  const ResultsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RecipeProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        title: const Text('Receitas encontradas'),
        centerTitle: false,
        backgroundColor: theme.colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: _buildMatchBanner(context, provider, theme),
        ),
      ),
      body: _buildBody(context, provider, theme),
    );
  }

  Widget _buildMatchBanner(BuildContext context, RecipeProvider provider, ThemeData theme) {
    if (provider.state != SearchState.success) return const SizedBox.shrink();

    final isAll = provider.matchType == MatchType.all;
    final color = isAll ? theme.colorScheme.primaryContainer : theme.colorScheme.secondaryContainer;
    final textColor = isAll ? theme.colorScheme.onPrimaryContainer : theme.colorScheme.onSecondaryContainer;
    final icon = isAll ? Icons.check_circle_rounded : Icons.info_rounded;
    final message = isAll
        ? '${provider.results.length} receitas com todos os seus ingredientes'
        : '${provider.results.length} receitas com pelo menos um ingrediente';

    return Container(
      width: double.infinity,
      color: color,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Icon(icon, color: textColor, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: textColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context, RecipeProvider provider, ThemeData theme) {
    if (provider.state == SearchState.loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.state == SearchState.error) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.wifi_off_rounded, size: 64, color: theme.colorScheme.outline),
              const SizedBox(height: 16),
              Text(
                provider.errorMessage,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: () => provider.searchRecipes(),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Tentar novamente'),
              ),
            ],
          ),
        ),
      );
    }

    if (provider.results.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.no_food_rounded, size: 64, color: theme.colorScheme.outline),
              const SizedBox(height: 16),
              Text(
                'Nenhuma receita encontrada',
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                'Tente outros ingredientes ou remova alguns para ampliar a busca.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),
              OutlinedButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back_rounded),
                label: const Text('Voltar e editar'),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: GridView.builder(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.78,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemCount: provider.results.length,
        itemBuilder: (context, index) {
          final meal = provider.results[index];
          return MealCard(
            meal: meal,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => DetailScreen(mealId: meal.id, mealName: meal.name)),
            ),
          );
        },
      ),
    );
  }
}
