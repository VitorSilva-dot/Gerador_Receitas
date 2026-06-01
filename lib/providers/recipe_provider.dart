import 'package:flutter/foundation.dart';
import '../models/meal.dart';
import '../services/ingredient_translator.dart';
import '../services/meal_service.dart';

enum SearchState { idle, loading, success, error }

class RecipeProvider extends ChangeNotifier {
  final _service = MealService();

  final List<String> _ingredients = [];
  List<MealSummary> _results = [];
  List<TranslatedIngredient> _lastTranslations = [];
  MatchType _matchType = MatchType.none;
  SearchState _state = SearchState.idle;
  String _errorMessage = '';

  List<String> get ingredients => List.unmodifiable(_ingredients);
  List<MealSummary> get results => _results;
  MatchType get matchType => _matchType;
  SearchState get state => _state;
  String get errorMessage => _errorMessage;

  /// Ingredientes que foram traduzidos na última busca.
  List<TranslatedIngredient> get translatedIngredients =>
      List.unmodifiable(_lastTranslations.where((t) => t.wasTranslated));

  void addIngredient(String ingredient) {
    final trimmed = ingredient.trim();
    if (trimmed.isEmpty) return;
    if (_ingredients.any((i) => i.toLowerCase() == trimmed.toLowerCase())) return;
    _ingredients.add(trimmed);
    notifyListeners();
  }

  void removeIngredient(String ingredient) {
    _ingredients.remove(ingredient);
    notifyListeners();
  }

  void clearIngredients() {
    _ingredients.clear();
    _results = [];
    _lastTranslations = [];
    _state = SearchState.idle;
    notifyListeners();
  }

  Future<void> searchRecipes() async {
    if (_ingredients.isEmpty) return;

    _state = SearchState.loading;
    _errorMessage = '';
    notifyListeners();

    try {
      // Traduz cada ingrediente pt → en antes de enviar à API
      _lastTranslations = IngredientTranslator.translateAll(_ingredients);
      final englishTerms = _lastTranslations.map((t) => t.english).toList();

      final result = await _service.findRecipes(englishTerms);
      _results = result.meals;
      _matchType = result.matchType;
      _state = SearchState.success;
    } catch (e) {
      _errorMessage = 'Não foi possível buscar receitas. Verifique sua conexão.';
      _state = SearchState.error;
    }

    notifyListeners();
  }

  Future<Meal?> getMealDetail(String id) {
    return _service.getMealDetail(id);
  }
}
