import '../models/recipe.dart';

/// Built-in offline recipe synthesizer, strict dish finder, Roman Urdu
/// ingredient parser, and star-free response formatter.
class OfflineChef {
  OfflineChef._();

  static const Set<String> pantryBasics = {
    'salt', 'water', 'oil', 'cooking oil', 'olive oil', 'vegetable oil',
    'butter', 'ghee', 'black pepper', 'pepper', 'red chili', 'chili',
    'turmeric', 'cumin', 'garam masala', 'spices', 'sugar', 'coriander',
    'herbs', 'ginger', 'garlic',
  };

  static const Map<String, String> romanUrduMap = {
    'aloo': 'Potato', 'alu': 'Potato', 'matar': 'Peas', 'mutter': 'Peas',
    'gajar': 'Carrot', 'anda': 'Egg', 'anday': 'Egg', 'pyaz': 'Onion',
    'pyaaz': 'Onion', 'tamatar': 'Tomato', 'daal': 'Lentils', 'dal': 'Lentils',
    'gosht': 'Beef', 'mutton': 'Beef', 'qeema': 'Beef', 'keema': 'Beef',
    'bhindi': 'Okra', 'palak': 'Spinach', 'chawal': 'Rice', 'doodh': 'Milk',
    'murghi': 'Chicken', 'dahi': 'Yogurt', 'lehsan': 'Garlic', 'adrak': 'Ginger',
    'mirch': 'Chili', 'chana': 'Chickpeas', 'chai': 'Tea', 'roti': 'Bread',
    'double roti': 'Bread', 'suji': 'Semolina', 'sooji': 'Semolina', 'seviyan': 'Vermicelli', 'gur': 'Jaggery', 'cheeni': 'Sugar', 'elaichi': 'Cardamom', 'kela': 'Banana', 'aam': 'Mango', 'besan': 'Gram Flour',
    'paneer': 'Paneer', 'baingan': 'Eggplant', 'karela': 'Bitter Gourd',
    'tinda': 'Tinda', 'lobia': 'Lobia', 'sabzi': 'Vegetables',
  };

  static const Set<String> _nonFoodIndicators = {
    'python', 'java', 'javascript', 'coding', 'program', 'homework', 'math',
    'equation', 'politics', 'president', 'prime minister', 'cricket', 'football',
    'weather', 'movie', 'song', 'crypto', 'bitcoin', 'stock', 'exam', 'essay',
    'history', 'capital of', 'translate', 'joke', 'poem',
  };

  static const Set<String> _foodKeywords = {
    'recipe', 'cook', 'make', 'banay', 'bana', 'pakay', 'paka', 'dish', 'food',
    'eat', 'meal', 'breakfast', 'lunch', 'dinner', 'snack', 'dessert', 'sweet',
    'chai', 'tea', 'coffee', 'drink', 'juice', 'lassi', 'smoothie', 'soup',
    'salad', 'curry', 'karahi', 'biryani', 'pulao', 'daal', 'dal', 'kebab',
    'tikka', 'nihari', 'haleem', 'korma', 'paratha', 'naan', 'roti', 'halwa',
    'kheer', 'samosa', 'pakora', 'chaat', 'pasta', 'pizza', 'burger', 'sandwich',
    'bread', 'chicken', 'beef', 'mutton', 'fish', 'egg', 'anda', 'anday',
    'potato', 'aloo', 'carrot', 'gajar', 'tomato', 'tamatar', 'onion', 'pyaz',
    'rice', 'chawal', 'peas', 'matar', 'spinach', 'palak', 'okra', 'bhindi',
    'milk', 'doodh', 'yogurt', 'dahi', 'cheese', 'paneer', 'fridge', 'ingredient',
    'substitute', 'replace', 'spice', 'masala', 'fry', 'bake', 'boil', 'grill',
    'khana', 'khanay', 'sabzi', 'gosht', 'qeema', 'keema', 'omelette', 'bhurji',
  };

  static bool isPantryBasic(String raw) {
    final clean = raw.toLowerCase().replaceAll(RegExp(r'[^a-z ]'), '').trim();
    return pantryBasics.any((p) => clean == p || clean.contains(p));
  }

  static bool isFoodRelated(String text, [List<Recipe> catalog = const []]) {
    final q = text.toLowerCase().trim();
    if (_nonFoodIndicators.any((w) => q.contains(w)) &&
        !_foodKeywords.any((w) => q.contains(w))) {
      return false;
    }
    if (_foodKeywords.any((w) => q.contains(w))) return true;
    if (romanUrduMap.keys.any((k) => RegExp('\\b$k\\b').hasMatch(q))) return true;
    for (final r in catalog) {
      final rn = r.name.toLowerCase();
      if (q.contains(rn) || rn.contains(q)) return true;
    }
    return false;
  }

  /// Classifies any ingredient list into 4 strict culinary classes:
  /// 'drink', 'sweet', 'breakfast', or 'savory' so sweet spices and savory
  /// spices NEVER mix across any generated recipe or variant.
  static List<Recipe> _catalog = const [];

  /// Used ONLY to pick a matching local offline photo — NEVER to replace the generated recipe.
  static void registerCatalog(List<Recipe> recipes) {
    _catalog = recipes;
  }

  static String _detectDishStyle(List<String> lower) {
    bool hasAny(List<String> keys) =>
        lower.any((i) => keys.any((k) => i.contains(k)));

    final hasMeat = hasAny([
      'chicken', 'beef', 'mutton', 'lamb', 'gosht', 'qeema', 'keema',
      'fish', 'prawn', 'shrimp', 'tikka', 'kabab', 'kebab', 'meat', 'salmon', 'tuna', 'murghi', 'machli'
    ]);
    final hasLeafy = hasAny([
      'saag', 'sarson', 'palak', 'spinach', 'methi', 'bathua', 'mustard green', 'kale'
    ]);
    final hasPinni = hasAny(['alsi', 'flax', 'flaxseed', 'besan', 'gram flour', 'pinni', 'laddoo', 'ladoo']);
    final hasDaal = hasAny([
      'daal', 'dal', 'lentil', 'moong', 'masoor', 'chana', 'chickpea',
      'lobia', 'rajma', 'mash', 'beans'
    ]);
    final hasRice = hasAny(['rice', 'chawal', 'basmati', 'biryani', 'pulao']);
    final hasPasta = hasAny(['pasta', 'noodle', 'macaroni', 'spaghetti', 'chowmein']);
    final hasEgg = hasAny(['egg', 'anda', 'andy']);
    final hasPotato = hasAny(['potato', 'aloo', 'alu']);
    final hasOnion = hasAny(['onion', 'pyaz']);
    final hasSavoryVeg = hasAny([
      'potato', 'aloo', 'alu', 'onion', 'pyaz', 'tomato', 'tamatar',
      'garlic', 'lehsan', 'ginger', 'adrak', 'pea', 'matar', 'okra', 'bhindi',
      'cauliflower', 'gobhi', 'gobi', 'eggplant', 'baingan', 'karela',
      'tori', 'tinda', 'capsicum', 'shimla', 'mushroom', 'cabbage',
      'band gobhi', 'chili', 'mirch', 'broccoli', 'zucchini'
    ]);
    final hasJuiceFruit = hasAny([
      'orange', 'malta', 'kinnow', 'mosambi', 'mango', 'aam', 'apple', 'seb',
      'watermelon', 'tarbooz', 'pomegranate', 'anar', 'lemon', 'nimbu', 'lime',
      'pineapple', 'strawberry', 'grape', 'peach', 'falsa', 'lychee', 'guava',
      'juice', 'mint', 'pudina', 'berry', 'kiwi'
    ]);
    final hasHotDrink = hasAny([
      'tea', 'chai', 'patti', 'coffee', 'espresso', 'kahwa', 'cocoa', 'green tea'
    ]);
    final hasSweetCore = hasAny([
      'sooji', 'suji', 'semolina', 'seviyan', 'vermicelli', 'halwa', 'kheer',
      'custard', 'sugar', 'cheeni', 'gur', 'jaggery', 'honey', 'chocolate',
      'date', 'khajoor', 'khoya', 'condensed milk', 'biscuit', 'cake', 'cream',
      'banana', 'kela', 'oats', 'oatmeal'
    ]);
    final hasMilk = hasAny(['milk', 'doodh', 'dudh']);
    final hasYogurt = hasAny(['yogurt', 'dahi', 'curd', 'lassi']);
    final hasBread = hasAny(['bread', 'toast', 'bun', 'paratha', 'roti']);
    final hasCarrotOrRice = hasAny(['carrot', 'gajar', 'rice', 'chawal', 'bread', 'roti']);
    final hasSalad = hasAny(['cucumber', 'kheera', 'lettuce', 'salad', 'raita', 'kachumber', 'avocado']);

    if (hasHotDrink && !hasMeat && !hasSavoryVeg && !hasLeafy) return 'hot_drink';
    if (hasYogurt && !hasMeat && !hasSavoryVeg && !hasLeafy && !hasDaal && !hasRice && !hasEgg) return 'lassi';
    if (hasJuiceFruit && !hasMeat && !hasSavoryVeg && !hasLeafy && !hasDaal && !hasRice && !hasMilk) return 'juice';
    if (hasJuiceFruit && hasMilk && !hasMeat && !hasSavoryVeg && !hasLeafy && !hasSweetCore) return 'shake';
    if (hasPinni && !hasMeat && !hasSavoryVeg && !hasLeafy) return 'pinni';
    if (hasEgg && hasMilk && !hasMeat && !hasSavoryVeg && !hasLeafy && !hasDaal && !hasRice) return 'egg_milk_sweet';
    if ((hasSweetCore || (hasMilk && hasCarrotOrRice)) && !hasMeat && !hasLeafy && !hasDaal && !hasSavoryVeg) return 'sweet';
    if (hasLeafy && hasMeat) return 'palak_gosht';
    if (hasLeafy) return 'leafy_saag';
    if (hasEgg && (hasPotato || hasOnion) && !hasMeat && !hasRice && !hasDaal) return 'egg_bhujia';
    if (hasSalad && !hasMeat && !hasLeafy && !hasDaal && !hasRice && !hasPasta) return 'salad';
    if (hasPasta && !hasRice) return 'pasta';
    if (hasMeat && hasRice) return 'rice';
    if (hasMeat) return 'meat';
    if (hasRice) return 'rice';
    if (hasDaal) return 'daal';
    if ((hasEgg || hasBread) && !hasLeafy && !hasDaal) return 'breakfast';
    return 'sabzi';
  }

