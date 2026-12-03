import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../services/app_services.dart';
import '../widgets/recipe_card.dart';
import 'ai_chef_screen.dart';
import 'history_screen.dart';
import 'main_shell.dart';
import 'recipe_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _ingredientCtrl = TextEditingController();
  final _searchCtrl = TextEditingController();

  static const _quickSuggestions = [
    'Chicken',
    'Egg',
    'Potato',
    'Tomato',
    'Onion',
    'Rice',
    'Garlic',
    'Pasta',
    'Paneer',
    'Spinach',
    'Yogurt',
    'Cheese',
  ];

  @override
  void dispose() {
    _ingredientCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) return 'Good Morning';
    if (hour >= 12 && hour < 17) return 'Good Afternoon';
    if (hour >= 17 && hour < 21) return 'Good Evening';
    return 'Good Night';
  }

  ImageProvider? _resolveAvatar(String? photo) {
    if (photo == null || photo.isEmpty) return null;
    if (kIsWeb || photo.startsWith('http') || photo.startsWith('blob:')) {
      return NetworkImage(photo);
    }
    return FileImage(File(photo));
  }

  void _openFridgeSheet(BuildContext context, AppServices app) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, _) {
            final currentApp = ctx.watch<AppServices>();
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                4,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Ingredients in Your Fridge (${currentApp.ingredients.length})',
                        style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      if (currentApp.ingredients.isNotEmpty)
                        TextButton(
                          onPressed: currentApp.clearIngredients,
                          child: const Text('Clear all'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _ingredientCtrl,
                          onSubmitted: (v) {
                            currentApp.addIngredient(v);
                            _ingredientCtrl.clear();
                          },
                          decoration: const InputDecoration(
                            hintText: 'Add ingredient (e.g. chicken, tomato)',
                            prefixIcon: Icon(Icons.add_circle_outline),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: () {
                          currentApp.addIngredient(_ingredientCtrl.text);
                          _ingredientCtrl.clear();
                        },
                        child: const Text('Add'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (currentApp.ingredients.isEmpty)
                    const Text(
                      'No ingredients added yet. Tap quick suggestions below:',
                      style: TextStyle(color: AppColors.textMuted),
                    )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: currentApp.ingredients
                          .map(
                            (item) => InputChip(
                              label: Text(item),
                              backgroundColor: AppColors.mintSoft,
                              deleteIconColor: AppColors.darkGreen,
                              onDeleted: () =>
                                  currentApp.removeIngredient(item),
                            ),
                          )
                          .toList(),
                    ),
                  const SizedBox(height: 14),
                  const Text(
                    'Quick Add',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _quickSuggestions
                        .map(
                          (item) => ActionChip(
                            label: Text('+ $item'),
                            onPressed: () => currentApp.addIngredient(item),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppServices>();
    final firstName = app.displayName.trim().isEmpty
        ? 'Ayesha'
        : app.displayName.trim().split(' ').first;
    final recs = app.recommendations;
    final avatar = _resolveAvatar(app.photoUrl);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_greeting()},\n$firstName! 👋',
                        style:
                            Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  height: 1.18,
                                ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Notifications',
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          app.ingredients.isEmpty
                              ? 'Add ingredients to get personalized recipe matches!'
                              : '${recs.length} recipes match the ${app.ingredients.length} ingredients in your fridge.',
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.notifications_none_rounded, size: 26),
                ),
                const SizedBox(width: 4),
                GestureDetector(
                  onTap: () => MainShell.of(context)?.switchTab(3),
                  child: CircleAvatar(
                    radius: 21,
                    backgroundColor: AppColors.mintSoft,
                    backgroundImage: avatar,
                    child: avatar == null
                        ? const Icon(Icons.person_rounded,
                            color: AppColors.primaryGreen)
                        : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            TextField(
              controller: _searchCtrl,
              readOnly: true,
              onTap: () => MainShell.of(context)?.switchTab(1),
              decoration: InputDecoration(
                hintText: 'Search recipes...',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 16),

            InkWell(
              onTap: () => _openFridgeSheet(context, app),
              borderRadius: BorderRadius.circular(22),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF288E50), Color(0xFF1A6B3A)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryGreen.withValues(alpha: 0.25),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.kitchen_rounded,
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${app.ingredients.length}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              height: 1.0,
                            ),
                          ),
                          const SizedBox(height: 3),
                          const Text(
                            'Ingredients in your fridge',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      color: Colors.white,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Colors.white12
                      : AppColors.borderLight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _ingredientCtrl,
                          onSubmitted: (v) {
                            app.addIngredient(v);
                            _ingredientCtrl.clear();
                          },
                          decoration: const InputDecoration(
                            hintText: 'Type ingredients (e.g. egg, tomato)...',
                            prefixIcon:
                                Icon(Icons.restaurant_menu_rounded, size: 20),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: () {
                          app.addIngredient(_ingredientCtrl.text);
                          _ingredientCtrl.clear();
                        },
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 13),
                        ),
                        child: const Text('Add'),
                      ),
                    ],
                  ),
                  if (app.ingredients.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: app.ingredients
                          .map(
                            (e) => InputChip(
                              label:
                                  Text(e, style: const TextStyle(fontSize: 12)),
                              visualDensity: VisualDensity.compact,
                              backgroundColor: AppColors.mintSoft,
                              labelStyle:
                                  const TextStyle(color: AppColors.darkGreen),
                              deleteIconColor: AppColors.darkGreen,
                              onDeleted: () => app.removeIngredient(e),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),

            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.55,
              children: [
                _QuickActionTile(
                  title: 'Surprise Me',
                  icon: Icons.casino_rounded,
                  bgColor: AppColors.tileSurprise,
                  iconColor: AppColors.primaryGreen,
                  onTap: () {
                    final pool = recs.isNotEmpty ? recs : app.recipes;
                    if (pool.isEmpty) return;
                    final r = pool[Random().nextInt(pool.length)];
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => RecipeDetailScreen(recipe: r),
                      ),
                    );
                  },
                ),
                _QuickActionTile(
                  title: 'Ask AI Chef',
                  icon: Icons.smart_toy_rounded,
                  bgColor: AppColors.tileAiChef,
                  iconColor: const Color(0xFF1B7F5C),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AiChefScreen()),
                  ),
                ),
                _QuickActionTile(
                  title: 'My Favorites',
                  icon: Icons.favorite_rounded,
                  bgColor: AppColors.tileFavorites,
                  iconColor: AppColors.heartRed,
                  onTap: () => MainShell.of(context)?.switchTab(2),
                ),
                _QuickActionTile(
                  title: 'Recipe History',
                  icon: Icons.history_rounded,
                  bgColor: AppColors.tileHistory,
                  iconColor: const Color(0xFFC58A17),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const HistoryScreen()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  app.ingredients.isEmpty
                      ? 'Recommended Recipes'
                      : 'Recipes You Can Make (${recs.length})',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                TextButton(
                  onPressed: () => MainShell.of(context)?.switchTab(1),
                  child: const Text('See All →'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (recs.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 28),
                child: Center(
                  child: Text(
                    'No exact matches yet. Try adding a main ingredient like Rice, Chicken, Pasta, or Egg.',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            else
              ...recs.take(10).map(
                    (r) => Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: RecipeCard(
                        recipe: r,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => RecipeDetailScreen(recipe: r),
                          ),
                        ),
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color bgColor;
  final Color iconColor;
  final VoidCallback onTap;

  const _QuickActionTile({
    required this.title,
    required this.icon,
    required this.bgColor,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: isDark ? AppColors.cardDark : bgColor,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: iconColor, size: 28),
              const SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
