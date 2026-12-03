class RecipeIngredient {
  final String name;
  final String quantity;

  const RecipeIngredient({required this.name, required this.quantity});

  factory RecipeIngredient.fromJson(Map<String, dynamic> json) =>
      RecipeIngredient(
        name: json['name'] as String? ?? '',
        quantity: json['quantity'] as String? ?? 'As needed',
      );

  Map<String, dynamic> toJson() => {'name': name, 'quantity': quantity};
}

class Recipe {
  final String id;
  final String name;
  final String imageUrl;
  final String description;
  final String category;
  final String cuisine;
  final String difficulty;
  final List<String> dietary;
  final List<RecipeIngredient> ingredients;
  final int preparationTime;
  final int cookingTime;
  final int servings;
  final double rating;
  final String reviewCount;
  final List<String> instructions;

  const Recipe({
    required this.id,
    required this.name,
    required this.imageUrl,
    required this.description,
    required this.category,
    required this.cuisine,
    required this.difficulty,
    required this.dietary,
    required this.ingredients,
    required this.preparationTime,
    required this.cookingTime,
    required this.servings,
    this.rating = 4.8,
    this.reviewCount = '2.5k',
    required this.instructions,
  });

  int get totalTime => preparationTime + cookingTime;

  factory Recipe.fromJson(Map<String, dynamic> j) => Recipe(
        id: j['id']?.toString() ?? '',
        name: j['name']?.toString() ?? '',
        imageUrl: j['imageUrl']?.toString() ?? '',
        description: j['description']?.toString() ?? '',
        category: j['category']?.toString() ?? 'Main Course',
        cuisine: j['cuisine']?.toString() ?? 'International',
        difficulty: j['difficulty']?.toString() ?? 'Easy',
        dietary: List<String>.from(j['dietary'] ?? const []),
        ingredients: (j['ingredients'] as List? ?? const [])
            .map((e) => RecipeIngredient.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        preparationTime: (j['preparationTime'] as num?)?.toInt() ?? 0,
        cookingTime: (j['cookingTime'] as num?)?.toInt() ?? 0,
        servings: (j['servings'] as num?)?.toInt() ?? 2,
        rating: (j['rating'] as num?)?.toDouble() ?? 4.8,
        reviewCount: j['reviewCount']?.toString() ?? '2.1k',
        instructions: List<String>.from(j['instructions'] ?? const []),
      );
}

class HistoryEntry {
  final String recipeId;
  final DateTime viewedAt;

  const HistoryEntry({required this.recipeId, required this.viewedAt});

  factory HistoryEntry.fromJson(Map<String, dynamic> json) => HistoryEntry(
        recipeId: json['recipeId']?.toString() ?? '',
        viewedAt: DateTime.tryParse(json['viewedAt']?.toString() ?? '') ??
            DateTime.now(),
      );

  Map<String, dynamic> toJson() => {
        'recipeId': recipeId,
        'viewedAt': viewedAt.toIso8601String(),
      };
}
