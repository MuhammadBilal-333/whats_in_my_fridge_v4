import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../models/recipe.dart';
import '../services/app_services.dart';
import '../services/offline_chef.dart';
import '../widgets/recipe_image.dart';
import 'ai_chef_screen.dart';

class RecipeDetailScreen extends StatefulWidget {
  final Recipe recipe;

  const RecipeDetailScreen({super.key, required this.recipe});

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  int _selectedTab = 0; // 0 = Ingredients, 1 = Instructions
  final Set<int> _checkedIngredients = {};
  final Map<int, String> _customQuantities = {};
  bool _historyRecorded = false;
  double _scale = 1.0;

  static const List<String> _allUnits = ['g', 'kg', 'tbsp', 'tsp', 'cup', 'ml', 'L', 'pcs'];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_historyRecorded) {
      _historyRecorded = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          final app = context.read<AppServices>();
          OfflineChef.registerCatalog(app.recipes);
          app.addHistory(widget.recipe);
        }
      });
    }
  }

  void _changeScale(double delta) {
    setState(() {
      final next = ((_scale + delta) * 2).round() / 2.0;
      _scale = next.clamp(0.5, 8.0);
      _customQuantities.clear();
    });
  }

  String _formatNumber(double value) {
    if ((value - value.roundToDouble()).abs() < 0.05) {
      return value.round().toString();
    }
    final s = value.toStringAsFixed(2);
    return s.replaceAll(RegExp(r'\.?0+$'), '');
  }

  double? _parseNum(String raw) {
    final s = raw.trim();
    if (s.contains('/')) {
      final parts = s.split('/');
      if (parts.length == 2) {
        final a = double.tryParse(parts[0].trim());
        final b = double.tryParse(parts[1].trim());
        if (a != null && b != null && b != 0) return a / b;
      }
    }
    return double.tryParse(s);
  }

  /// Replaces vague "As needed" / "To taste" with realistic editable default units.
  String _smartDefaultQuantity(RecipeIngredient ing) {
    final q = ing.quantity.trim();
    final ql = q.toLowerCase();
    final vague = q.isEmpty ||
        ql.contains('as needed') ||
        ql.contains('as required') ||
        ql.contains('to taste') ||
        ql.contains('as available') ||
        ql.contains('recommended');
    if (!vague) return q;

    final n = ing.name.toLowerCase();
    if (n.contains('salt') || n.contains('pepper') || n.contains('chili') ||
        n.contains('chilli') || n.contains('turmeric') || n.contains('haldi') ||
        n.contains('cumin') || n.contains('jeera') || n.contains('masala') ||
        n.contains('spice') || n.contains('cardamom') || n.contains('elaichi') ||
        n.contains('powder') || n.contains('oregano')) {
      return '1 tsp';
    }
    if (n.contains('oil') || n.contains('ghee') || n.contains('butter') ||
        n.contains('sauce') || n.contains('honey') || n.contains('vinegar') ||
        n.contains('paste') || n.contains('sugar')) {
      return '2 tbsp';
    }
    if (n.contains('water') || n.contains('milk') || n.contains('yogurt') ||
        n.contains('cream') || n.contains('broth') || n.contains('stock') ||
        n.contains('juice')) {
      return '1 cup';
    }
    if (n.contains('egg') || n.contains('bread') || n.contains('onion') ||
        n.contains('tomato') || n.contains('lemon') || n.contains('clove') ||
        n.contains('garlic') || n.contains('slice')) {
      return '2 pcs';
    }
    return '500 g';
  }

  String _formatWithUnit(double val, String unit) {
    final u = unit.toLowerCase();
    if ((u == 'g' || u == 'gm' || u == 'grams' || u == 'gram') && val >= 1000) {
      return '${_formatNumber(val / 1000.0)} kg';
    }
    if (u == 'ml' && val >= 1000) {
      return '${_formatNumber(val / 1000.0)} L';
    }
    return '${_formatNumber(val)} $unit';
  }

  String _scaleQuantity(String qty, double scale) {
    if ((scale - 1.0).abs() < 0.001) return qty;
    final unitRegex = RegExp(
      r'(\d+(?:\.\d+)?|\d+\s*/\s*\d+)\s*(kg|g|gm|grams|gram|tbsp|tsp|cups|cup|ml|l|liter|liters|pcs|pieces|piece|cloves|clove|slices|slice|pods|pod|leaves|large|medium|small|oz|lb)\b',
      caseSensitive: false,
    );
    var replaced = false;
    final out = qty.replaceAllMapped(unitRegex, (m) {
      final numVal = _parseNum(m.group(1)!);
      final unit = m.group(2)!;
      if (numVal == null) return m.group(0)!;
      replaced = true;
      return _formatWithUnit(numVal * scale, unit);
    });
    if (replaced) return out;

    final plainNum = RegExp(r'^(\d+(?:\.\d+)?|\d+\s*/\s*\d+)(.*)$');
    final m = plainNum.firstMatch(qty.trim());
    if (m != null) {
      final numVal = _parseNum(m.group(1)!);
      if (numVal != null) {
        return '${_formatNumber(numVal * scale)}${m.group(2)!}';
      }
    }
    return qty;
  }

  String _scaleInstruction(String step, double scale) {
    if ((scale - 1.0).abs() < 0.001) return step;
    final unitRegex = RegExp(
      r'(\d+(?:\.\d+)?|\d+\s*/\s*\d+)\s*(kg|g|gm|grams|gram|tbsp|tsp|cups|cup|ml|l|liter|liters|pcs|pieces|piece|cloves|clove|slices|slice|pods|pod|leaves|large|medium|small|oz|lb)\b',
      caseSensitive: false,
    );
    return step.replaceAllMapped(unitRegex, (m) {
      final numVal = _parseNum(m.group(1)!);
      final unit = m.group(2)!;
      if (numVal == null) return m.group(0)!;
      return _formatWithUnit(numVal * scale, unit);
    });
  }

  (double, String) _extractAmountAndUnit(String qty) {
    final unitRegex = RegExp(
      r'(\d+(?:\.\d+)?|\d+\s*/\s*\d+)\s*(kg|g|gm|grams|gram|tbsp|tsp|cups|cup|ml|l|pcs|pieces|cloves|slices|pods)?',
      caseSensitive: false,
    );
    final m = unitRegex.firstMatch(qty);
    double amt = 1.0;
    String unit = 'g';
    if (m != null) {
      amt = _parseNum(m.group(1)!) ?? 1.0;
      final rawU = (m.group(2) ?? '').toLowerCase();
      if (rawU == 'kg') {
        unit = 'kg';
      } else if (rawU == 'g' || rawU == 'gm' || rawU == 'gram' || rawU == 'grams') {
        unit = 'g';
      } else if (rawU == 'tbsp') {
        unit = 'tbsp';
      } else if (rawU == 'tsp') {
        unit = 'tsp';
      } else if (rawU == 'cup' || rawU == 'cups') {
        unit = 'cup';
      } else if (rawU == 'ml') {
        unit = 'ml';
      } else if (rawU == 'l') {
        unit = 'L';
      } else if (rawU.isNotEmpty) {
        unit = 'pcs';
      }
    }
    return (amt, unit);
  }

  Future<void> _openIngredientUnitEditor(int index, RecipeIngredient ing, String currentQty) async {
    final parsed = _extractAmountAndUnit(currentQty);
    double amount = parsed.$1;
    String selectedUnit = parsed.$2;

    double stepForUnit(String u) {
      if (u == 'g' || u == 'ml') return 50;
      if (u == 'kg' || u == 'L' || u == 'cup') return 0.5;
      if (u == 'tbsp' || u == 'tsp') return 0.5;
      return 1;
    }

    await showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final step = stepForUnit(selectedUnit);
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Customize ${ing.name}',
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Set your exact quantity in kg, g, tbsp, tsp, cup, ml, or pcs.',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton.filledTonal(
                        onPressed: () {
                          setModalState(() {
                            amount = (amount - step).clamp(step, 5000);
                          });
                        },
                        icon: const Icon(Icons.remove_rounded),
                      ),
                      const SizedBox(width: 18),
                      Text(
                        '${_formatNumber(amount)} $selectedUnit',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryGreen,
                        ),
                      ),
                      const SizedBox(width: 18),
                      IconButton.filledTonal(
                        onPressed: () {
                          setModalState(() {
                            amount = (amount + step).clamp(step, 5000);
                          });
                        },
                        icon: const Icon(Icons.add_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _allUnits.map((u) {
                      final active = selectedUnit == u;
                      return ChoiceChip(
                        label: Text(u),
                        selected: active,
                        selectedColor: AppColors.primaryGreen,
                        labelStyle: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: active ? Colors.white : null,
                        ),
                        onSelected: (_) {
                          setModalState(() {
                            if (selectedUnit == 'g' && u == 'kg') {
                              amount = (amount / 1000.0).clamp(0.25, 20);
                            } else if (selectedUnit == 'kg' && u == 'g') {
                              amount = (amount * 1000.0).clamp(50, 5000);
                            } else if (selectedUnit == 'tsp' && u == 'tbsp') {
                              amount = (amount / 3.0).clamp(0.5, 50);
                            } else if (selectedUnit == 'tbsp' && u == 'tsp') {
                              amount = (amount * 3.0).clamp(0.5, 50);
                            }
                            selectedUnit = u;
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            setState(() {
                              _customQuantities[index] = '${_formatNumber(amount)} $selectedUnit';
                            });
                            Navigator.pop(ctx);
                          },
                          child: const Text('Update This Only'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          onPressed: () {
                            final baseParsed = _extractAmountAndUnit(_smartDefaultQuantity(ing));
                            double baseVal = baseParsed.$1;
                            double newVal = amount;
                            if (baseParsed.$2 == 'g' && selectedUnit == 'kg') newVal *= 1000;
                            if (baseParsed.$2 == 'kg' && selectedUnit == 'g') newVal /= 1000;
                            if (baseVal > 0) {
                              final ratio = (newVal / baseVal).clamp(0.5, 8.0);
                              setState(() {
                                _scale = (ratio * 2).round() / 2.0;
                                _customQuantities.clear();
                                _customQuantities[index] = '${_formatNumber(amount)} $selectedUnit';
                              });
                            }
                            Navigator.pop(ctx);
                          },
                          child: const Text('Scale All Recipe'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Recipe _buildScaledRecipe(Recipe base, String resolvedImage) {
    final scaledIngredients = List.generate(base.ingredients.length, (i) {
      final ing = base.ingredients[i];
      final defaultQty = _smartDefaultQuantity(ing);
      final finalQty = _customQuantities[i] ?? _scaleQuantity(defaultQty, _scale);
      return RecipeIngredient(name: ing.name, quantity: finalQty);
    });

    return Recipe(
      id: base.id,
      name: base.name,
      imageUrl: resolvedImage,
      description: base.description,
      category: base.category,
      cuisine: base.cuisine,
      difficulty: base.difficulty,
      dietary: base.dietary,
      ingredients: scaledIngredients,
      preparationTime: base.preparationTime,
      cookingTime: base.cookingTime,
      servings: (base.servings * _scale).round().clamp(1, 50),
      rating: base.rating,
      reviewCount: base.reviewCount,
      instructions: base.instructions
          .map((step) => _scaleInstruction(step, _scale))
          .toList(),
    );
  }

  String _ingredientEmoji(String name) {
    final n = name.toLowerCase();
    if (n.contains('orange') || n.contains('lemon') || n.contains('mango') || n.contains('fruit')) return '🍊';
    if (n.contains('saag') || n.contains('palak') || n.contains('spinach') || n.contains('mint')) return '🥬';
    if (n.contains('pasta') || n.contains('noodle')) return '🍝';
    if (n.contains('cream') || n.contains('milk') || n.contains('yogurt')) return '🥛';
    if (n.contains('garlic') || n.contains('onion')) return '🧄';
    if (n.contains('cheese') || n.contains('paneer')) return '🧀';
    if (n.contains('chicken') || n.contains('meat') || n.contains('beef') || n.contains('mutton')) return '🍗';
    if (n.contains('egg')) return '🥚';
    if (n.contains('tomato')) return '🍅';
    if (n.contains('potato') || n.contains('aloo')) return '🥔';
    if (n.contains('rice')) return '🍚';
    if (n.contains('chili') || n.contains('pepper') || n.contains('spice') || n.contains('masala')) return '🌶️';
    if (n.contains('oil') || n.contains('butter') || n.contains('ghee')) return '🧈';
    if (n.contains('water') || n.contains('ice')) return '💧';
    if (n.contains('sugar') || n.contains('honey') || n.contains('gur')) return '🍯';
    return '🥗';
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppServices>();
    final baseRecipe = widget.recipe;
    final resolvedImage = OfflineChef.resolveBestOfflineImage(baseRecipe, app.recipes);
    final scaledRecipe = _buildScaledRecipe(baseRecipe, resolvedImage);
    final isFav = app.isFavorite(baseRecipe);
    final match = app.match(baseRecipe);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 270,
            pinned: true,
            leading: Padding(
              padding: const EdgeInsets.all(8),
              child: CircleAvatar(
                backgroundColor: Colors.white.withValues(alpha: 0.9),
                child: IconButton(
                  icon: const Icon(Icons.arrow_back_rounded, color: Colors.black87),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: CircleAvatar(
                  backgroundColor: Colors.white.withValues(alpha: 0.9),
                  child: IconButton(
                    icon: Icon(
                      isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                      color: isFav ? AppColors.heartRed : Colors.black87,
                    ),
                    onPressed: () => app.toggleFavorite(baseRecipe),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 8, 12, 8),
                child: CircleAvatar(
                  backgroundColor: Colors.white.withValues(alpha: 0.9),
                  child: IconButton(
                    icon: const Icon(Icons.share_outlined, color: Colors.black87),
                    onPressed: () {
                      final summary =
                          '${scaledRecipe.name} (${scaledRecipe.totalTime} min • ${scaledRecipe.servings} servings)\n'
                          'Ingredients: ${scaledRecipe.ingredients.map((e) => '${e.name} (${e.quantity})').join(', ')}';
                      Clipboard.setData(ClipboardData(text: summary));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Recipe summary copied to clipboard!')),
                      );
                    },
                  ),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: RecipeImage(url: resolvedImage),
            ),
          ),
          SliverToBoxAdapter(
            child: Container(
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
              ),
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          scaledRecipe.name,
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppColors.mintSoft,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          scaledRecipe.cuisine,
                          style: const TextStyle(
                            color: AppColors.darkGreen,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.schedule_rounded, size: 16, color: AppColors.textMuted),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          '${scaledRecipe.totalTime} min • ${scaledRecipe.difficulty} • ${scaledRecipe.servings} servings',
                          style: const TextStyle(color: AppColors.textMuted, fontSize: 13.5),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.star_rounded, size: 18, color: AppColors.starAmber),
                      const SizedBox(width: 4),
                      Text(
                        '${scaledRecipe.rating} (${scaledRecipe.reviewCount})',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    scaledRecipe.description,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.45),
                  ),
                  if (app.ingredients.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.cardDark : AppColors.mintSoft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle_rounded,
                              color: AppColors.primaryGreen, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '${match.percent.round()}% fridge match'
                              '${match.missingNames.isEmpty ? ' — you have everything!' : ' • Missing: ${match.missingNames.join(', ')}'}',
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),

                  // Dynamic Quantity / Batch Auto-Scaler Bar
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isDark ? Colors.white12 : AppColors.borderLight,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.scale_rounded,
                                size: 18, color: AppColors.primaryGreen),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Batch Quantity (${_formatNumber(_scale)}x • ${scaledRecipe.servings} servings)',
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                              ),
                            ),
                            _MiniScaleBtn(
                              icon: Icons.remove_rounded,
                              onTap: () => _changeScale(-0.5),
                            ),
                            const SizedBox(width: 6),
                            _MiniScaleBtn(
                              icon: Icons.add_rounded,
                              onTap: () => _changeScale(0.5),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [0.5, 1.0, 2.0, 3.0, 4.0].map((val) {
                            final active = (_scale - val).abs() < 0.01;
                            return ChoiceChip(
                              label: Text('${_formatNumber(val)}x'),
                              selected: active,
                              onSelected: (_) => setState(() {
                                _scale = val;
                                _customQuantities.clear();
                              }),
                              visualDensity: VisualDensity.compact,
                              selectedColor: AppColors.primaryGreen,
                              labelStyle: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: active ? Colors.white : null,
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  Row(
                    children: [
                      Expanded(
                        child: _DetailTab(
                          label: 'Ingredients',
                          selected: _selectedTab == 0,
                          onTap: () => setState(() => _selectedTab = 0),
                        ),
                      ),
                      Expanded(
                        child: _DetailTab(
                          label: 'Instructions',
                          selected: _selectedTab == 1,
                          onTap: () => setState(() => _selectedTab = 1),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  if (_selectedTab == 0)
                    ...List.generate(scaledRecipe.ingredients.length, (i) {
                      final ing = scaledRecipe.ingredients[i];
                      final checked = _checkedIngredients.contains(i);
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isDark ? Colors.white12 : AppColors.borderLight,
                          ),
                        ),
                        child: Row(
                          children: [
                            InkWell(
                              onTap: () {
                                setState(() {
                                  if (checked) {
                                    _checkedIngredients.remove(i);
                                  } else {
                                    _checkedIngredients.add(i);
                                  }
                                });
                              },
                              child: Text(_ingredientEmoji(ing.name),
                                  style: const TextStyle(fontSize: 18)),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: InkWell(
                                onTap: () {
                                  setState(() {
                                    if (checked) {
                                      _checkedIngredients.remove(i);
                                    } else {
                                      _checkedIngredients.add(i);
                                    }
                                  });
                                },
                                child: Text(
                                  ing.name,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    decoration: checked ? TextDecoration.lineThrough : null,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            _MiniScaleBtn(
                              icon: Icons.remove_rounded,
                              onTap: () => _changeScale(-0.5),
                            ),
                            const SizedBox(width: 5),
                            InkWell(
                              onTap: () => _openIngredientUnitEditor(i, baseRecipe.ingredients[i], ing.quantity),
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                                decoration: BoxDecoration(
                                  color: AppColors.mintSoft,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      ing.quantity,
                                      style: const TextStyle(
                                        color: AppColors.darkGreen,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                    const Icon(Icons.arrow_drop_down_rounded, size: 16, color: AppColors.darkGreen),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 5),
                            _MiniScaleBtn(
                              icon: Icons.add_rounded,
                              onTap: () => _changeScale(0.5),
                            ),
                          ],
                        ),
                      );
                    })
                  else
                    ...List.generate(scaledRecipe.instructions.length, (i) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardColor,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isDark ? Colors.white12 : AppColors.borderLight,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 14,
                              backgroundColor: AppColors.primaryGreen,
                              child: Text(
                                '${i + 1}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                scaledRecipe.instructions[i],
                                style: const TextStyle(height: 1.45),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),

                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CookingModeScreen(
                            recipe: scaledRecipe,
                            scaleLabel: '${_formatNumber(_scale)}x',
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Start Cooking'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AiChefScreen(initialRecipe: scaledRecipe),
                        ),
                      ),
                      icon: const Icon(Icons.chat_bubble_outline_rounded, size: 19),
                      label: const Text('Ask AI About This Recipe'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniScaleBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _MiniScaleBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: AppColors.mintSoft,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 16, color: AppColors.darkGreen),
      ),
    );
  }
}

class _DetailTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _DetailTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14.5,
                color: selected ? AppColors.primaryGreen : AppColors.textMuted,
              ),
            ),
          ),
          Container(
            height: 2.5,
            decoration: BoxDecoration(
              color: selected ? AppColors.primaryGreen : Colors.transparent,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ],
      ),
    );
  }
}

class CookingModeScreen extends StatefulWidget {
  final Recipe recipe;
  final String scaleLabel;

  const CookingModeScreen({
    super.key,
    required this.recipe,
    this.scaleLabel = '1x',
  });

  @override
  State<CookingModeScreen> createState() => _CookingModeScreenState();
}

class _CookingModeScreenState extends State<CookingModeScreen> {
  int _step = 0;
  int _secondsLeft = 272;
  bool _running = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _toggleTimer() {
    if (_running) {
      _timer?.cancel();
      setState(() => _running = false);
    } else {
      setState(() => _running = true);
      _timer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) return;
        if (_secondsLeft <= 1) {
          t.cancel();
          setState(() {
            _secondsLeft = 0;
            _running = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Step timer finished!')),
          );
        } else {
          setState(() => _secondsLeft--);
        }
      });
    }
  }

  String _formatTimer(int secs) {
    final m = (secs ~/ 60).toString().padLeft(2, '0');
    final s = (secs % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final steps = widget.recipe.instructions;
    return Scaffold(
      backgroundColor: AppColors.cookingDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: const Text('Cooking Mode', style: TextStyle(color: Colors.white)),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Text(
                '${_step + 1}/${steps.length}',
                style: const TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
          child: Column(
            children: [
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: RecipeImage(
                      url: widget.recipe.imageUrl,
                      height: 195,
                      width: double.infinity,
                    ),
                  ),
                  Positioned(
                    bottom: 10,
                    left: 10,
                    right: 10,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.65),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              widget.recipe.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: AppColors.primaryGreen,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${widget.scaleLabel} • ${widget.recipe.servings} serv',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Expanded(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'STEP ${_step + 1} OF ${steps.length}',
                        style: const TextStyle(
                          color: AppColors.primaryGreen,
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Expanded(
                        child: Center(
                          child: SingleChildScrollView(
                            child: Text(
                              steps[_step],
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Color(0xFF18241C),
                                fontSize: 18.5,
                                fontWeight: FontWeight.w700,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(steps.length, (i) {
                          final active = i == _step;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            width: active ? 18 : 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: active ? AppColors.primaryGreen : Colors.grey.shade300,
                              borderRadius: BorderRadius.circular(8),
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _step == 0 ? null : () => setState(() => _step--),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white38),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('Back'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  InkWell(
                    onTap: _toggleTimer,
                    onLongPress: () {
                      _timer?.cancel();
                      setState(() {
                        _running = false;
                        _secondsLeft = 272;
                      });
                    },
                    borderRadius: BorderRadius.circular(30),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                      decoration: BoxDecoration(
                        color: _running
                            ? AppColors.primaryGreen
                            : Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _running ? Icons.pause_rounded : Icons.timer_outlined,
                            color: Colors.white,
                            size: 18,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _formatTimer(_secondsLeft),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: _step == steps.length - 1
                          ? () => Navigator.pop(context)
                          : () => setState(() => _step++),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: Text(_step == steps.length - 1 ? 'Finish' : 'Next'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