  static String _titleCase(String s) {
    if (s.trim().isEmpty) return s;
    return s
        .trim()
        .split(RegExp(r'\s+'))
        .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
        .join(' ');
  }

  /// Picks the closest local offline photo from assets/images/ for display in Recipe Detail & Cooking Mode.
  static String resolveBestOfflineImage(Recipe recipe, List<Recipe> catalog) {
    final list = catalog.isNotEmpty ? catalog : _catalog;
    if (!recipe.id.startsWith('offline_gen_') || list.isEmpty) {
      return recipe.imageUrl;
    }

    const photoKeywords = <String, List<String>>{
      'orange': ['orange', 'juice', 'citrus', 'lemon', 'smoothie'],
      'mango': ['mango', 'smoothie', 'lassi', 'shake'],
      'juice': ['juice', 'smoothie', 'lemonade', 'lassi'],
      'shake': ['shake', 'smoothie', 'lassi', 'milkshake'],
      'lassi': ['lassi', 'yogurt', 'smoothie'],
      'chai': ['chai', 'tea', 'coffee'],
      'tea': ['tea', 'chai', 'coffee'],
      'coffee': ['coffee', 'espresso', 'latte'],
      'saag': ['saag', 'palak', 'spinach'],
      'palak': ['palak', 'spinach', 'saag'],
      'pinni': ['ladoo', 'laddoo', 'halwa', 'sweet', 'dessert'],
      'alsi': ['ladoo', 'laddoo', 'halwa', 'sweet'],
      'besan': ['besan', 'ladoo', 'halwa', 'sweet'],
      'sooji': ['sooji', 'halwa', 'kheer', 'pudding'],
      'gajar': ['gajar', 'carrot', 'halwa'],
      'halwa': ['halwa', 'kheer', 'pudding'],
      'kheer': ['kheer', 'pudding', 'custard'],
      'custard': ['custard', 'pudding', 'flan', 'french toast'],
      'egg': ['omelette', 'egg', 'anda', 'scrambled'],
      'anda': ['omelette', 'egg', 'anda'],
      'anday': ['omelette', 'egg', 'anda'],
      'daal': ['daal', 'dal', 'lentil', 'mash'],
      'dal': ['daal', 'dal', 'lentil', 'mash'],
      'aloo': ['aloo', 'potato', 'curry'],
      'matar': ['matar', 'pea', 'aloo'],
      'bhindi': ['bhindi', 'okra'],
      'gobhi': ['gobhi', 'cauliflower'],
      'biryani': ['biryani', 'pulao', 'rice'],
      'pulao': ['pulao', 'biryani', 'rice'],
      'rice': ['rice', 'biryani', 'pulao'],
      'chicken': ['chicken', 'karahi', 'handi', 'curry'],
      'beef': ['beef', 'karahi', 'curry'],
      'mutton': ['mutton', 'lamb', 'karahi'],
      'gosht': ['mutton', 'beef', 'karahi', 'gosht'],
      'fish': ['fish', 'salmon', 'curry'],
      'pasta': ['pasta', 'spaghetti', 'macaroni'],
      'salad': ['salad', 'kachumber', 'raita'],
    };

    final rawText = recipe.name.toLowerCase().replaceAll(RegExp(r'[^a-z\s]'), ' ');
    final tokens = rawText.split(RegExp(r'\s+')).where((w) => w.length >= 3).toSet();
    final expanded = <String>{...tokens};
    for (final t in tokens) {
      if (photoKeywords.containsKey(t)) expanded.addAll(photoKeywords[t]!);
    }

    Recipe? best;
    int bestScore = 0;
    for (final r in list) {
      if (!r.imageUrl.startsWith('assets/')) continue;
      final rName = r.name.toLowerCase();
      int score = 0;
      for (final t in tokens) {
        if (rName.contains(t)) score += 5;
      }
      for (final s in expanded) {
        if (rName.contains(s)) score += 2;
      }
      if (r.category.toLowerCase() == recipe.category.toLowerCase()) score += 2;
      if (score > bestScore && score >= 5) {
        bestScore = score;
        best = r;
      }
    }
    return best?.imageUrl ?? recipe.imageUrl;
  }

  static Recipe _withMatchedPhoto(Recipe r) {
    final img = resolveBestOfflineImage(r, _catalog);
    if (img == r.imageUrl) return r;
    return Recipe(
      id: r.id,
      name: r.name,
      imageUrl: img,
      description: r.description,
      category: r.category,
      cuisine: r.cuisine,
      difficulty: r.difficulty,
      dietary: r.dietary,
      ingredients: r.ingredients,
      preparationTime: r.preparationTime,
      cookingTime: r.cookingTime,
      servings: r.servings,
      rating: r.rating,
      reviewCount: r.reviewCount,
      instructions: r.instructions,
    );
  }

  static String _defaultQtyForUserItem(String item, String style) {
    final n = item.toLowerCase();
    if (n.contains('milk') || n.contains('doodh') || n.contains('water') || n.contains('yogurt') || n.contains('dahi')) return '2 cups';
    if (n.contains('egg') || n.contains('anda')) return '3 pcs';
    if (n.contains('bread') || n.contains('toast')) return '4 pcs';
    if (n.contains('onion') || n.contains('pyaz')) return '2 pcs';
    if (n.contains('tomato') || n.contains('tamatar')) return '3 pcs';
    if (n.contains('garlic') || n.contains('lehsan')) return '5 pcs';
    if (n.contains('ginger') || n.contains('adrak')) return '1 tbsp';
    if (n.contains('chili') || n.contains('mirch')) return '3 pcs';
    if (n.contains('sugar') || n.contains('cheeni') || n.contains('honey') || n.contains('gur') || n.contains('jaggery')) return '150 g';
    if (n.contains('ghee') || n.contains('butter') || n.contains('oil')) return '4 tbsp';
    if (n.contains('sooji') || n.contains('suji') || n.contains('semolina') || n.contains('seviyan') || n.contains('daal') || n.contains('dal') || n.contains('alsi') || n.contains('besan')) {
      return '250 g';
    }
    if (n.contains('saag') || n.contains('sarson') || n.contains('palak') || n.contains('spinach')) return '1 kg';
    return '500 g';
  }

