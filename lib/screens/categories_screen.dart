import '../widgets/recipe_image.dart';
import 'package:flutter/material.dart';

class CategoryItem {
  final String label;
  final String filterKey;
  final String imageUrl;

  const CategoryItem({
    required this.label,
    required this.filterKey,
    required this.imageUrl,
  });
}

const kRecipeCategories = <CategoryItem>[
  CategoryItem(
    label: 'All Recipes',
    filterKey: 'All',
    imageUrl:
        'assets/images/all_recipes_bowl.jpg',
  ),
  CategoryItem(
    label: 'Quick Recipes',
    filterKey: 'Quick',
    imageUrl:
        'assets/images/creamy_pasta.jpg',
  ),
  CategoryItem(
    label: 'Healthy',
    filterKey: 'Healthy',
    imageUrl:
        'assets/images/salad_bowl_splash.jpg',
  ),
  CategoryItem(
    label: 'Vegetarian',
    filterKey: 'Vegetarian',
    imageUrl:
        'assets/images/vegetarian_salad.jpg',
  ),
  CategoryItem(
    label: 'Desserts',
    filterKey: 'Dessert',
    imageUrl:
        'assets/images/chocolate_cake.jpg',
  ),
  CategoryItem(
    label: 'Pakistani',
    filterKey: 'Pakistani',
    imageUrl:
        'assets/images/biryani.jpg',
  ),
  CategoryItem(
    label: 'Indian',
    filterKey: 'Indian',
    imageUrl:
        'assets/images/curry_karahi.jpg',
  ),
  CategoryItem(
    label: 'Asian & Global',
    filterKey: 'Asian',
    imageUrl:
        'assets/images/fried_rice_asian.jpg',
  ),
];

class CategoriesScreen extends StatelessWidget {
  final ValueChanged<String> onSelectCategory;

  const CategoriesScreen({super.key, required this.onSelectCategory});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Categories')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: kRecipeCategories.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.98,
            ),
            itemBuilder: (context, index) {
              final item = kRecipeCategories[index];
              return Card(
                clipBehavior: Clip.antiAlias,
                margin: EdgeInsets.zero,
                child: InkWell(
                  onTap: () {
                    onSelectCategory(item.filterKey);
                    Navigator.pop(context);
                  },
                  child: Column(
                    children: [
                      Expanded(
                        child: RecipeImage(url: item.imageUrl, width: double.infinity),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 10),
                        child: Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFCE9B8), Color(0xFFF5D88E)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Eat Healthy\nLive Happy',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF2B3A2E),
                          height: 1.2,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Fresh homemade meals from your fridge',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF4F5D51),
                        ),
                      ),
                    ],
                  ),
                ),
                ClipOval(
                  child: RecipeImage(url: 'assets/images/salad_bowl_splash.jpg', width: 82, height: 82),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
