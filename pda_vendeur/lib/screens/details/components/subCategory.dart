import 'package:flutter/material.dart';

import '../../../constants.dart';
import '../../../models/Product.dart';

class subCategory extends StatelessWidget {
  const subCategory({super.key, required this.product});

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
                    text: "Container\n",
                  ),
                  TextSpan(
                    text: product.subCategory,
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