  static String _smartVegPrep(List<String> lower, String mainTitle) {
    final joined = lower.join(' ');
    if (joined.contains('bhindi') || joined.contains('okra')) {
      return 'Wash 500 g $mainTitle and pat completely dry with a clean towel before trimming ends and slicing into 1-inch pieces (keeping it dry prevents stickiness).';
    }
    if (joined.contains('gobhi') || joined.contains('cauliflower')) {
      return 'Separate 500 g $mainTitle into even bite-sized florets, soak briefly in lightly salted water, then rinse and drain well.';
    }
    if (joined.contains('aloo') || joined.contains('potato')) {
      return 'Wash, peel, and cut 500 g $mainTitle into uniform cubes so every piece cooks evenly.';
    }
    if (joined.contains('baingan') || joined.contains('eggplant')) {
      return 'Wash 500 g $mainTitle, trim the stems, and cube into medium chunks.';
    }
    return 'Wash 500 g $mainTitle thoroughly under running water, trim the ends, and chop into even bite-sized pieces.';
  }

  /// 100% Scratch Offline Recipe Generator — NEVER pulls unrelated recipes from the dataset.
  static Recipe buildExactFridgeRecipe(List<String> userIngredients) {
    return buildRecipeVariant(userIngredients, variant: 0);
  }

