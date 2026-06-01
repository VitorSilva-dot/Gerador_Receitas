import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/meal.dart';

class MealService {
  static const _baseUrl = 'https://www.themealdb.com/api/json/v1/1';

  Future<List<MealSummary>> searchByIngredient(String ingredient) async {
    final uri = Uri.parse('$_baseUrl/filter.php?i=${Uri.encodeComponent(ingredient)}');
    final response = await http.get(uri);

    if (response.statusCode != 200) return [];

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final meals = data['meals'];
    if (meals == null) return [];

    return (meals as List)
        .map((m) => MealSummary.fromJson(m as Map<String, dynamic>))
        .toList();
  }

  /// Returns meals that match ALL provided ingredients (intersection).
  /// Falls back to meals matching ANY ingredient when no full match exists.
  Future<RecipeSearchResult> findRecipes(List<String> ingredients) async {
    if (ingredients.isEmpty) return RecipeSearchResult(meals: [], matchType: MatchType.none);

    final futures = ingredients.map((i) => searchByIngredient(i));
    final results = await Future.wait(futures);

    // Intersection: meals present in every ingredient result
    final idSets = results.map((list) => list.map((m) => m.id).toSet()).toList();
    final intersection = idSets.reduce((a, b) => a.intersection(b));

    if (intersection.isNotEmpty) {
      final matched = results.first.where((m) => intersection.contains(m.id)).toList();
      return RecipeSearchResult(meals: matched, matchType: MatchType.all);
    }

    // Fallback: union of all, ranked by frequency
    final frequency = <String, int>{};
    final byId = <String, MealSummary>{};
    for (final list in results) {
      for (final m in list) {
        frequency[m.id] = (frequency[m.id] ?? 0) + 1;
        byId[m.id] = m;
      }
    }

    final ranked = byId.values.toList()
      ..sort((a, b) => (frequency[b.id] ?? 0).compareTo(frequency[a.id] ?? 0));

    return RecipeSearchResult(
      meals: ranked.take(20).toList(),
      matchType: MatchType.partial,
    );
  }

  Future<Meal?> getMealDetail(String id) async {
    final uri = Uri.parse('$_baseUrl/lookup.php?i=$id');
    final response = await http.get(uri);

    if (response.statusCode != 200) return null;

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final meals = data['meals'];
    if (meals == null || (meals as List).isEmpty) return null;

    return Meal.fromJson(meals.first as Map<String, dynamic>);
  }

  Future<List<MealSummary>> searchByName(String name) async {
    final uri = Uri.parse('$_baseUrl/search.php?s=${Uri.encodeComponent(name)}');
    final response = await http.get(uri);

    if (response.statusCode != 200) return [];

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final meals = data['meals'];
    if (meals == null) return [];

    return (meals as List)
        .map((m) => MealSummary.fromJson(m as Map<String, dynamic>))
        .toList();
  }
}

enum MatchType { all, partial, none }

class RecipeSearchResult {
  final List<MealSummary> meals;
  final MatchType matchType;

  const RecipeSearchResult({required this.meals, required this.matchType});

  bool get isEmpty => meals.isEmpty;
  bool get isNotEmpty => meals.isNotEmpty;
}
