import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:pda_vendeur_flutter/screens/details_screen.dart';
import 'package:pda_vendeur_flutter/screens/home/components/item_card.dart';
import 'package:pda_vendeur_flutter/services/data_service.dart';
import 'package:pda_vendeur_flutter/services/out_of_stock_service.dart';
import 'package:pda_vendeur_flutter/services/sync_service.dart';
import 'package:pda_vendeur_flutter/services/config_service.dart';
import '../../constants.dart';
import '../../models/Product.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class CatalogueScreen extends StatefulWidget {
  final PdaConfiguration configuration;
  final VoidCallback onChangeConfiguration;

  const CatalogueScreen({
    super.key,
    required this.configuration,
    required this.onChangeConfiguration,
  });

  @override
  State<CatalogueScreen> createState() => _CatalogueScreenState();
}

class _CatalogueScreenState extends State<CatalogueScreen> {
  final DataService _dataService = DataService();
  final OutOfStockService _outOfStockService = OutOfStockService();
  late final Stream<Map<String, bool>> _stockStatusesStream;

  // États pour les données et le chargement
  List<Map<String, dynamic>> _allRawProducts = [];
  bool _isLoading = true;

  // États des filtres principaux
  String selectedCategory = "CSD";
  String selectedBrand = "All";
  String selectedContainer = "All";
  String selectedPack = "All";

  // Filtre Disponibilité ("All", "Disponible", "Rupture")
  String selectedStockStatus = "All";

  @override
  void initState() {
    super.initState();
    _stockStatusesStream = _outOfStockService.streamStockStatuses(
      distributorCode: widget.configuration.isFranchise
          ? null
          : widget.configuration.id,
      franchiseId: widget.configuration.isFranchise
          ? widget.configuration.id
          : null,
    );
    _initializeAndLoad();
  }