  static Recipe buildRecipeVariant(List<String> userIngredients, {int variant = 0}) {
    final cleaned = userIngredients
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final safeList = cleaned.isEmpty ? ['Mixed Vegetables'] : cleaned;
    final lower = safeList.map((e) => e.toLowerCase()).toList();
    final style = _detectDishStyle(lower);
    final v = variant % 3;

    bool hasIng(String k) => lower.any((i) => i.contains(k));

    final primary = _titleCase(safeList.first);
    final titleList = safeList.take(3).map(_titleCase).join(' & ');
    final ts = DateTime.now().millisecondsSinceEpoch;
    final userRecipeIngs = safeList
        .map((item) => RecipeIngredient(
              name: _titleCase(item),
              quantity: _defaultQtyForUserItem(item, style),
            ))
        .toList();

    // 1. FRESH JUICES (Zero oil, zero spices, zero stove!)
    if (style == 'juice') {
      final isCitrus = hasIng('orange') || hasIng('malta') || hasIng('kinnow') ||
          hasIng('mosambi') || hasIng('lemon') || hasIng('lime');
      final names = ['Fresh $titleList Juice', 'Chilled $primary Cooler', 'Kala Namak $primary Refresher'];
      return _withMatchedPhoto(Recipe(
        id: 'offline_gen_${ts}_juice_$v',
        name: names[v],
        imageUrl: 'assets/images/healthy_bowl.jpg',
        description: '100% fresh cold $titleList juice made strictly from your selected fruit — zero oil, zero stove.',
        category: 'Beverage',
        cuisine: 'Fresh Drinks',
        difficulty: 'Easy',
        dietary: const ['Vegetarian', 'Vegan', 'Gluten-Free', 'No-Cook'],
        ingredients: [
          ...userRecipeIngs,
          if (!hasIng('water')) const RecipeIngredient(name: 'Chilled Water', quantity: '1 cup'),
          if (!hasIng('sugar') && !hasIng('honey')) const RecipeIngredient(name: 'Sugar', quantity: '2 tbsp'),
          if (v == 2) const RecipeIngredient(name: 'Kala Namak (Black Salt)', quantity: '0.25 tsp'),
          const RecipeIngredient(name: 'Ice Cubes', quantity: '1 cup'),
        ],
        preparationTime: 5,
        cookingTime: 0,
        servings: 2,
        rating: 4.9,
        reviewCount: 'Fresh',
        instructions: isCitrus
            ? [
                'Wash 500 g $titleList under cold running water and gently roll each fruit on the counter with your palm for 10 seconds to loosen the juice.',
                'Cut each fruit in half crosswise and flick out any visible seeds.',
                'Squeeze the halves firmly using a citrus press or manual juicer (or peel, remove white pith & seeds, blend with 1 cup chilled water for 15 seconds, and strain).',
                'Stir in 2 tbsp sugar${v == 2 ? ' and 0.25 tsp kala namak' : ''} until completely dissolved.',
                'Pour over 1 cup ice cubes and serve cold immediately.',
              ]
            : [
                'Wash 500 g $titleList, peel if needed, and remove seeds or core.',
                'Add rough chunks to a blender with 1 cup chilled water and 2 tbsp sugar, and blend 30 seconds until smooth.',
                'Strain through a fine sieve if desired${v == 2 ? ', then stir in 0.25 tsp kala namak' : ''}.',
                'Pour over 1 cup ice cubes and serve chilled.',
              ],
      ));
    }

    // 2. MILKSHAKES & SMOOTHIES (Zero stove, zero spices!)
    if (style == 'shake') {
      final names = ['Creamy $titleList Milkshake', 'Chilled $primary Smoothie', 'Thick $titleList Shake'];
      return _withMatchedPhoto(Recipe(
        id: 'offline_gen_${ts}_shake_$v',
        name: names[v],
        imageUrl: 'assets/images/healthy_bowl.jpg',
        description: 'Cold, velvety $titleList milkshake blended fresh in minutes.',
        category: 'Beverage',
        cuisine: 'Fresh Drinks',
        difficulty: 'Easy',
        dietary: const ['Vegetarian', 'Gluten-Free', 'No-Cook'],
        ingredients: [
          ...userRecipeIngs,
          if (!hasIng('sugar') && !hasIng('honey')) const RecipeIngredient(name: 'Sugar', quantity: '2 tbsp'),
          const RecipeIngredient(name: 'Ice Cubes', quantity: '1 cup'),
        ],
        preparationTime: 5,
        cookingTime: 0,
        servings: 2,
        rating: 4.9,
        reviewCount: 'Fresh',
        instructions: [
          'Wash and peel the fruit, remove seeds/pit, and cut into rough chunks.',
          'Add $titleList, 2 tbsp sugar, and 1 cup ice cubes into a blender.',
          'Blend on high for 40 seconds until thick, frothy, and completely smooth.',
          'Pour into chilled glasses and serve immediately.',
        ],
      ));
    }

    // 3. LASSI (Zero stove, zero oil!)
    if (style == 'lassi') {
      final names = ['Punjabi Meethi Lassi', 'Namkeen Lassi', 'Frothy $titleList Lassi'];
      return _withMatchedPhoto(Recipe(
        id: 'offline_gen_${ts}_lassi_$v',
        name: names[v],
        imageUrl: 'assets/images/healthy_bowl.jpg',
        description: 'Refreshing, frothy yogurt lassi blended cold in 3 minutes.',
        category: 'Beverage',
        cuisine: 'Pakistani',
        difficulty: 'Easy',
        dietary: const ['Vegetarian', 'Gluten-Free', 'No-Cook'],
        ingredients: [
          ...userRecipeIngs,
          if (!hasIng('water') && !hasIng('milk')) const RecipeIngredient(name: 'Chilled Water', quantity: '1 cup'),
          RecipeIngredient(name: v == 1 ? 'Salt' : 'Sugar', quantity: v == 1 ? '0.5 tsp' : '3 tbsp'),
          const RecipeIngredient(name: 'Ice Cubes', quantity: '1 cup'),
        ],
        preparationTime: 4,
        cookingTime: 0,
        servings: 2,
        rating: 4.9,
        reviewCount: 'Desi Classic',
        instructions: [
          'Add $titleList and 1 cup chilled water into a blender or jug.',
          v == 1 ? 'Add 0.5 tsp salt.' : 'Add 3 tbsp sugar.',
          'Add 1 cup ice cubes and blend 30 seconds until frothy on top.',
          'Pour into tall glasses and serve cold right away.',
        ],
      ));
    }

    // 4. HOT DRINKS (Chai / Coffee / Kahwa)
    if (style == 'hot_drink') {
      final isCoffee = hasIng('coffee') || hasIng('espresso');
      final names = isCoffee
          ? ['Frothy Hot $primary', 'Desi Beaten Coffee', 'Hot Creamy $primary']
          : ['Kadak Doodh Patti Chai', 'Elaichi Chai', 'Hot Brewed $primary'];
      return _withMatchedPhoto(Recipe(
        id: 'offline_gen_${ts}_hotdrink_$v',
        name: names[v],
        imageUrl: 'assets/images/healthy_bowl.jpg',
        description: 'Freshly brewed $titleList — zero oil, zero savory spices.',
        category: 'Beverage',
        cuisine: 'Pakistani',
        difficulty: 'Easy',
        dietary: const ['Vegetarian', 'Gluten-Free'],
        ingredients: [
          ...userRecipeIngs,
          if (!hasIng('water')) const RecipeIngredient(name: 'Water', quantity: '1 cup'),
          if (!hasIng('sugar')) const RecipeIngredient(name: 'Sugar', quantity: '2 tbsp'),
        ],
        preparationTime: 2,
        cookingTime: 8,
        servings: 2,
        rating: 4.9,
        reviewCount: 'Desi Classic',
        instructions: isCoffee
            ? [
                'Beat coffee, 2 tbsp sugar, and 1 tbsp warm water in a mug for 2 minutes until frothy.',
                'Heat milk or water until steaming hot.',
                'Pour gently over the whipped coffee while stirring slowly and serve piping hot.',
              ]
            : [
                'Bring 1 cup water to a boil in a saucepan and brew tea leaves for 2 minutes.',
                'Add milk (if using) and 2 tbsp sugar, then simmer 4 to 5 minutes until rich.',
                'Strain into warm cups and serve piping hot.',
              ],
      ));
    }

    // 5. ALSI KI PINNIYAN & BESAN KI PINNIYAN (Traditional Pakistani Winter Sweets!)
    if (style == 'pinni') {
      final isAlsi = hasIng('alsi') || hasIng('flax');
      final names = isAlsi
          ? ['Desi Alsi ki Pinniyan', 'Gur Wali Alsi Pinni', 'Roasted Flaxseed Laddoo']
          : ['Besan ki Pinniyan', 'Desi Besan Laddoo', 'Bhuna Besan Halwa'];
      return _withMatchedPhoto(Recipe(
        id: 'offline_gen_${ts}_pinni_$v',
        name: names[v],
        imageUrl: 'assets/images/dessert_donut.jpg',
        description: isAlsi
            ? 'Authentic Punjabi winter Alsi ki Pinniyan made by dry-roasting flaxseeds, binding with warm gur and desi ghee, and hand-rolling into round pinniyan.'
            : 'Traditional slow-roasted Besan ki Pinniyan cooked on low flame in desi ghee until deep golden and nutty, then shaped into soft laddoos.',
        category: 'Dessert',
        cuisine: 'Pakistani',
        difficulty: 'Medium',
        dietary: const ['Vegetarian', 'Sweet'],
        ingredients: [
          ...userRecipeIngs,
          if (!hasIng('ghee') && !hasIng('butter')) const RecipeIngredient(name: 'Desi Ghee', quantity: '6 tbsp'),
          if (!hasIng('gur') && !hasIng('jaggery') && !hasIng('sugar') && !hasIng('cheeni'))
            RecipeIngredient(name: isAlsi ? 'Gur (Jaggery)' : 'Powdered Sugar or Gur', quantity: '150 g'),
        ],
        preparationTime: 10,
        cookingTime: 20,
        servings: 8,
        rating: 4.9,
        reviewCount: 'Desi Classic',
        instructions: isAlsi
            ? [
                'Dry-roast 250 g Alsi (flaxseeds) in a heavy pan over low-medium heat for 5 to 6 minutes, stirring constantly until they start crackling and smell nutty. Cool slightly and grind coarsely.',
                'Melt 6 tbsp desi ghee in the same pan over low heat (if using whole wheat flour/atta, roast it in the ghee until golden).',
                'Dissolve 150 g crushed gur (jaggery) with 3 tbsp water on low heat until melted into a smooth syrup (do not over-boil).',
                'Turn off the flame, combine the roasted ground alsi, warm desi ghee, and melted gur thoroughly.',
                'While the mixture is still comfortably warm, grease your palms with a little ghee and press handfuls firmly into round Alsi ki Pinniyan. Cool completely to set.',
              ]
            : [
                'Heat 6 tbsp desi ghee in a heavy karahi over very low heat.',
                'Add 250 g Besan (gram flour) and roast slowly on low flame for 12 to 15 minutes, stirring continuously so it never burns, until the besan turns deep golden, glossy, and rich-aroma fills the kitchen.',
                'Turn off the heat and let the roasted besan cool until warm to the touch (not piping hot, otherwise sugar will melt and turn runny).',
                'Mix in 150 g powdered sugar or grated gur thoroughly until evenly combined.',
                'Shape warm portions firmly between your palms into smooth round Besan ki Pinniyan and let set for 20 minutes.',
              ],
      ));
    }

    // 6. EGG + MILK (Custard / French Toast / Butter-Scrambled Eggs — ZERO turmeric!)
    if (style == 'egg_milk_sweet') {
      final hasBread = hasIng('bread') || hasIng('toast');
      final names = hasBread
          ? ['Golden French Toast', 'Warm Bread & Egg Pudding', 'Sweet Egg Milk Toast']
          : ['Creamy Egg & Milk Custard', 'Caramel Egg Pudding', 'Silky Butter-Scrambled Eggs'];
      if (!hasBread && v == 2) {
        return _withMatchedPhoto(Recipe(
          id: 'offline_gen_${ts}_eggmilk_$v',
          name: names[v],
          imageUrl: 'assets/images/omelette.jpg',
          description: 'Soft butter-scrambled eggs with milk — simple salt and pepper only, zero turmeric.',
          category: 'Breakfast',
          cuisine: 'International',
          difficulty: 'Easy',
          dietary: const ['High-Protein', 'Quick', 'Gluten-Free'],
          ingredients: [
            ...userRecipeIngs,
            const RecipeIngredient(name: 'Butter', quantity: '1.5 tbsp'),
            const RecipeIngredient(name: 'Salt', quantity: '0.25 tsp'),
            const RecipeIngredient(name: 'Black Pepper', quantity: '0.25 tsp'),
          ],
          preparationTime: 3,
          cookingTime: 5,
          servings: 2,
          rating: 4.9,
          reviewCount: 'Quick',
          instructions: const [
            'Whisk eggs, milk, and 0.25 tsp salt gently until smooth.',
            'Melt 1.5 tbsp butter in a non-stick pan over low heat.',
            'Pour in the egg-milk mixture and fold gently from the edges as soft curds form.',
            'Remove while creamy, finish with 0.25 tsp black pepper, and serve immediately.',
          ],
        ));
      }
      return _withMatchedPhoto(Recipe(
        id: 'offline_gen_${ts}_eggmilk_$v',
        name: names[v],
        imageUrl: 'assets/images/dessert_donut.jpg',
        description: hasBread
            ? 'Golden sweet French toast made with your exact egg, milk, and bread — zero turmeric.'
            : 'Smooth homemade egg and milk custard — zero oil, zero turmeric, zero chili.',
        category: hasBread ? 'Breakfast' : 'Dessert',
        cuisine: 'International',
        difficulty: 'Easy',
        dietary: const ['Vegetarian', 'Sweet'],
        ingredients: [
          ...userRecipeIngs,
          if (!hasIng('sugar')) RecipeIngredient(name: 'Sugar', quantity: hasBread ? '2 tbsp' : '4 tbsp'),
          if (hasBread) const RecipeIngredient(name: 'Butter', quantity: '1.5 tbsp'),
        ],
        preparationTime: 5,
        cookingTime: hasBread ? 8 : 15,
        servings: 2,
        rating: 4.9,
        reviewCount: 'Sweet Favorite',
        instructions: hasBread
            ? const [
                'Whisk eggs, milk, and 2 tbsp sugar together in a shallow dish.',
                'Melt 1.5 tbsp butter on a flat tawa or pan over medium-low heat.',
                'Dip each bread slice into the egg-milk mixture for 5 seconds per side.',
                'Cook on the tawa 2 to 3 minutes per side until puffed and golden brown.',
              ]
            : const [
                'Whisk eggs and 4 tbsp sugar in a bowl until smooth.',
                'Warm milk in a saucepan over low-medium heat until steaming (do not boil).',
                'Slowly whisk a ladle of warm milk into the eggs, then pour back into the saucepan.',
                'Cook on very low heat 6 to 8 minutes, stirring continuously until thickened enough to coat a spoon (never boil).',
                'Pour into bowls, cool, and chill 1 hour before serving.',
              ],
      ));
    }

    // 7. PALAK GOSHT / PALAK CHICKEN (Authentic Two-Stage Cooking!)
    if (style == 'palak_gosht') {
      final isChicken = hasIng('chicken') || hasIng('murghi');
      final meatWord = isChicken ? 'Chicken' : 'Gosht';
      final names = ['Authentic Palak $meatWord', 'Lahori Bhuna Palak $meatWord', 'Dhaba-Style Palak $meatWord'];
      return _withMatchedPhoto(Recipe(
        id: 'offline_gen_${ts}_palakgosht_$v',
        name: names[v],
        imageUrl: 'assets/images/curry_karahi.jpg',
        description: 'Rich Pakistani Palak $meatWord where spinach is blanched separately and folded into tender bhuna meat until glossy oil rises.',
        category: 'Main Course',
        cuisine: 'Pakistani',
        difficulty: 'Medium',
        dietary: const ['High-Protein', 'Gluten-Free'],
        ingredients: [
          ...userRecipeIngs,
          const RecipeIngredient(name: 'Cooking Oil or Ghee', quantity: '4 tbsp'),
          const RecipeIngredient(name: 'Salt', quantity: '1.5 tsp'),
          const RecipeIngredient(name: 'Red Chili Powder', quantity: '1 tsp'),
          const RecipeIngredient(name: 'Turmeric & Coriander Powder', quantity: '1 tsp'),
        ],
        preparationTime: 15,
        cookingTime: 35,
        servings: 4,
        rating: 4.9,
        reviewCount: 'Desi Classic',
        instructions: [
          'Wash 1 kg spinach/palak leaves 3 to 4 times to remove grit, blanch in boiling water for 3 minutes, drain, and pulse coarsely (keep a rustic texture, not watery).',
          'Heat 4 tbsp cooking oil or ghee in a pot, sear 500 g $meatWord on high heat for 5 minutes until color changes.',
          'Add 1.5 tsp salt, 1 tsp red chili powder, 1 tsp turmeric & coriander powder (plus any onion/tomato you selected), cover, and cook until the meat is tender.',
          'Fold in the blanched palak and cook uncovered on medium heat (bhunai) for 8 to 10 minutes until excess moisture dries and glossy oil separates at the edges.',
          'Serve piping hot with naan, roti, or steamed rice.',
        ],
      ));
    }

    // 8. SARSON KA SAAG / PALAK (Ghota Style — ZERO peeling, ZERO roasting, ZERO turmeric!)
    if (style == 'leafy_saag') {
      final isPalak = (hasIng('palak') || hasIng('spinach')) && !hasIng('saag') && !hasIng('sarson');
      final names = isPalak
          ? ['Ghota $titleList', 'Makhan Wala $primary Saag', 'Garlic Tarka $primary']
          : ['Sarson ka Saag (Ghota Style)', 'Lahori Makhan Wala Saag', 'Punjabi Tarka Saag'];
      return _withMatchedPhoto(Recipe(
        id: 'offline_gen_${ts}_saag_$v',
        name: names[v],
        imageUrl: 'assets/images/vegetarian_salad.jpg',
        description: 'Traditional slow-cooked $titleList mashed to velvety bharta/ghota texture with desi ghee tarka — zero peeling, zero roasting.',
        category: 'Main Course',
        cuisine: 'Pakistani',
        difficulty: 'Medium',
        dietary: const ['Vegetarian', 'Gluten-Free'],
        ingredients: [
          ...userRecipeIngs,
          const RecipeIngredient(name: 'Desi Ghee or Butter', quantity: '4 tbsp'),
          const RecipeIngredient(name: 'Water', quantity: '1.5 cups'),
          const RecipeIngredient(name: 'Salt', quantity: '1.5 tsp'),
        ],
        preparationTime: 15,
        cookingTime: 35,
        servings: 4,
        rating: 4.9,
        reviewCount: 'Desi Classic',
        instructions: [
          'Wash 1 kg $titleList thoroughly 3 to 4 times in a large bowl of water to remove grit. Trim tough stems and roughly chop the leaves (no peeling needed).',
          'Add chopped greens, 1.5 cups water, and 1.5 tsp salt to a pot or pressure cooker. Cook until completely soft (15–20 min in a pressure cooker, or 40 min covered).',
          'Mash the cooked greens thoroughly with a wooden madhani (ghotna) or pulse briefly with a hand blender into a smooth bharta/ghota texture.',
          'Heat 4 tbsp desi ghee or butter in a small pan until sizzling and pour the hot tarka over the saag.',
          'Fold gently and serve piping hot with makki ki roti or chapati.',
        ],
      ));
    }

    // 9. ALOO ANDAY & ANDAY PYAZ (Classic Pakistani Home Bhujia!)
    if (style == 'egg_bhujia') {
      final isAloo = hasIng('aloo') || hasIng('potato');
      final names = isAloo
          ? ['Desi Aloo Anday Bhujia', 'Masala Aloo Anday', 'Tawa Spiced Aloo Anday']
          : ['Desi Anday Pyaz Bhujia', 'Dhaba-Style Anday Pyaz', 'Tawa Masala Egg & Onion'];
      return _withMatchedPhoto(Recipe(
        id: 'offline_gen_${ts}_eggbhujia_$v',
        name: names[v],
        imageUrl: 'assets/images/omelette.jpg',
        description: isAloo
            ? 'Everyday Pakistani Aloo Anday where thinly sliced potatoes are cooked tender first, then folded with soft scrambled eggs.'
            : 'Quick Pakistani Anday Pyaz with sweet golden sautéed onions and fluffy spiced eggs.',
        category: 'Breakfast',
        cuisine: 'Pakistani',
        difficulty: 'Easy',
        dietary: const ['High-Protein', 'Quick', 'Gluten-Free'],
        ingredients: [
          ...userRecipeIngs,
          const RecipeIngredient(name: 'Cooking Oil or Ghee', quantity: '3 tbsp'),
          const RecipeIngredient(name: 'Salt', quantity: '1 tsp'),
          const RecipeIngredient(name: 'Red Chili Flakes or Black Pepper', quantity: '0.75 tsp'),
          const RecipeIngredient(name: 'Cumin Seeds (Jeera)', quantity: '0.5 tsp'),
        ],
        preparationTime: 8,
        cookingTime: 14,
        servings: 3,
        rating: 4.9,
        reviewCount: 'Home Favorite',
        instructions: isAloo
            ? [
                'Peel and cut potatoes into thin, small cubes so they cook quickly. Beat 3 pcs eggs in a bowl with a pinch of salt.',
                'Heat 3 tbsp cooking oil or ghee in a pan, crackle 0.5 tsp cumin seeds, and fry the potatoes (plus onions if selected) with 1 tsp salt and 0.75 tsp chili flakes.',
                'Cover and cook on low-medium heat for 8 to 10 minutes until the potatoes are completely tender.',
                'Pour the beaten eggs evenly over the hot potatoes, wait 20 seconds for them to set slightly, then fold gently into soft curds for 2 minutes. Serve hot with paratha or roti.',
              ]
            : [
                'Thinly slice 2 pcs onions and beat 3 pcs eggs in a bowl with 0.5 tsp salt.',
                'Heat 3 tbsp cooking oil or ghee in a pan, crackle 0.5 tsp cumin seeds, and sauté the sliced onions for 4 to 5 minutes until soft and light golden.',
                'Add 0.75 tsp red chili flakes or black pepper and remaining salt, tossing well for 30 seconds.',
                'Pour in the beaten eggs and gently scramble on medium-low heat for 2 to 3 minutes until fluffy and just set. Serve hot with paratha.',
              ],
      ));
    }

    // 10. SWEETS (Sooji Halwa, Gajar Halwa, Seviyan, Kheer — ZERO chili/turmeric/pepper!)
    if (style == 'sweet') {
      final isSooji = hasIng('sooji') || hasIng('suji') || hasIng('semolina');
      final isGajar = hasIng('gajar') || hasIng('carrot');
      final isSeviyan = hasIng('seviyan') || hasIng('vermicelli');
      final names = [
        isSooji
            ? (hasIng('milk') || hasIng('doodh') ? 'Doodh Wala Sooji ka Halwa' : 'Desi Sooji ka Halwa')
            : isGajar
                ? 'Shahi Gajar ka Halwa'
                : isSeviyan
                    ? 'Creamy Meethi Seviyan'
                    : '$titleList Sweet Dish',
        'Creamy $primary Kheer',
        'Desi Ghee $primary Halwa',
      ];
      return _withMatchedPhoto(Recipe(
        id: 'offline_gen_${ts}_sweet_$v',
        name: names[v],
        imageUrl: 'assets/images/dessert_donut.jpg',
        description: 'Pure sweet $titleList made strictly with your selected ingredients — zero savory spices.',
        category: 'Dessert',
        cuisine: 'Pakistani',
        difficulty: 'Easy',
        dietary: const ['Vegetarian', 'Sweet'],
        ingredients: [
          ...userRecipeIngs,
          if (v != 1 && !hasIng('ghee') && !hasIng('butter')) const RecipeIngredient(name: 'Desi Ghee', quantity: '4 tbsp'),
          if (!hasIng('sugar') && !hasIng('cheeni') && !hasIng('gur') && !hasIng('honey'))
            const RecipeIngredient(name: 'Sugar', quantity: '150 g'),
          if (!hasIng('milk') && !hasIng('doodh') && !hasIng('water'))
            const RecipeIngredient(name: 'Warm Water', quantity: '2.5 cups'),
        ],
        preparationTime: 5,
        cookingTime: isGajar ? 30 : 18,
        servings: 4,
        rating: 4.9,
        reviewCount: 'Sweet Favorite',
        instructions: isGajar
            ? [
                'Wash, peel, and finely grate 500 g carrots (gajar).',
                'Simmer the grated carrots with 2 cups milk in a heavy pot over medium heat for 18 to 20 minutes, stirring occasionally until the milk reduces and thickens.',
                'Add 4 tbsp desi ghee and 150 g sugar, then bhunai on medium heat for 6 to 8 minutes until glossy, fragrant, and moisture evaporates.',
                'Serve warm immediately.',
              ]
            : v == 1
                ? [
                    'Warm 2 cups milk in a heavy pot over medium heat.',
                    'Add 250 g $primary and simmer gently on low heat for 15 minutes, stirring regularly so it thickens smoothly.',
                    'Stir in 150 g sugar and cook 3 more minutes until creamy. Serve warm or chilled.',
                  ]
                : [
                    'Heat 4 tbsp desi ghee in a heavy pot over low-medium heat.',
                    'Add 250 g $primary and roast slowly on low heat for 6 to 8 minutes, stirring continuously until golden and nutty-fragrant.',
                    'Carefully pour in ${hasIng('milk') || hasIng('doodh') ? '2 cups warm milk' : '2.5 cups warm water'} and 150 g sugar while stirring steadily to prevent lumps.',
                    'Cook on low heat for 5 to 7 minutes until the halwa thickens and pulls cleanly away from the pot. Serve warm.',
                  ],
      ));
    }

    // 11. FRESH SALAD (Zero stove, zero oil!)
    if (style == 'salad') {
      final names = ['Fresh $titleList Salad', 'Zesty $primary Kachumber', 'Crisp $titleList Bowl'];
      return _withMatchedPhoto(Recipe(
        id: 'offline_gen_${ts}_salad_$v',
        name: names[v],
        imageUrl: 'assets/images/vegetarian_salad.jpg',
        description: 'Crisp no-cook $titleList ready in 5 minutes — zero oil, zero stove.',
        category: 'Salad',
        cuisine: 'Fresh',
        difficulty: 'Easy',
        dietary: const ['Vegetarian', 'Healthy', 'Gluten-Free', 'No-Cook'],
        ingredients: [
          ...userRecipeIngs,
          const RecipeIngredient(name: 'Salt', quantity: '0.5 tsp'),
          const RecipeIngredient(name: 'Black Pepper or Chaat Masala', quantity: '0.5 tsp'),
        ],
        preparationTime: 6,
        cookingTime: 0,
        servings: 2,
        rating: 4.8,
        reviewCount: 'Fresh',
        instructions: [
          'Wash $titleList thoroughly under cold water and pat dry.',
          'Dice into crisp bite-sized pieces and toss in a bowl with 0.5 tsp salt and 0.5 tsp black pepper or chaat masala.',
          'Serve chilled right away.',
        ],
      ));
    }

    // 12. PASTA & NOODLES (ZERO turmeric!)
    if (style == 'pasta') {
      final names = ['Garlic Butter $titleList', 'Quick Pan $titleList', 'Spiced $titleList'];
      return _withMatchedPhoto(Recipe(
        id: 'offline_gen_${ts}_pasta_$v',
        name: names[v],
        imageUrl: 'assets/images/curry_karahi.jpg',
        description: 'Quick $titleList using strictly your selected ingredients — zero turmeric.',
        category: 'Main Course',
        cuisine: 'International',
        difficulty: 'Easy',
        dietary: const ['Quick'],
        ingredients: [
          ...userRecipeIngs,
          const RecipeIngredient(name: 'Butter or Oil', quantity: '2 tbsp'),
          const RecipeIngredient(name: 'Salt', quantity: '1 tsp'),
          const RecipeIngredient(name: 'Black Pepper', quantity: '0.5 tsp'),
        ],
        preparationTime: 8,
        cookingTime: 15,
        servings: 3,
        rating: 4.8,
        reviewCount: 'Quick',
        instructions: [
          'Boil $primary in salted water until tender, saving 0.5 cup of the cooking water before draining.',
          'Heat 2 tbsp butter or oil in a wide pan and sauté any chopped ingredients from your list for 2 minutes.',
          'Toss in the cooked pasta, 1 tsp salt, 0.5 tsp black pepper, and a splash of cooking water for 2 minutes until glossy.',
          'Serve hot immediately.',
        ],
      ));
    }

    // 13. BREAKFAST (Eggs / Bread — ZERO turmeric!)
    if (style == 'breakfast') {
      final hasEgg = hasIng('egg') || hasIng('anda');
      final names = [hasEgg ? '$titleList Omelette' : 'Toasted $titleList', 'Fluffy Tawa $titleList', 'Golden Butter $primary'];
      return _withMatchedPhoto(Recipe(
        id: 'offline_gen_${ts}_breakfast_$v',
        name: names[v],
        imageUrl: 'assets/images/omelette.jpg',
        description: 'Hot breakfast made strictly from your selected ingredients — zero turmeric.',
        category: 'Breakfast',
        cuisine: 'International',
        difficulty: 'Easy',
        dietary: const ['Quick', 'High-Protein'],
        ingredients: [
          ...userRecipeIngs,
          const RecipeIngredient(name: 'Butter or Oil', quantity: '2 tbsp'),
          const RecipeIngredient(name: 'Salt', quantity: '0.5 tsp'),
          const RecipeIngredient(name: 'Black Pepper', quantity: '0.5 tsp'),
        ],
        preparationTime: 4,
        cookingTime: 7,
        servings: 2,
        rating: 4.8,
        reviewCount: 'Quick',
        instructions: [
          hasEgg
              ? 'Whisk 3 pcs eggs with 0.5 tsp salt, 0.5 tsp black pepper, and any finely chopped ingredients from your list.'
              : 'Prepare $titleList and lightly season with 0.5 tsp salt and 0.5 tsp black pepper.',
          'Heat 2 tbsp butter or oil on a flat tawa or pan over medium heat.',
          hasEgg
              ? 'Pour in the egg mixture and cook 2 to 3 minutes per side until fluffy and golden.'
              : 'Toast both sides on the tawa for 2 to 3 minutes until crisp and golden.',
          'Serve hot right away.',
        ],
      ));
    }

    // 14. DAAL (Fry Daal Mash vs Creamy Tarka Daal Moong/Masoor)
    if (style == 'daal') {
      final isMash = hasIng('mash');
      final names = isMash
          ? ['Dhaba Fry Daal Mash', 'Bhuna Daal Mash Masala', 'Homestyle Tarka Daal Mash']
          : ['Homestyle Tarka $primary', 'Bhuna $titleList', 'Creamy Slow-Simmered $primary'];
      return _withMatchedPhoto(Recipe(
        id: 'offline_gen_${ts}_daal_$v',
        name: names[v],
        imageUrl: 'assets/images/curry_karahi.jpg',
        description: isMash
            ? 'Authentic Pakistani Fry Daal Mash cooked so every grain stays tender yet separate — using strictly your selected ingredients.'
            : 'Comforting Pakistani $titleList simmered soft and finished with aromatic cumin tarka.',
        category: 'Main Course',
        cuisine: 'Pakistani',
        difficulty: 'Easy',
        dietary: const ['Vegetarian', 'High-Protein', 'Gluten-Free'],
        ingredients: [
          ...userRecipeIngs,
          const RecipeIngredient(name: 'Water', quantity: '3 cups'),
          const RecipeIngredient(name: 'Cooking Oil or Ghee', quantity: '3 tbsp'),
          const RecipeIngredient(name: 'Salt', quantity: '1 tsp'),
          const RecipeIngredient(name: 'Red Chili Powder', quantity: '1 tsp'),
          const RecipeIngredient(name: 'Turmeric (Haldi)', quantity: '0.5 tsp'),
          const RecipeIngredient(name: 'Cumin Seeds (Jeera)', quantity: '1 tsp'),
        ],
        preparationTime: 15,
        cookingTime: 25,
        servings: 4,
        rating: 4.9,
        reviewCount: 'Desi Classic',
        instructions: isMash
            ? [
                'Wash 250 g Daal Mash 3 times, soak for 25 minutes, then boil in 3 cups water with 0.5 tsp salt until 85% tender (grains should hold shape and not turn mushy). Drain.',
                'Heat 3 tbsp cooking oil or ghee in a pan, crackle 1 tsp cumin seeds, and fry ${hasIng('onion') || hasIng('pyaz') ? '2 pcs sliced onions' : 'spices'} until golden.',
                '${hasIng('tomato') || hasIng('tamatar') ? 'Add 3 pcs chopped tomatoes, ' : 'Add '}1 tsp red chili powder, 0.5 tsp turmeric, and remaining salt; cook 4 to 5 minutes until oil separates.',
                'Gently fold in the boiled Daal Mash with a splash of water, cover, and steam on low heat for 6 to 8 minutes until rich and glossy. Serve hot with roti.',
              ]
            : [
                'Rinse 250 g $primary 3 times, soak for 20 minutes, and drain.',
                'Simmer in 3 cups water with 1 tsp salt, 1 tsp red chili powder, and 0.5 tsp turmeric for 20–25 minutes until soft and creamy.',
                'Heat 3 tbsp cooking oil or ghee in a pan, crackle 1 tsp cumin seeds, and sauté ${hasIng('onion') || hasIng('pyaz') ? '2 pcs sliced onions' : 'spices'}${hasIng('tomato') || hasIng('tamatar') ? ' and 3 pcs chopped tomatoes' : ''} until golden.',
                'Pour the sizzling tarka over the hot daal, cover 1 minute, and serve with rice or roti.',
              ],
      ));
    }

    // 15. RICE / PULAO / BIRYANI
    if (style == 'rice') {
      final names = ['Fragrant $titleList Pulao', 'Layered $titleList Biryani', 'Tawa $titleList Fried Rice'];
      return _withMatchedPhoto(Recipe(
        id: 'offline_gen_${ts}_rice_$v',
        name: names[v],
        imageUrl: 'assets/images/curry_karahi.jpg',
        description: 'Aromatic $titleList steamed on low-flame dum using strictly your selected ingredients.',
        category: 'Main Course',
        cuisine: 'Pakistani',
        difficulty: 'Medium',
        dietary: const ['Gluten-Free'],
        ingredients: [
          ...userRecipeIngs,
          const RecipeIngredient(name: 'Cooking Oil or Ghee', quantity: '4 tbsp'),
          const RecipeIngredient(name: 'Water', quantity: '3.5 cups'),
          const RecipeIngredient(name: 'Salt', quantity: '1.5 tsp'),
          const RecipeIngredient(name: 'Garam Masala & Cumin', quantity: '1 tbsp'),
        ],
        preparationTime: 20,
        cookingTime: 30,
        servings: 4,
        rating: 4.9,
        reviewCount: 'Desi Classic',
        instructions: [
          'Wash 500 g rice 3 times and soak in water for 25 minutes, then drain.',
          'Heat 4 tbsp cooking oil or ghee in a deep pot, crackle 1 tbsp garam masala & cumin, and sauté your remaining ingredients with 1.5 tsp salt until aromatic and tender.',
          'Pour in 3.5 cups water, bring to a boil, and fold in the drained rice gently.',
          'Cook uncovered until most water evaporates, then cover tightly and steam on the lowest flame (dum) for 12 to 15 minutes. Fluff and serve.',
        ],
      ));
    }

    // 16. MEAT KARAHI / HANDI
    if (style == 'meat') {
      final isWhite = hasIng('cream') || hasIng('malai');
      final hasTom = hasIng('tomato') || hasIng('tamatar');
      final names = isWhite
          ? ['White Malai $titleList Karahi', 'Creamy Pepper $titleList Handi', 'Tawa Garlic $titleList']
          : ['$titleList Karahi', 'Bhuna $titleList Handi', 'Tawa $titleList Masala'];
      return _withMatchedPhoto(Recipe(
        id: 'offline_gen_${ts}_meat_$v',
        name: names[v],
        imageUrl: v == 2 ? 'assets/images/kebab_grill.jpg' : 'assets/images/curry_karahi.jpg',
        description: 'Authentic $titleList made strictly with your selected ingredients and basic home spices — zero unrequested extras.',
        category: 'Main Course',
        cuisine: 'Pakistani',
        difficulty: 'Medium',
        dietary: const ['High-Protein', 'Gluten-Free'],
        ingredients: [
          ...userRecipeIngs,
          const RecipeIngredient(name: 'Cooking Oil or Ghee', quantity: '4 tbsp'),
          const RecipeIngredient(name: 'Salt', quantity: '1.5 tsp'),
          if (isWhite)
            const RecipeIngredient(name: 'Crushed Black Pepper', quantity: '1 tsp')
          else ...[
            const RecipeIngredient(name: 'Red Chili Powder', quantity: '1 tsp'),
            const RecipeIngredient(name: 'Turmeric & Coriander Powder', quantity: '1 tsp'),
          ],
          const RecipeIngredient(name: 'Garam Masala', quantity: '0.5 tsp'),
        ],
        preparationTime: 10,
        cookingTime: 28,
        servings: 4,
        rating: 4.9,
        reviewCount: 'Desi Favorite',
        instructions: isWhite
            ? [
                'Wash and drain 500 g $primary thoroughly.',
                'Heat 4 tbsp cooking oil or ghee in a karahi over high heat and sear the meat for 5 minutes until color changes.',
                'Add 1.5 tsp salt and 1 tsp crushed black pepper, cover, and cook until tender.',
                'Lower the heat, stir in cream gently, simmer 4 minutes until silky, and serve hot.',
              ]
            : [
                'Wash and drain 500 g $primary thoroughly.',
                'Heat 4 tbsp cooking oil or ghee in a karahi over high heat and sear the meat for 5 to 6 minutes until lightly browned.',
                '${hasTom ? 'Add 3 pcs chopped tomatoes, ' : 'Add a splash of water, '}1.5 tsp salt, 1 tsp red chili powder, and 1 tsp turmeric & coriander powder. Cover and cook on medium heat until tender.',
                'Uncover and cook on high heat (bhunai) for 5 minutes until the masala thickens and glossy oil separates.',
                'Sprinkle 0.5 tsp garam masala and serve piping hot with naan or roti.',
              ],
      ));
    }

    // 17. SMART WORLDWIDE VEGETABLE SABZI
    final names = ['Homestyle $titleList Sabzi', 'Masala $titleList Handi', 'Tawa $titleList Bhujia'];
    return _withMatchedPhoto(Recipe(
      id: 'offline_gen_${ts}_sabzi_$v',
      name: names[v],
      imageUrl: 'assets/images/curry_karahi.jpg',
      description: 'Everyday $titleList made strictly with your selected ingredients and home spices.',
      category: 'Main Course',
      cuisine: 'Pakistani',
      difficulty: 'Easy',
      dietary: const ['Vegetarian', 'Vegan', 'Gluten-Free'],
      ingredients: [
        ...userRecipeIngs,
        const RecipeIngredient(name: 'Cooking Oil or Ghee', quantity: '3 tbsp'),
        const RecipeIngredient(name: 'Cumin Seeds (Jeera)', quantity: '1 tsp'),
        const RecipeIngredient(name: 'Salt', quantity: '1 tsp'),
        const RecipeIngredient(name: 'Red Chili Powder', quantity: '0.75 tsp'),
        const RecipeIngredient(name: 'Turmeric (Haldi)', quantity: '0.5 tsp'),
      ],
      preparationTime: 10,
      cookingTime: 20,
      servings: 3,
      rating: 4.8,
      reviewCount: 'Homestyle',
      instructions: [
        _smartVegPrep(lower, titleList),
        'Heat 3 tbsp cooking oil or ghee in a heavy pot over medium heat and crackle 1 tsp cumin seeds for 20 seconds.',
        'Add your prepared $titleList with 1 tsp salt, 0.75 tsp red chili powder, and 0.5 tsp turmeric. Sauté 3 minutes.',
        'Lower the heat, cover tightly, and steam gently for 12 to 15 minutes (stirring halfway) until tender.',
        'Uncover for 2 minutes to evaporate excess moisture and serve hot with chapati.',
      ],
    ));
  }

