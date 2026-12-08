import 'package:flutter/material.dart';
import '../../../models/Product.dart';
import '../../../constants.dart';

class ItemCard extends StatelessWidget {
  const ItemCard({
    super.key,
    required this.product,
    this.isOutOfStock = false,
    required this.press,
  });

  final Product product;
  final VoidCallback press;
  final bool isOutOfStock;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: press,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // --- ZONE IMAGE ---
          Expanded(
            // Utilise l'espace disponible au lieu d'une hauteur fixe rigide
            child: Container(
              padding: const EdgeInsets.all(
                kDefaultPaddin / 2,
              ), // Plus d'espace pour la bouteille
              decoration: BoxDecoration(
                // Utilise la couleur du produit avec une opacité légère
                color: product.color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Hero(
                      tag: product.id,
                      child: Center(
                        child: product.imageUrl.isNotEmpty
                            ? Image.network(
                                product.imageUrl,
                                fit: BoxFit.contain,
                                filterQuality: FilterQuality.high,
                                color: Colors.transparent,
                                colorBlendMode: BlendMode.dst,
                                loadingBuilder:
                                    (context, child, loadingProgress) {
                                      if (loadingProgress == null) return child;
                                      return const Center(
                                        child: CircularProgressIndicator(
                                          strokeWidth: 4,
                                        ),
                                      );
                                    },
                                errorBuilder: (context, error, stackTrace) =>
                                    const Icon(
                                      Icons.broken_image,
                                      color: Colors.grey,
                                    ),
                              )
                            : const Icon(
                                Icons.image_not_supported,
                                color: Colors.grey,
                              ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: Container(
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: isOutOfStock
                            ? Colors.red.shade700
                            : Colors.green.shade700,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        isOutOfStock ? 'RUPTURE' : 'DISPONIBLE',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // --- TEXTES ---
          Padding(
            padding: const EdgeInsets.only(top: kDefaultPaddin / 4),
            child: Text(
              product.description,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color.fromRGBO(85, 85, 85, 1),
                fontSize: 12,
                fontWeight: FontWeight.w500, // Un peu plus lisible
              ),
            ),
          ),
          Text(
            "${product.sellerPrice} DH",
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
        ],
      ),
    );
  }
}
