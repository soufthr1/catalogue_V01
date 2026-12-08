import 'details/components/color_and_size.dart';
import 'details/components/Brand.dart';
import 'details/components/subCategory.dart';
import 'details/components/Seller_price.dart';
import 'details/components/product_title_with_image.dart';
import 'details/components/Description.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../constants.dart';
import '../models/Product.dart';

class DetailsScreen extends StatelessWidget {
  const DetailsScreen({
    super.key,
    required this.product,
    required this.isOutOfStock,
  });

  final Product product;
  final bool isOutOfStock;

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.of(context).size;

    // Comme la couleur n'est pas dans SQLite, on définit une couleur par défaut
    // Vous pouvez aussi créer une fonction qui choisit la couleur selon la catégorie
    const Color bgColor = Color(0xFF3D82AE);

    return Scaffold(
      // On utilise bgColor au lieu de product.color qui n'existe plus
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        leading: IconButton(
          icon: SvgPicture.asset(
            'assets/icons/back.svg',
            colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        actions: const <Widget>[SizedBox(width: kDefaultPaddin / 2)],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: <Widget>[
            SizedBox(
              height: size.height,
              child: Stack(
                children: <Widget>[
                  Container(
                    margin: EdgeInsets.only(top: size.height * 0.3),
                    padding: EdgeInsets.only(
                      top: size.height * 0.12,
                      left: kDefaultPaddin,
                      right: kDefaultPaddin,
                    ),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(24),
                        topRight: Radius.circular(24),
                      ),
                    ),
                    child: Column(
                      children: <Widget>[
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: isOutOfStock
                                  ? Colors.red.shade100
                                  : Colors.green.shade100,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Text(
                              isOutOfStock ? 'RUPTURE' : 'DISPONIBLE',
                              style: TextStyle(
                                color: isOutOfStock
                                    ? Colors.red.shade800
                                    : Colors.green.shade800,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: kDefaultPaddin / 2),
                        // Ces composants devront peut-être être adaptés si
                        // leurs variables internes ont changé
                        Brand(product: product),
                        const SizedBox(height: kDefaultPaddin / 2),
                        subCategory(product: product),
                        const SizedBox(height: kDefaultPaddin / 2),
                        ColorAndSize(product: product),
                        const SizedBox(height: kDefaultPaddin / 2),
                        Description(product: product),
                        const SizedBox(height: kDefaultPaddin / 2),
                        Seller_price(product: product),
                        const SizedBox(height: kDefaultPaddin / 2),
                      ],
                    ),
                  ),
                  ProductTitleWithImage(product: product),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
