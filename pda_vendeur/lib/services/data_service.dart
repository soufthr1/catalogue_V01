import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart';
import 'package:pda_vendeur_flutter/services/sync_service.dart';
import 'package:sqflite/sqflite.dart';
//import 'package:catalogue/services/sync_service.dart';


class DataService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  Database? _database;

  static const String catalogTable = 'catalog';

  // Hardcoded app version
  static const String currentVersion = "1.0.0";

  // String? _getCurrentUserId() {
  //   return _auth.currentUser?.uid;
  // }

  // String? _getCurrentUserEmail() {
  //   return _auth.currentUser?.email;
  // }

  // User? getCurrentUser() {
  //   return _auth.currentUser;
  // }

  Future<void> init() async {
    _database = await _openDatabase();
  }

  Future<Database> _openDatabase() async {
    final String path = join(await getDatabasesPath(), 'app_database.db');
    return openDatabase(
      path,
      version: 51,
      onCreate: (db, version) => _onCreate(db, version),
      onUpgrade: (db, oldVersion, newVersion) async {
        await db.execute('DROP TABLE IF EXISTS $catalogTable');
        
        await _onCreate(db, newVersion);
      },
    );
  }
//sqlite create table
  Future<void> _onCreate(Database db, int version) async {


  
        await db.execute('''
          CREATE TABLE $catalogTable (
            product_id Integer PRIMARY KEY,
            product_description TEXT,
            mrp DECIMAL(10,2),
            seller_price DECIMAL(10,2),
            product_photo TEXT,
            product_category TEXT,
            flavor_name TEXT,
            brand_name TEXT,
            container_name TEXT,
            pack_name TEXT
          )
          
        ''');
  }
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
bool _isSyncing = false;
bool _wasOffline = false;
Future<void> startSyncing() async {
  // 🔒 empêche plusieurs listeners
  if (_connectivitySub != null) return;

  var connectivityResult = await Connectivity().checkConnectivity();
  if (connectivityResult == ConnectivityResult.none) {
    _wasOffline = true;
  }

  _connectivitySub =
    Connectivity().onConnectivityChanged.listen(
  (List<ConnectivityResult> results) async {

    bool isConnected = results.contains(ConnectivityResult.wifi) ||
        results.contains(ConnectivityResult.mobile);

    bool isOffline =
        results.contains(ConnectivityResult.none);

    if (isOffline) {
      _wasOffline = true;
      return;
    }

    if (isConnected && _wasOffline) {
      if (_isSyncing) return;

      _isSyncing = true;
      print('🔄 Sync start');

      try {
        await syncDataWithFirestore();
      } finally {
        _isSyncing = false;
        _wasOffline = false;
      }
    }
  },
);

}
  Future<void> syncDataWithFirestore() async {
    if (_database == null || !_database!.isOpen) {
      await init();
    }
    try {
      print('Syncing data with Firestore...');

      await _syncCatalog();

     
      print('Data syncing complete.');
    } catch (e) {
      print('Error syncing data: $e');
    }

    print('Data synchronization with Firestore started.');
  }

  Stream<String> syncDataWithFirestoreStream() async* {
    if (_database == null || !_database!.isOpen) {
      await init();
    }
    try {
      await SyncService.setIsSyncRunning(true);
      print('Syncing data with Firestore...');

      // final currentUserId = _getCurrentUserId();
      // if (currentUserId == null) {
      //   print('No user logged in. Cannot sync.');
      //   yield 'No user logged in. Cannot sync.';
      //   return;
      // }

      // Start time of syncing
      DateTime? syncStartTime = DateTime.now();
      final formattedDate = DateFormat(
        'yyyy-MM-dd HH:mm:ss',
      ).format(syncStartTime);

      yield 'Synchronisation démarrée à : $formattedDate';

      int catalogResult = await _syncCatalog();
      yield 'catalog synced : $catalogResult';



      final endTime = DateTime.now();
      final formattedEnd = DateFormat('yyyy-MM-dd HH:mm:ss').format(endTime);

      // calculate duration
      final duration = endTime.difference(syncStartTime);
      final formattedDuration =
          '${duration.inHours.toString().padLeft(2, '0')}:'
          '${(duration.inMinutes % 60).toString().padLeft(2, '0')}:'
          '${(duration.inSeconds % 60).toString().padLeft(2, '0')}';

      yield 'Synchronisation terminée à : $formattedEnd '
          '(Durée: $formattedDuration)';

      if (catalogResult > 0) {
        await SyncService.setLastSyncDate();
      }

      print('Data syncing complete.');
    } catch (e) {
      print('Error syncing data: $e');
      yield 'Error syncing data: $e';
    } finally {
      await SyncService.setIsSyncRunning(false);
    }
  }

  Future<int> deleteWhereInList(
    String table,
    String column,
    List<dynamic> valuesToDelete, {
    String? where,
    List<dynamic>? whereArgs,
  }) async {
    final db = _database;
    if (db == null) return 0;

    final placeholders = List.filled(valuesToDelete.length, '?').join(',');
    final whereClause = '$column IN ($placeholders)';
    final finalWhere = where != null ? '$where AND $whereClause' : whereClause;
    final finalWhereArgs = <dynamic>[
      if (whereArgs != null) ...whereArgs,
      ...valuesToDelete,
    ];

    return await db.delete(table, where: finalWhere, whereArgs: finalWhereArgs);
  }


