import 'package:flutter/foundation.dart';
import '../models/meal.dart';
import '../models/rated_meal.dart';
import '../services/database_service.dart';

class RatingsProvider extends ChangeNotifier {
  final _db = DatabaseService();

  final List<RatedMeal> _ratings = [];
  final Map<String, int> _ratingByMealId = {};
  bool _loaded = false;

  List<RatedMeal> get ratings => List.unmodifiable(_ratings);
  bool get isLoaded => _loaded;

  int? ratingFor(String mealId) => _ratingByMealId[mealId];
  bool hasRated(String mealId) => _ratingByMealId.containsKey(mealId);

  Future<void> load(int userId) async {
    final list = await _db.getRatings(userId);
    _ratings
      ..clear()
      ..addAll(list);
    _ratingByMealId
      ..clear()
      ..addAll({for (final r in list) r.mealId: r.rating});
    _loaded = true;
    notifyListeners();
  }

  Future<void> saveRating(
      int userId, MealSummary meal, int rating, String? comment) async {
    await _db.saveRating(userId, meal, rating, comment);

    final existing = _ratings.indexWhere((r) => r.mealId == meal.id);
    final updated = RatedMeal(
      mealId: meal.id,
      mealName: meal.name,
      mealThumbnail: meal.thumbnail,
      rating: rating,
      comment: comment ?? '',
      ratedAt: DateTime.now().toIso8601String(),
    );

    if (existing >= 0) {
      _ratings[existing] = updated;
    } else {
      _ratings.insert(0, updated);
    }
    _ratingByMealId[meal.id] = rating;
    notifyListeners();
  }

  Future<void> removeRating(int userId, String mealId) async {
    await _db.removeRating(userId, mealId);
    _ratings.removeWhere((r) => r.mealId == mealId);
    _ratingByMealId.remove(mealId);
    notifyListeners();
  }

  void clear() {
    _ratings.clear();
    _ratingByMealId.clear();
    _loaded = false;
    notifyListeners();
  }
}
