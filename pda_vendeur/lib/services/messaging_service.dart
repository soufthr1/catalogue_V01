// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:firebase_messaging/firebase_messaging.dart';

// class FirebaseMessagingService {
//   static final FirebaseMessaging _messaging = FirebaseMessaging.instance;

//   static Future<void> initialize() async {
//     try {
//       // Auth anonyme (modifiez ici pour une auth Office 365 si besoin)
//       //await FirebaseAuth.instance.signInAnonymously();

//       // Autorisation des notifications
//       // will be handled in app request notif page
//       //await _messaging.requestPermission();

//       // Obtenir et enregistrer le token FCM
//       final token = await _messaging.getToken();
//       final user = FirebaseAuth.instance.currentUser;

//       if (token != null && user != null) {
//         await _saveTokenToFirestore(user.uid, token, user.email ?? "");
//       }

//       // Sur rafraîchissement de token
//       _messaging.onTokenRefresh.listen((newToken) async {
//         final user = FirebaseAuth.instance.currentUser;
//         if (user != null) {
//           await _saveTokenToFirestore(user.uid, newToken, user.email ?? "");
//         }
//       });

//       // Notifications en avant-plan
//       FirebaseMessaging.onMessage.listen((message) {
//         print('Nouveau message : ${message.notification?.title}');
//       });

//       FirebaseMessaging.onMessageOpenedApp.listen((message) {
//         print('Message ouvert depuis background : ${message.data}');
//       });
//     } catch (e) {
//       print('Erreur FirebaseMessagingService: $e');
//     }
//   }

//   static Future<void> _saveTokenToFirestore(
//     String uid,
//     String token,
//     String email,
//   ) async {
//     final doc = FirebaseFirestore.instance
//         .collection('user_fcm_tokens')
//         .doc(uid);
//     await doc.set({
//       'fcm': token,
//       'userId': uid,
//       'email': email,
//       'timestamp': FieldValue.serverTimestamp(),
//     }, SetOptions(merge: true));
//   }
// }