Future<int> _syncCatalog() async {
    int catalogSync = 0;
    try {
      List<QueryDocumentSnapshot<Map<String, dynamic>>> allProducts = [];
      // Divise la liste en sous-listes de 30 éléments ma
        final QuerySnapshot<Map<String, dynamic>> productSnapshot;

        
          productSnapshot = await _db
              .collection('catalog')
              .where('product_category', isNotEqualTo: "SNACKS")
              .get();
       

        if (productSnapshot.docs.isNotEmpty) {
          allProducts.addAll(productSnapshot.docs);
        }
      
      if (allProducts.isEmpty) {
        return 0;
      }
      
        await _database!.delete(catalogTable); 
     
      final Batch catalogBatch = _database!.batch();
      for (var data in allProducts) {
        catalogBatch.insert(catalogTable, {
          'product_id': data['product_id'] ?? '',
          'product_description': data['product_description'] ?? '',
          'mrp': data['mrp'] ?? 0,
          'seller_price': data['seller_price'] ?? 0,
          'product_photo': data['product_photo'] ?? '',
          'product_category': data['product_category'] ?? '',
          'flavor_name': data['flavor_name'] ?? '',
          'brand_name': data['brand_name'] ?? '',
          'container_name': data['container_name'] ?? '',
          'pack_name': data['pack_name'] ?? '',
        
        }, conflictAlgorithm: ConflictAlgorithm.replace);
        catalogSync++;
      }
      await catalogBatch.commit();
      print('catalog synced. $catalogSync');
      return catalogSync;
    } catch (e) {
      print('Error syncing catalog: $e');
      return 0;
    }
  }
  
  

  Future<List<Map<String, dynamic>>> getCatalog()  async {
    try {
      if (_database == null || !_database!.isOpen) {
        await init();
      }
      final List<Map<String, dynamic>> maps = await _database!.query(
        catalogTable,
        
      );
      
      if (maps.isNotEmpty) return maps.toList();
      
      var connectivityResult = await (Connectivity().checkConnectivity());
      if (connectivityResult != ConnectivityResult.none) {
       
    
        // Sync routes for the supervisor
        // Sync customers for assigned routes
        int syncResult = await _syncCatalog();
        if (syncResult == 0) {
          return [];
        } else {
          //re-fetch db after insert of customer data
          final List<Map<String, dynamic>> maps = await _database!.query(
            catalogTable,
          );
          if (maps.isNotEmpty) return maps.toList();
        }
      }
      return []; // Not found in local db and couldn't fetch from Firestore
    } catch (e) {
      
      return [];
    }
  }
 

  //get last version
  Future<String> getAppVersion() async {
    try {
      DocumentSnapshot snapshot = await FirebaseFirestore.instance
          .collection('app_versions_catalog')
          .doc('latest')
          .get();
    
      if (!snapshot.exists) return "";

      String latestVersion = snapshot['version'];
      return latestVersion;
    } catch (e) {
      return "";
    }
  }

}
