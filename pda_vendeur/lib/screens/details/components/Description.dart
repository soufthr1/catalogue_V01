import 'package:flutter/material.dart';

import '../../../constants.dart';
import '../../../models/Product.dart';

class Description extends StatelessWidget {
  const Description({super.key, required this.product});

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
                    text: "Description\n",
                  ),
                  TextSpan(
                    text: product.description,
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