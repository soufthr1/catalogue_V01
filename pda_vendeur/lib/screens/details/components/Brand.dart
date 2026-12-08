import 'package:flutter/material.dart';
import '../../../models/Product.dart';
import '../../../constants.dart';

class Brand extends StatelessWidget {
  const Brand({super.key, required this.product});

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
                    text: "Brand\n",
                  ),
                  TextSpan(
                    text: product.brand,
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