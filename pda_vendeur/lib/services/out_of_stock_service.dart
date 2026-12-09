import 'package:cloud_firestore/cloud_firestore.dart';

class OutOfStockService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Stream temps réel des statuts produits pour un dépôt
  Stream<Map<String, bool>> streamStockStatuses({
    String? distributorCode,
    String? franchiseId,
  }) {
    if (franchiseId == null && distributorCode == null) {
      throw ArgumentError('A distributor code or franchise ID is required.');
    }
    final stockCollection = franchiseId != null
        ? _db.collection('franchises').doc(franchiseId).collection('products')
        : _db
              .collection('distributors')
              .doc(distributorCode!)
              .collection('outOfStockItems');
    return stockCollection.snapshots().map((snapshot) {
      return {
        for (final doc in snapshot.docs)
          doc.id: doc.data()['isOutOfStock'] == true,
      };
    });
  }
}