  /// Initialise le service et charge les données initiales
  Future<void> _initializeAndLoad() async {
    try {
      await _dataService.init(); // Initialise SQLite
      _dataService.startSyncing(); // Lance la synchro en tâche de fond
      await _refreshData();
    } catch (e) {
      debugPrint("Erreur initialisation: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Récupère les données fraîches de la base locale
  Future<void> _refreshData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      // Récupération directe depuis la collection Firestore 'products'
      final snapshot = await FirebaseFirestore.instance
          .collection('products')
          .get();

      final data = snapshot.docs.map((doc) {
        Map<String, dynamic> map = doc.data();
        map['id'] = doc.id;
        return map;
      }).toList();

      if (widget.configuration.isFranchise) {
        final franchiseProducts = await FirebaseFirestore.instance
            .collection('franchises')
            .doc(widget.configuration.id)
            .collection('products')
            .get();
        final settingsByProduct = {
          for (final document in franchiseProducts.docs)
            document.id: document.data(),
        };
        data.removeWhere(
          (product) => settingsByProduct[product['id']]?['isSelected'] != true,
        );
        for (final product in data) {
          final settings = settingsByProduct[product['id']]!;
          product['seller_price'] =
              settings['seller_price'] ?? product['seller_price'];
          product['isOutOfStock'] = settings['isOutOfStock'] == true;
        }
      }

      debugPrint("--------------------------------------------------");
      debugPrint(
        "📦 NOMBRE DE PRODUITS RÉCUPÉRÉS DE FIREBASE : ${data.length}",
      );
      if (data.isNotEmpty) {
        debugPrint("📄 Premier produit : ${data.first}");
      }
      debugPrint("--------------------------------------------------");

      if (mounted) {
        setState(() {
          _allRawProducts = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("❌ Erreur chargement Firestore: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  bool _isProductOutOfStock(
    Map<String, dynamic> product,
    Map<String, bool> stockStatuses,
  ) {
    final productId = product['id']?.toString();
    if (productId != null && stockStatuses.containsKey(productId)) {
      return stockStatuses[productId] == true;
    }

    final stockStatus = (product['stockStatus'] ?? product['stock_status'])
        ?.toString()
        .trim()
        .toLowerCase();
    return product['isOutOfStock'] == true ||
        product['outOfStock'] == true ||
        product['out_of_stock'] == true ||
        stockStatus == 'rupture';
  }

  List<Map<String, dynamic>> getFilteredList(Map<String, bool> stockStatuses) {
    var list = _allRawProducts.where((p) {
      // Récupère la catégorie (priorité à 'category', puis 'product_category')
      String cat = (p['category'] ?? p['product_category'] ?? "")
          .toString()
          .trim()
          .toUpperCase();

      // Comparaison flexible avec la catégorie sélectionnée
      if (selectedCategory == "CSD") {
        return cat == "CSD" || cat.contains("AERATED") || cat.contains("COLA");
      }
      return cat == selectedCategory.trim().toUpperCase();
    }).toList();

    // Filtrage Marque
    if (selectedBrand != "All") {
      list = list
          .where((p) => (p['brand'] ?? p['brand_name']) == selectedBrand)
          .toList();
    }

    // Filtrage Contenance / Format
    if (selectedContainer != "All") {
      list = list
          .where(
            (p) => (p['volume'] ?? p['container_name']) == selectedContainer,
          )
          .toList();
    }

    // Filtrage Sous-catégorie / Pack
    if (selectedPack != "All") {
      list = list
          .where((p) => (p['subCategory'] ?? p['pack_name']) == selectedPack)
          .toList();
    }

    if (selectedStockStatus != "All") {
      final showOutOfStock = selectedStockStatus == "Rupture";
      list = list
          .where(
            (p) => _isProductOutOfStock(p, stockStatuses) == showOutOfStock,
          )
          .toList();
    }

    return list;
  }

  /// Affiche le menu des filtres dynamiques
  void openFilterSheet() {
    final productsInCategory = _allRawProducts
        .where(
          (p) =>
              (p['product_category'] ?? "").toString().trim().toUpperCase() ==
              selectedCategory.trim().toUpperCase(),
        )
        .toList();

    final Map<String, Map<String, List<String>>> filterMap = {};

    for (var p in productsInCategory) {
      String b = p['brand_name'] ?? "Inconnu";
      String c = p['container_name'] ?? "Inconnu";
      String pk = p['pack_name'] ?? "Inconnu";

      filterMap.putIfAbsent(b, () => {});
      filterMap[b]!.putIfAbsent(c, () => []);
      if (!filterMap[b]![c]!.contains(pk)) {
        filterMap[b]![c]!.add(pk);
      }
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateModal) {
            return Container(
              padding: const EdgeInsets.all(20),
              height: MediaQuery.of(context).size.height * 0.65,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Filtres",
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            selectedBrand = "All";
                            selectedContainer = "All";
                            selectedPack = "All";
                            selectedStockStatus = "All";
                          });
                          Navigator.pop(context);
                        },
                        child: const Text("Réinitialiser"),
                      ),
                    ],
                  ),
                  const Divider(),
                  Expanded(
                    child: ListView(
                      children: [
                        _buildFilterSection(
                          "Statut Stock",
                          ["All", "Disponible", "Rupture"],
                          selectedStockStatus,
                          (val) {
                            setState(() => selectedStockStatus = val);
                            setStateModal(() {});
                          },
                        ),
                        _buildFilterSection(
                          "Marque",
                          filterMap.keys.toList(),
                          selectedBrand,
                          (val) {
                            setState(() {
                              selectedBrand = val;
                              selectedContainer = "All";
                              selectedPack = "All";
                            });
                            setStateModal(() {});
                          },
                        ),
                        if (selectedBrand != "All" &&
                            filterMap[selectedBrand] != null)
                          _buildFilterSection(
                            "Format",
                            filterMap[selectedBrand]!.keys.toList(),
                            selectedContainer,
                            (val) {
                              setState(() {
                                selectedContainer = val;
                                selectedPack = "All";
                              });
                              setStateModal(() {});
                            },
                          ),
                        if (selectedContainer != "All" &&
                            filterMap[selectedBrand]?[selectedContainer] !=
                                null)
                          _buildFilterSection(
                            "Pack",
                            filterMap[selectedBrand]![selectedContainer]!,
                            selectedPack,
                            (val) {
                              setState(() => selectedPack = val);
                              Navigator.pop(context);
                            },
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildFilterSection(
    String title,
    List<String> options,
    String currentSelection,
    Function(String) onSelect,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 15),
        Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          children: options
              .map(
                (opt) => ChoiceChip(
                  label: Text(opt),
                  selected: currentSelection == opt,
                  selectedColor: Colors.blue.shade100,
                  onSelected: (selected) => onSelect(selected ? opt : "All"),
                ),
              )
              .toList(),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.7,
        titleSpacing: 3,
        title: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Image.asset(
              'assets/images/PEPSI.png',
              height: 10,
              fit: BoxFit.contain,
            ),
            const SizedBox(width: 1),
            Expanded(
              child: Text(
                widget.configuration.isFranchise
                    ? 'CATALOGUE - ${widget.configuration.name}'
                    : 'CATALOGUE - DEPOT ${widget.configuration.id}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: Colors.black87,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Changer de franchise ou de distributeur',
            onPressed: widget.onChangeConfiguration,
            icon: const Icon(Icons.swap_horiz),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                onTap: openFilterSheet,
                child: SvgPicture.asset("assets/icons/fill.svg", height: 18),
              ),
              const SizedBox(width: 12),
              ValueListenableBuilder<bool>(
                valueListenable: SyncService.isSyncingNotifier,
                builder: (context, isSyncing, child) {
                  return GestureDetector(
                    onTap: isSyncing
                        ? null
                        : () async {
                            await SyncService.handleDailySync();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    "Synchronisation terminée avec succès !",
                                  ),
                                  backgroundColor: Colors.green,
                                  duration: Duration(seconds: 2),
                                ),
                              );
                            }
                          },
                    child: isSyncing
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.blue,
                            ),
                          )
                        : const Icon(Icons.sync, size: 22),
                  );
                },
              ),
            ],
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : StreamBuilder<Map<String, bool>>(
              stream: _stockStatusesStream,
              builder: (context, stockSnapshot) {
                if (stockSnapshot.hasError) {
                  return const Center(
                    child: Text("Impossible de charger les statuts de stock."),
                  );
                }
                if (!stockSnapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final stockStatuses = stockSnapshot.data!;
                final filteredProducts = getFilteredList(stockStatuses);

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Barre des catégories
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: kDefaultPaddin,
                      ),
                      child: SizedBox(
                        height: 35,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: ["CSD", "WATER", "LIPTON", "ENERGY"].map((
                            cat,
                          ) {
                            bool isSelected = selectedCategory == cat;
                            return GestureDetector(
                              onTap: () {
                                setState(() {
                                  selectedCategory = cat;
                                  selectedBrand = "All";
                                  selectedContainer = "All";
                                  selectedPack = "All";
                                });
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: kDefaultPaddin,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      cat,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: isSelected
                                            ? kTextColor
                                            : kTextLightColor,
                                      ),
                                    ),
                                    Container(
                                      margin: const EdgeInsets.only(top: 5),
                                      height: 2,
                                      width: 30,
                                      color: isSelected
                                          ? Colors.black
                                          : Colors.transparent,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),

                    // BARRE RAPIDE : Filtre Disponibilité / Rupture
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: kDefaultPaddin,
                        vertical: 4,
                      ),
                      child: Row(
                        children: [
                          Text(
                            "Articles : ${filteredProducts.length}",
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.grey,
                              fontSize: 13,
                            ),
                          ),
                          const Spacer(),

                          _buildQuickStatusChip("Tous", "All"),
                          const SizedBox(width: 6),
                          _buildQuickStatusChip(
                            "Disponible",
                            "Disponible",
                            Colors.green,
                          ),
                          const SizedBox(width: 6),
                          _buildQuickStatusChip(
                            "Rupture",
                            "Rupture",
                            Colors.red,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 10),

                    // Grille d'affichage des articles
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: kDefaultPaddin,
                        ),
                        child: filteredProducts.isEmpty
                            ? const Center(child: Text("Aucun produit trouvé"))
                            : GridView.builder(
                                itemCount: filteredProducts.length,
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 3,
                                      mainAxisSpacing: 15,
                                      crossAxisSpacing: 10,
                                      childAspectRatio:
                                          MediaQuery.of(context).size.width /
                                          (3 * 250),
                                    ),
                                itemBuilder: (context, index) {
                                  final Map<String, dynamic> rawItem =
                                      filteredProducts[index];

                                  // Instanciation sécurisée de l'objet Product
                                  final Product product = Product(
                                    id: rawItem['id']?.toString() ?? '',
                                    name:
                                        rawItem['title']?.toString() ??
                                        rawItem['name']?.toString() ??
                                        '',
                                    brand:
                                        rawItem['brand']?.toString() ??
                                        rawItem['brand_name']?.toString() ??
                                        '',
                                    category:
                                        rawItem['category']?.toString() ??
                                        rawItem['product_category']
                                            ?.toString() ??
                                        '',
                                    subCategory:
                                        rawItem['subCategory']?.toString() ??
                                        rawItem['sub_category']?.toString() ??
                                        rawItem['product_sub_category']
                                            ?.toString() ??
                                        '',
                                    description:
                                        rawItem['description']?.toString() ??
                                        '',
                                    volume:
                                        rawItem['volume']?.toString() ??
                                        rawItem['container_name']?.toString() ??
                                        '',
                                    flavor: rawItem['flavor']?.toString() ?? '',
                                    mrp:
                                        (rawItem['mrp'] as num?)?.toDouble() ??
                                        0.0,
                                    mrpUnit:
                                        (rawItem['mrp_unit'] as num?)
                                            ?.toDouble() ??
                                        0.0,
                                    imageUrl:
                                        rawItem['imageUrl']?.toString() ??
                                        rawItem['image']?.toString() ??
                                        '',
                                    sellerPrice:
                                        (rawItem['sellerPrice'] as num?)
                                            ?.toDouble() ??
                                        (rawItem['price'] as num?)
                                            ?.toDouble() ??
                                        (rawItem['seller_price'] as num?)
                                            ?.toDouble() ??
                                        0.0,
                                    color: Colors.grey,
                                  );

                                  final bool isOutOfStock =
                                      _isProductOutOfStock(
                                        rawItem,
                                        stockStatuses,
                                      );

                                  return ItemCard(
                                    product: product,
                                    isOutOfStock: isOutOfStock,
                                    press: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => DetailsScreen(
                                          product: product,
                                          isOutOfStock: isOutOfStock,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }

  Widget _buildQuickStatusChip(
    String label,
    String value, [
    Color? activeColor,
  ]) {
    bool isSelected = selectedStockStatus == value;
    Color color = activeColor ?? const Color(0xFF0051BA);

    return GestureDetector(
      onTap: () => setState(() => selectedStockStatus = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? color : Colors.grey.shade200,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : Colors.grey.shade300,
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected ? Colors.white : Colors.black87,
          ),
        ),
      ),
    );
  }
}