  /// Strips ugly Markdown stars/hashes and formats headings cleanly.
  static String cleanStylishText(String raw) {
    final lines = raw.replaceAll('\r\n', '\n').split('\n');
    final out = <String>[];
    for (var line in lines) {
      var s = line.trimRight();
      s = s.replaceFirst(RegExp(r'^\s*#{1,6}\s*'), '');
      s = s.replaceFirst(RegExp(r'^\s*[\*\-]\s+'), '• ');
      s = s.replaceAll('**', '').replaceAll('*', '').replaceAll('__', '');
      out.add(s);
    }
    return out.join('\n').replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
  }

  /// Formats any Recipe into clean, star-free AI Chef chat text.
  static String formatRecipeForChat(Recipe r, {bool offlineNote = false}) {
    final buf = StringBuffer();
    buf.writeln(r.name);
    buf.writeln('Prep & Cook Time: ${r.totalTime} minutes (${r.cuisine} • ${r.difficulty})');
    buf.writeln('');
    buf.writeln('Ingredients:');
    for (final ing in r.ingredients) {
      buf.writeln('• ${ing.name} — ${ing.quantity}');
    }
    buf.writeln('');
    buf.writeln('Step-by-Step Instructions:');
    for (var i = 0; i < r.instructions.length; i++) {
      buf.writeln('Step ${i + 1}: ${r.instructions[i]}');
    }
    if (offlineNote) {
      buf.writeln('');
      buf.writeln('Chef Tip:');
      buf.writeln('• Served from Offline Smart Chef (no internet required).');
    }
    return buf.toString().trim();
  }

