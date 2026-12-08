import 'package:cloud_firestore/cloud_firestore.dart';

class OutOfStockService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Stream temps réel des statuts produits pour un dépôt
  Stream<Map<String, bool>> streamStockStatuses(String distributorCode) {
    return _db
        .collection('distributors')
        .doc(distributorCode)
        .collection('outOfStockItems')
        .snapshots()
        .map((snapshot) {
          return {
            for (final doc in snapshot.docs)
              doc.id: doc.data()['isOutOfStock'] == true,
          };
        });
  }
}
