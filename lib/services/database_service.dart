import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/meal.dart';
import '../models/rated_meal.dart';
import '../models/user.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  static const _boxUsers = 'users';
  static const _boxFavorites = 'favorites';
  static const _boxMeta = 'metadata';
  static const _boxRatings = 'ratings';
  static const _boxWishlist = 'wishlist';

  Box get _users => Hive.box(_boxUsers);
  Box get _favorites => Hive.box(_boxFavorites);
  Box get _meta => Hive.box(_boxMeta);
  Box get _ratings => Hive.box(_boxRatings);
  Box get _wishlist => Hive.box(_boxWishlist);

  static Future<void> init() async {
    await Hive.initFlutter();
    await Future.wait([
      Hive.openBox(_boxUsers),
      Hive.openBox(_boxFavorites),
      Hive.openBox(_boxMeta),
      Hive.openBox(_boxRatings),
      Hive.openBox(_boxWishlist),
    ]);
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  int _nextUserId() {
    final current = (_meta.get('uid', defaultValue: 0) as num).toInt();
    final next = current + 1;
    _meta.put('uid', next);
    return next;
  }

  String _generateSalt() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    return base64Url.encode(bytes);
  }

  String _hashPassword(String password, String salt) {
    final bytes = utf8.encode(password + salt);
    return sha256.convert(bytes).toString();
  }

  Map<String, dynamic> _toMap(dynamic raw) =>
      Map<String, dynamic>.from(raw as Map);

  List<MapEntry<String, Map<String, dynamic>>> _entriesForUser(
      Box box, int userId) {
    final prefix = '${userId}_';
    return box.keys
        .where((k) => k.toString().startsWith(prefix))
        .map((k) => MapEntry(k.toString(), _toMap(box.get(k))))
        .toList();
  }

  // ── Users ──────────────────────────────────────────────────────────────────

  Future<User?> createUser({
    required String name,
    required String email,
    required String password,
  }) async {
    final key = email.toLowerCase().trim();
    if (_users.containsKey(key)) return null;

    final salt = _generateSalt();
    final hash = _hashPassword(password, salt);
    final id = _nextUserId();
    final now = DateTime.now().toIso8601String();

    await _users.put(key, {
      'id': id,
      'name': name,
      'email': key,
      'password_hash': hash,
      'salt': salt,
      'created_at': now,
    });

    return User(id: id, name: name, email: key, createdAt: now);
  }

  Future<User?> loginUser({
    required String email,
    required String password,
  }) async {
    final key = email.toLowerCase().trim();
    final raw = _users.get(key);
    if (raw == null) return null;

    final data = _toMap(raw);
    final salt = data['salt'] as String;
    final storedHash = data['password_hash'] as String;
    if (_hashPassword(password, salt) != storedHash) return null;

    return User(
      id: (data['id'] as num).toInt(),
      name: data['name'] as String,
      email: data['email'] as String,
      createdAt: data['created_at'] as String,
    );
  }

  // ── Favorites ──────────────────────────────────────────────────────────────

  Future<void> addFavorite(int userId, MealSummary meal) async {
    await _favorites.put('${userId}_${meal.id}', {
      'user_id': userId,
      'meal_id': meal.id,
      'meal_name': meal.name,
      'meal_thumbnail': meal.thumbnail,
      'saved_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> removeFavorite(int userId, String mealId) async {
    await _favorites.delete('${userId}_$mealId');
  }

  Future<List<MealSummary>> getFavorites(int userId) async {
    final entries = _entriesForUser(_favorites, userId)
      ..sort((a, b) => (b.value['saved_at'] as String)
          .compareTo(a.value['saved_at'] as String));
    return entries
        .map((e) => MealSummary(
              id: e.value['meal_id'] as String,
              name: e.value['meal_name'] as String,
              thumbnail: e.value['meal_thumbnail'] as String,
            ))
        .toList();
  }

  Future<bool> isFavorite(int userId, String mealId) async =>
      _favorites.containsKey('${userId}_$mealId');

  // ── Ratings ────────────────────────────────────────────────────────────────

  Future<void> saveRating(
      int userId, MealSummary meal, int rating, String? comment) async {
    await _ratings.put('${userId}_${meal.id}', {
      'user_id': userId,
      'meal_id': meal.id,
      'meal_name': meal.name,
      'meal_thumbnail': meal.thumbnail,
      'rating': rating,
      'comment': comment ?? '',
      'rated_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> removeRating(int userId, String mealId) async =>
      _ratings.delete('${userId}_$mealId');

  Future<List<RatedMeal>> getRatings(int userId) async {
    final entries = _entriesForUser(_ratings, userId)
      ..sort((a, b) => (b.value['rated_at'] as String)
          .compareTo(a.value['rated_at'] as String));
    return entries.map((e) => RatedMeal.fromMap(e.value)).toList();
  }

  Future<RatedMeal?> getMealRating(int userId, String mealId) async {
    final raw = _ratings.get('${userId}_$mealId');
    if (raw == null) return null;
    return RatedMeal.fromMap(_toMap(raw));
  }

  // ── Wishlist (Próximos) ────────────────────────────────────────────────────

  Future<void> addToWishlist(int userId, MealSummary meal) async {
    await _wishlist.put('${userId}_${meal.id}', {
      'user_id': userId,
      'meal_id': meal.id,
      'meal_name': meal.name,
      'meal_thumbnail': meal.thumbnail,
      'added_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> removeFromWishlist(int userId, String mealId) async =>
      _wishlist.delete('${userId}_$mealId');

  Future<List<MealSummary>> getWishlist(int userId) async {
    final entries = _entriesForUser(_wishlist, userId)
      ..sort((a, b) => (b.value['added_at'] as String)
          .compareTo(a.value['added_at'] as String));
    return entries
        .map((e) => MealSummary(
              id: e.value['meal_id'] as String,
              name: e.value['meal_name'] as String,
              thumbnail: e.value['meal_thumbnail'] as String,
            ))
        .toList();
  }

  Future<bool> isInWishlist(int userId, String mealId) async =>
      _wishlist.containsKey('${userId}_$mealId');
}
