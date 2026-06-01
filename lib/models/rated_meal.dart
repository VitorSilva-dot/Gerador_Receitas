import 'meal.dart';

class RatedMeal {
  final String mealId;
  final String mealName;
  final String mealThumbnail;
  final int rating; // 1–5
  final String comment;
  final String ratedAt;

  const RatedMeal({
    required this.mealId,
    required this.mealName,
    required this.mealThumbnail,
    required this.rating,
    required this.comment,
    required this.ratedAt,
  });

  factory RatedMeal.fromMap(Map<String, dynamic> map) {
    return RatedMeal(
      mealId: map['meal_id'] as String,
      mealName: map['meal_name'] as String,
      mealThumbnail: map['meal_thumbnail'] as String,
      rating: (map['rating'] as num).toInt(),
      comment: map['comment'] as String? ?? '',
      ratedAt: map['rated_at'] as String,
    );
  }

  MealSummary toSummary() =>
      MealSummary(id: mealId, name: mealName, thumbnail: mealThumbnail);

  String get formattedDate {
    final dt = DateTime.tryParse(ratedAt);
    if (dt == null) return '';
    return '${dt.day.toString().padLeft(2, '0')}/'
        '${dt.month.toString().padLeft(2, '0')}/'
        '${dt.year}';
  }
}