  static List<String> _extractMentionedIngredients(String text) {
    final q = text.toLowerCase();
    final found = <String>[];
    final known = [
      'chicken', 'beef', 'mutton', 'fish', 'egg', 'potato', 'carrot',
      'tomato', 'onion', 'rice', 'pasta', 'bread', 'peas', 'spinach',
      'okra', 'milk', 'yogurt', 'cheese', 'paneer', 'lentils', 'chickpeas',
      'capsicum', 'cabbage', 'mushroom', 'cauliflower', 'banana', 'mango',
      'oats', 'flour', 'noodles', 'garlic', 'ginger',
    ];
    for (final entry in romanUrduMap.entries) {
      if (RegExp('\\b${entry.key}\\b').hasMatch(q) &&
          !found.any((f) => f.toLowerCase() == entry.value.toLowerCase())) {
        found.add(entry.value);
      }
    }
    for (final k in known) {
      if (RegExp('\\b${k}s?\\b').hasMatch(q) &&
          !found.any((f) => f.toLowerCase() == k)) {
        found.add(k[0].toUpperCase() + k.substring(1));
      }
    }
    return found;
  }

  /// Strict offline AI Chef responder:
  /// 1) Declines non-food questions
  /// 2) Matches exact dish names accurately (e.g. Daal Mash -> Daal Mash, never Karahi)
  /// 3) Handles English & Roman Urdu ingredient combos with 0 outside items
  static String offlineReply(
    String userText,
    List<Recipe> catalog,
    List<String> fridgeIngredients,
    Recipe? activeRecipe,
  ) {
    if (!isFoodRelated(userText, catalog)) {
      return 'AI Chef Guardrail\n\n'
          'I only assist with food, drinks, ingredients, and cooking recipes. Please ask me about a dish or what you have in your fridge!';
    }

    final q = userText.toLowerCase().trim();
    final normQ = q.replaceAll('dal ', 'daal ').replaceAll(RegExp(r'[^a-z0-9 ]'), ' ');

    // 1. Exact dish name containment match (longest name wins so "Daal Mash" beats "Daal")
    final sortedCatalog = List<Recipe>.from(catalog)
      ..sort((a, b) => b.name.length.compareTo(a.name.length));
    for (final r in sortedCatalog) {
      final rn = r.name.toLowerCase().replaceAll('dal ', 'daal ');
      if (normQ.contains(rn)) {
        return formatRecipeForChat(r, offlineNote: true);
      }
    }

    // 2. Strict multi-word title match (requires ALL significant dish words or >= 60% title overlap)
    final stop = {
      'how', 'to', 'make', 'cook', 'recipe', 'for', 'with', 'the', 'can',
      'you', 'give', 'tell', 'about', 'want', 'what', 'dish', 'please',
      'and', 'have', 'only', 'my', 'fridge', 'from', 'some', 'need', 'idea',
      'kaise', 'banay', 'banayein', 'banao', 'batao', 'kya', 'hai', 'hain',
      'mere', 'paas', 'aur', 'sirf', 'se', 'ki', 'ka', 'mein', 'ho',
    };
    final queryWords = normQ
        .split(RegExp(r'\s+'))
        .where((w) => w.length > 2 && !stop.contains(w))
        .toSet();

    if (queryWords.isNotEmpty) {
      Recipe? best;
      double bestScore = 0;
      for (final r in catalog) {
        final titleWords = r.name
            .toLowerCase()
            .replaceAll('dal ', 'daal ')
            .replaceAll(RegExp(r'[^a-z0-9 ]'), ' ')
            .split(RegExp(r'\s+'))
            .where((w) => w.length > 2)
            .toSet();
        if (titleWords.isEmpty) continue;
        final overlap = queryWords.intersection(titleWords).length;
        if (overlap == 0) continue;
        final score = overlap / titleWords.length + (overlap * 0.25);
        if (overlap == titleWords.length || (overlap >= 2 && score > bestScore)) {
          bestScore = score;
          best = r;
        }
      }
      if (best != null && bestScore >= 0.85) {
        return formatRecipeForChat(best, offlineNote: true);
      }
    }

    // 3. Extract mentioned ingredients (English or Roman Urdu) and build exact-ingredient recipe
    final mentioned = _extractMentionedIngredients(userText);
    if (mentioned.isNotEmpty) {
      final custom = buildExactFridgeRecipe(mentioned);
      return formatRecipeForChat(custom, offlineNote: true);
    }

    if (q.contains('fridge') && fridgeIngredients.isNotEmpty) {
      final custom = buildExactFridgeRecipe(fridgeIngredients);
      return formatRecipeForChat(custom, offlineNote: true);
    }

    if (activeRecipe != null) {
      return formatRecipeForChat(activeRecipe, offlineNote: true);
    }

    return 'Offline Smart Chef\n\n'
        'I did not find an exact match for "$userText" offline. Try typing a dish name (like Daal Mash, Aloo Matar, Chicken Karahi, or Creamy Pasta) or list the exact ingredients you have (like "carrot and egg" or "chicken aur bread").';
  }
}






