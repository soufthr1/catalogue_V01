import 'package:flutter/material.dart';
import '../../../constants.dart';

class Categories extends StatelessWidget {
  final String selectedCategory;
  final Function(String) onCategorySelected;

  Categories({
    super.key,
    required this.selectedCategory,
    required this.onCategorySelected,
  });

  final List<String> categories = [
    "CSD",
    "WATER",
    "LIPTON",
    "ENERGY"
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: kDefaultPaddin),
      child: SizedBox(
        // Augmenter la hauteur pour éviter l'overflow
        height: 50,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          itemCount: categories.length,
          itemBuilder: (context, index) {
            final category = categories[index];
            final isSelected = category == selectedCategory;

            return GestureDetector(
              onTap: () {
                onCategorySelected(category);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: kDefaultPaddin),
                child: Column(
                  mainAxisSize: MainAxisSize.min, // ajuste la hauteur automatiquement
                  crossAxisAlignment: CrossAxisAlignment.center, // centrer horizontalement
                  children: [
                    Text(
                      category,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isSelected ? const Color.fromARGB(255, 58, 168, 163) : const Color.fromARGB(255, 119, 183, 212),
                      ),
                    ),
                    const SizedBox(height: 5), // espacement entre texte et ligne
                    Container(
                      height: 2,
                      width: 30,
                      color: isSelected ? const Color.fromARGB(255, 58, 168, 163) : const Color.fromARGB(255, 58, 168, 163),
                    )
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}