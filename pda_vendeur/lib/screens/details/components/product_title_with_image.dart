import 'package:flutter/material.dart';

import '../../../constants.dart';
import '../../../models/Product.dart';

class ProductTitleWithImage extends StatelessWidget {
  const ProductTitleWithImage({super.key, required this.product});

  final Product product;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: kDefaultPaddin),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            "VARUN BEVERAGES CATALOGUE",
            style: TextStyle(color: Colors.white),
          ),
          Text(
            product.flavor,
            style: Theme.of(context)
                .textTheme
                .titleLarge!
                .copyWith(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: kDefaultPaddin),
          Row(
            children: <Widget>[
              RichText(
                text: TextSpan(
                  children: [
                     const TextSpan(text: "Price\n"),
                    TextSpan(
                      text: "${product.sellerPrice} DH",
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall!
                          .copyWith(
                              color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                    
                  ],
                ),
              ),
              const SizedBox(width: kDefaultPaddin),
              Expanded(
                child:product.imageUrl.isEmpty
? Image.network(
        product.imageUrl,
        fit: BoxFit.contain,
        height: 280,
        width: double.infinity,
        // --- AJOUTS POUR LA TRANSPARENCE PNG ---
        
        // 1. Force l'affichage du PNG sans fond ajouté
        filterQuality: FilterQuality.high, 
        
        // 2. Assure que la couleur de fond par défaut n'est pas appliquée
        color: Colors.transparent, 
        
        // 3. Spécifie comment mixer les couleurs (essentiel pour la transparence)
        colorBlendMode: BlendMode.dst, 

        // ----------------------------------------
        
        loadingBuilder: (BuildContext context, Widget child, ImageChunkEvent? loadingProgress) {
          if (loadingProgress == null) return child;
          return Center(
            child: CircularProgressIndicator(
              value: loadingProgress.expectedTotalBytes != null
                  ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                  : null,
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) =>
            const Icon(Icons.broken_image, color: Colors.grey, size: 50),
      )
    : const Icon(Icons.image_not_supported, color: Colors.grey, size: 50),),
              
            ],
          )
        ],
      ),
    );
  }
}
/*
import 'package:flutter/material.dart';
import '../../../constants.dart';
import '../../../models/product.dart';

class ProductTitleWithImage extends StatelessWidget {
  const ProductTitleWithImage({super.key, required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: kDefaultPaddin),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            "VARUN BEVERAGES CATALOGUE",
            style: TextStyle(color: Colors.white, fontSize: 12),
          ),
          Text(
            product.description, // J'ai remplacé flavor par description pour plus de clarté
            style: Theme.of(context).textTheme.headlineMedium!.copyWith(
                color: Colors.white, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: kDefaultPaddin),
          Row(
            children: <Widget>[
              // Section Prix
              RichText(
                text: TextSpan(
                  children: [
                    const TextSpan(text: "Price\n"),
                    TextSpan(
                      text: "${product.sellerPrice} DH",
                      style: Theme.of(context).textTheme.headlineSmall!.copyWith(
                          color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: kDefaultPaddin),
              // Section Image avec le correctif de transparence
              Expanded(
                child: product.image.isNotEmpty
                    ? Image.network(
                        product.image,
                        height: 250, // Ajusté pour ne pas dépasser
                        fit: BoxFit.contain,
                        // --- CORRECTIFS TRANSPARENCE ---
                        filterQuality: FilterQuality.high,
                        color: Colors.transparent, 
                        colorBlendMode: BlendMode.dst, 
                        // -------------------------------
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return const Center(
                            child: CircularProgressIndicator(color: Colors.white),
                          );
                        },
                      )
                    : const Icon(Icons.image_not_supported, color: Colors.white, size: 80),
              ),
            ],
          )
        ],
      ),
    );
  }
}*/