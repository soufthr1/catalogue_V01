import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pda_vendeur_flutter/models/Product.dart';
import 'package:pda_vendeur_flutter/screens/details_screen.dart';


class CategoryPage extends StatefulWidget {
  final String categoryName;

  const CategoryPage({super.key, required this.categoryName});

  @override
  State<CategoryPage> createState() => _CategoryPageState();
}

class _CategoryPageState extends State<CategoryPage> {
  String selectedSubCategory = ""; 
  String selectedVolume = "";      

  // --- Gestion intelligente des images (URL Firebase, Base64 ou Assets) ---
  Widget buildProductImage(String imageStr) {
    if (imageStr.isEmpty) {
      return const Icon(Icons.image_not_supported, size: 50, color: Colors.grey);
    }

    // CAS 1 : URL Firebase Storage
    if (imageStr.startsWith('http')) {
      return Image.network(
        imageStr,
        width: 50,
        height: 50,
        cacheWidth: 150, // Optimisation de la mémoire vive
        fit: BoxFit.contain,
        // Correctif pour la transparence des PNG
        filterQuality: FilterQuality.high,
        colorBlendMode: BlendMode.dst, 
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return const SizedBox(
            width: 50, height: 50,
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          );
        },
        errorBuilder: (context, error, stackTrace) => const Icon(Icons.broken_image, size: 50),
      );
    }

    // CAS 2 : Données Base64
    if (imageStr.contains('data:image') || imageStr.length > 100) {
      try {
        String base64Data = imageStr.contains(',') ? imageStr.split(',').last : imageStr;
        return Image.memory(
          base64Decode(base64Data),
          width: 50,
          height: 50,
          fit: BoxFit.contain,
        );
      } catch (e) {
        return const Icon(Icons.broken_image, size: 50);
      }
    }

    // CAS 3 : Image locale (Assets)
    return Image.asset(
      imageStr,
      width: 50,
      height: 50,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) => const Icon(Icons.image, size: 50),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.categoryName),
        actions: [
          Builder(
            builder: (context) => IconButton(
              icon: const Icon(Icons.filter_list),
              onPressed: () => Scaffold.of(context).openEndDrawer(),
            ),
          ),
        ],
      ),
      endDrawer: buildFilterDrawer(),
      body: buildProductsStream(),
    );
  }

  // ================= STREAM FIREBASE =================
  Widget buildProductsStream() {
    Query query = FirebaseFirestore.instance
        .collection('products')
        .where('product_category', isEqualTo: widget.categoryName);

    if (selectedSubCategory.isNotEmpty) {
      query = query.where('container_name', isEqualTo: selectedSubCategory);
    }
    
    if (selectedVolume.isNotEmpty) {
      query = query.where('pack_name', isEqualTo: selectedVolume);
    }

    return StreamBuilder<QuerySnapshot>(
      stream: query.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Center(child: Text("Erreur de connexion"));
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data!.docs;
        if (docs.isEmpty) return const Center(child: Text("Aucun produit trouvé"));

        return ListView.builder(
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final product = Product.fromFirestore(
              docs[index].data() as Map<String, dynamic>,
            );

            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
                title: Text(
                  product.description, 
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)
                ),
                subtitle: Text(
                  "${product.sellerPrice} DH", 
                  style: const TextStyle(color: Colors.blueGrey, fontWeight: FontWeight.w600)
                ),
                leading: buildProductImage(product.imageUrl),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.grey[300]!)
                  ),
                  child: Text(
                    product.volume, 
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)
                  ),
                ),
                onTap: () {
                  // Navigation vers l'écran de détails
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => DetailsScreen(product: product, isOutOfStock: false,),
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  // ================= FILTER DRAWER =================
  Widget buildFilterDrawer() {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          const DrawerHeader(
            decoration: BoxDecoration(color: Colors.blue),
            child: Center(
              child: Text(
                "FILTRES", 
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)
              ),
            ),
          ),
          
          // --- Section PET ---
          const Padding(
            padding: EdgeInsets.all(15),
            child: Text("FORMAT PET", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.blue)),
          ),
          ListTile(
            title: const Text("1.5L"),
            leading: Radio<String>(
              value: "1.5L",
              groupValue: selectedVolume,
              onChanged: (val) => updateFilters("PET", val!),
            ),
            onTap: () => updateFilters("PET", "1.5L"),
          ),
          ListTile(
            title: const Text("33cl"),
            leading: Radio<String>(
              value: "PET33",
              groupValue: selectedVolume,
              onChanged: (val) => updateFilters("PET", val!),
            ),
            onTap: () => updateFilters("PET", "PET33"),
          ),

          const Divider(),

          // --- Section CAN ---
          const Padding(
            padding: EdgeInsets.all(15),
            child: Text("FORMAT CANETTE", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.red)),
          ),
          ListTile(
            title: const Text("25cl"),
            leading: Radio<String>(
              value: "CAN25",
              groupValue: selectedVolume,
              onChanged: (val) => updateFilters("CAN", val!),
            ),
            onTap: () => updateFilters("CAN", "CAN25"),
          ),
          ListTile(
            title: const Text("33cl"),
            leading: Radio<String>(
              value: "CAN33",
              groupValue: selectedVolume,
              onChanged: (val) => updateFilters("CAN", val!),
            ),
            onTap: () => updateFilters("CAN", "CAN33"),
          ),

          const Divider(),

          // --- Bouton Reset ---
          ListTile(
            leading: const Icon(Icons.refresh, color: Colors.orange),
            title: const Text("RÉINITIALISER TOUT", style: TextStyle(fontWeight: FontWeight.bold)),
            onTap: () => updateFilters("", ""),
          ),
        ],
      ),
    );
  }

  void updateFilters(String subCat, String vol) {
    setState(() {
      selectedSubCategory = subCat;
      selectedVolume = vol;
    });
    Navigator.pop(context); // Fermer le drawer
  }
}