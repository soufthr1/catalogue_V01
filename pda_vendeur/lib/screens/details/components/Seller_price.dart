import 'package:flutter/material.dart';

import '../../../constants.dart';
import '../../../models/Product.dart';

class Seller_price extends StatelessWidget {
  const Seller_price({super.key, required this.product});

  final Product product;
  @override
  Widget build(BuildContext context) {
        return Row(
      children: <Widget>[

        Expanded(
          child: Container(
            width: double.infinity,
            alignment: Alignment.centerLeft,
            child: RichText(
              textAlign: TextAlign.left,
              text: TextSpan(
                style: const TextStyle(color: kTextColor),
                children: [
                  const TextSpan(
                    text: "Price \n",
                  ),
                  TextSpan(
                    text: "${product.mrp} DH",
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge!
                        .copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ],
              ),
            ),
          ),
        ),

      ],
    );

  }
}
