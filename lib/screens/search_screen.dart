import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../models/recipe.dart';
import '../services/app_services.dart';
import '../widgets/recipe_card.dart';
import '../widgets/recipe_image.dart';
import 'categories_screen.dart';
import 'recipe_detail_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  String _selectedCategory = 'All';

  static const _popularTags = [
    'Pasta',
    'Chicken',
    'Healthy',
    'Quick',
    'Biryani',
    'Karahi',
    'Egg',
  ];

  static const _filterChips = [
    'All',
    'Breakfast',
    'Main Course',
    'Snack',
    'Salad',
    'Healthy',
    'Dessert',
    'Quick',
    'Vegetarian',
    'Pakistani',
    'Indian',
    'Asian',
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  bool _matchesCategory(Recipe r) {
    switch (_selectedCategory) {
      case 'All':
        return true;
      case 'Quick':
        return r.totalTime <= 30;
      case 'Healthy':
        return r.category == 'Healthy' ||
            r.category == 'Salad' ||
            r.dietary.any((d) => d.toLowerCase().contains('healthy'));
      case 'Vegetarian':
        return r.dietary.any((d) => d.toLowerCase().contains('vegetarian'));
      case 'Breakfast':
        return r.category == 'Breakfast';
      case 'Main Course':
        return r.category == 'Main Course';
      case 'Snack':
        return r.category == 'Snack';
      case 'Salad':
        return r.category == 'Salad';
      case 'Dessert':
        return r.category == 'Dessert';
      case 'Pakistani':
        return r.cuisine.toLowerCase() == 'pakistani';
      case 'Indian':
        return r.cuisine.toLowerCase() == 'indian';
      case 'Asian':
        return ['asian', 'chinese', 'japanese', 'korean', 'thai']
            .contains(r.cuisine.toLowerCase());
      default:
        return true;
    }
  }

  bool _matchesQuery(Recipe r, String q) {
    if (q.isEmpty) return true;
    if (q == 'quick') return r.totalTime <= 30;
    if (q == 'healthy') {
      return r.category == 'Healthy' ||
          r.category == 'Salad' ||
          r.dietary.any((d) => d.toLowerCase().contains('healthy')) ||
          r.name.toLowerCase().contains('healthy');
    }
    return r.name.toLowerCase().contains(q) ||
        r.cuisine.toLowerCase().contains(q) ||
        r.category.toLowerCase().contains(q) ||
        r.description.toLowerCase().contains(q) ||
        r.dietary.any((d) => d.toLowerCase().contains(q)) ||
        r.ingredients.any((i) => i.name.toLowerCase().contains(q));
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppServices>();
    final q = _query.trim().toLowerCase();

    final filtered = app.recipes
        .where((r) => _matchesQuery(r, q) && _matchesCategory(r))
        .toList();

    final previewCats = kRecipeCategories.take(5).toList();

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _searchCtrl,
                      onChanged: (v) => setState(() => _query = v),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search_rounded),
                        hintText: 'Search recipes or ingredients...',
                        suffixIcon: _query.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.close_rounded),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(() => _query = '');
                                },
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Popular Searches',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: _popularTags.map((tag) {
                          final active =
                              _query.toLowerCase() == tag.toLowerCase();
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ActionChip(
                              label: Text(tag),
                              backgroundColor: active
                                  ? AppColors.primaryGreen
                                  : AppColors.mintSoft,
                              labelStyle: TextStyle(
                                color: active
                                    ? Colors.white
                                    : AppColors.darkGreen,
                                fontWeight: FontWeight.w600,
                                fontSize: 12.5,
                              ),
                              side: BorderSide.none,
                              onPressed: () {
                                setState(() {
                                  if (active) {
                                    _query = '';
                                    _searchCtrl.clear();
                                  } else {
                                    _selectedCategory = 'All';
                                    _query = tag;
                                    _searchCtrl.text = tag;
                                  }
                                });
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Categories',
                          style:
                              Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                        ),
                        Text(
                          'Filter: $_selectedCategory',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.primaryGreen,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: _filterChips.map((f) {
                          final active = _selectedCategory == f;
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              label: Text(
                                f,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: active
                                      ? Colors.white
                                      : AppColors.darkGreen,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              selected: active,
                              selectedColor: AppColors.primaryGreen,
                              backgroundColor: AppColors.mintSoft,
                              side: BorderSide.none,
                              showCheckmark: false,
                              onSelected: (_) =>
                                  setState(() => _selectedCategory = f),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: 6,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 0.92,
                      ),
                      itemBuilder: (context, index) {
                        if (index == 5) {
                          return InkWell(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => CategoriesScreen(
                                    onSelectCategory: (cat) {
                                      setState(() {
                                        _selectedCategory = cat;
                                        _query = '';
                                        _searchCtrl.clear();
                                      });
                                    },
                                  ),
                                ),
                              );
                            },
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              decoration: BoxDecoration(
                                color: Theme.of(context).cardColor,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? Colors.white12
                                      : AppColors.borderLight,
                                ),
                              ),
                              child: const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.more_horiz_rounded, size: 30),
                                  SizedBox(height: 4),
                                  Text(
                                    'More ⌄',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }
                        final cat = previewCats[index];
                        final selected = _selectedCategory == cat.filterKey;
                        return InkWell(
                          onTap: () => setState(() {
                            _selectedCategory = cat.filterKey;
                            _query = '';
                            _searchCtrl.clear();
                          }),
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: selected
                                    ? AppColors.primaryGreen
                                    : Colors.transparent,
                                width: 2,
                              ),
                            ),
                            child: Column(
                              children: [
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(14),
                                    child: RecipeImage(
                                      url: cat.imageUrl,
                                      width: double.infinity,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  cat.filterKey == 'Vegetarian'
                                      ? 'Veggie'
                                      : cat.filterKey == 'Dessert'
                                          ? 'Desserts'
                                          : cat.filterKey,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: selected
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    color: selected
                                        ? AppColors.primaryGreen
                                        : null,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Top Recipes',
                          style:
                              Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                        ),
                        Text(
                          '${filtered.length} recipes',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
            ),
            if (filtered.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'No recipes found for your search. Try another ingredient or category.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                sliver: SliverGrid(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final r = filtered[index];
                      return RecipeCard(
                        recipe: r,
                        compact: true,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => RecipeDetailScreen(recipe: r),
                          ),
                        ),
                      );
                    },
                    childCount: filtered.length,
                  ),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.68,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
