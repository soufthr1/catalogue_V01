import 'package:flutter/material.dart';

class Product {
  final String id;
  final String name;
  final String brand;
  final String category;
  final String subCategory;
  final String description;
  final String volume;
  final String flavor;
  final double mrp;
  final double mrpUnit;
  final String imageUrl;
  final double sellerPrice; // Ajout du champ sellerPrice
  final Color color ;


  Product({
    required this.id,
    required this.name,
    required this.brand,
    required this.category,
    required this.subCategory,
    required this.description,
    required this.volume,
    required this.flavor,
    required this.mrp,
    required this.mrpUnit,
    required this.imageUrl,
    required this.sellerPrice,
    required this.color,

  });

factory Product.fromFirestore(Map<String, dynamic> map) {
return Product(
      id: map['id']?.toString() ?? '',
      name: map['name']?.toString() ?? map['title']?.toString() ?? 'Produit sans nom',
      sellerPrice: (map['seller_price'] as num?)?.toDouble() ?? (map['mrp'] as num?)?.toDouble() ?? 0.0,
      mrpUnit: (map['mrp_un'] as num?)?.toDouble() ?? (map['mrp_unit'] as num?)?.toDouble() ?? 0.0,
      description: map['description']?.toString() ?? '',
      imageUrl: (map['imageUrl'] != null && map['imageUrl'].toString().isNotEmpty)
          ? map['imageUrl'].toString()
          : (map['image']?.toString() ?? 'assets/images/PEPSI.png'),
      category: map['category']?.toString() ?? map['product_category']?.toString() ?? '',
      brand: map['brand']?.toString() ?? map['brand_name']?.toString() ?? '',
      subCategory: map['sub_category']?.toString() ?? map['product_sub_category']?.toString() ?? '',
      volume: map['volume']?.toString() ?? '',
      flavor: map['flavor']?.toString() ?? '',
        color: map['color'] != null
          ? Color(int.parse(map['color'].toString().replaceAll('#', '0xff')))
          : Colors.grey,
        mrp: (map['mrp'] as num?)?.toDouble() ?? 0.0,
    );  }

  static Object? fromFirestoreMap(Map<String, dynamic> filteredProduct) {
    return null;
  }}