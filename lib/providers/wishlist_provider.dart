import 'package:flutter/foundation.dart';
import '../models/meal.dart';
import '../services/database_service.dart';

class WishlistProvider extends ChangeNotifier {
  final _db = DatabaseService();

  final List<MealSummary> _wishlist = [];
  final Set<String> _wishlistIds = {};
  bool _loaded = false;

  List<MealSummary> get wishlist => List.unmodifiable(_wishlist);
  bool get isLoaded => _loaded;
  bool isInWishlist(String mealId) => _wishlistIds.contains(mealId);

  Future<void> load(int userId) async {
    final list = await _db.getWishlist(userId);
    _wishlist
      ..clear()
      ..addAll(list);
    _wishlistIds
      ..clear()
      ..addAll(list.map((m) => m.id));
    _loaded = true;
    notifyListeners();
  }

  Future<void> toggle(int userId, MealSummary meal) async {
    if (_wishlistIds.contains(meal.id)) {
      await _db.removeFromWishlist(userId, meal.id);
      _wishlist.removeWhere((m) => m.id == meal.id);
      _wishlistIds.remove(meal.id);
    } else {
      await _db.addToWishlist(userId, meal);
      _wishlist.insert(0, meal);
      _wishlistIds.add(meal.id);
    }
    notifyListeners();
  }

  void clear() {
    _wishlist.clear();
    _wishlistIds.clear();
    _loaded = false;
    notifyListeners();
  }
}
