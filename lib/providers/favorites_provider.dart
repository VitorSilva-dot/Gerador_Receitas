import 'package:flutter/foundation.dart';
import '../models/meal.dart';
import '../services/database_service.dart';

class FavoritesProvider extends ChangeNotifier {
  final _db = DatabaseService();

  final List<MealSummary> _favorites = [];
  final Set<String> _favoriteIds = {};
  bool _loaded = false;

  List<MealSummary> get favorites => List.unmodifiable(_favorites);
  bool get isLoaded => _loaded;

  bool isFavorite(String mealId) => _favoriteIds.contains(mealId);

  Future<void> loadFavorites(int userId) async {
    final list = await _db.getFavorites(userId);
    _favorites
      ..clear()
      ..addAll(list);
    _favoriteIds
      ..clear()
      ..addAll(list.map((m) => m.id));
    _loaded = true;
    notifyListeners();
  }

  Future<void> toggleFavorite(int userId, MealSummary meal) async {
    if (_favoriteIds.contains(meal.id)) {
      await _db.removeFavorite(userId, meal.id);
      _favorites.removeWhere((m) => m.id == meal.id);
      _favoriteIds.remove(meal.id);
    } else {
      await _db.addFavorite(userId, meal);
      _favorites.insert(0, meal);
      _favoriteIds.add(meal.id);
    }
    notifyListeners();
  }

  void clear() {
    _favorites.clear();
    _favoriteIds.clear();
    _loaded = false;
    notifyListeners();
  }
}
