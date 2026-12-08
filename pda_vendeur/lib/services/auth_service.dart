// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:flutter/foundation.dart';

// class AuthService {
//   final FirebaseAuth firebaseAuth = FirebaseAuth.instance;

//   /// Get auth state changes
//   Stream<User?> get authStateChanges => firebaseAuth.authStateChanges();

//   /// Get current user
//   User? get currentUser => firebaseAuth.currentUser;

//   String? get currentUserEmail => firebaseAuth.currentUser?.email;

//   final String clientId = '5fa79187-0dfd-4ac1-8570-26f4577d4b78';
//   final String redirectUrl =
//       'msauth://com.varunmaroc.supervisor.vbm_supervisor/DQ2DtAh130wizFKQL%2Bf3pmC64ns%3D';
//   //final redirectUrl = 'msauth://com.varunmaroc.vbmapp.vbpamm/';
//   final String issuer = 'https://login.microsoftonline.com/common/v2.0';
//   final List<String> _scopes = ['openid', 'profile', 'email'];

//   /// Sign out
//   Future<void> signOut() async {
//     await firebaseAuth.signOut();
//   }

//   Future<UserCredential?> signInWithMicrosoft() async {
//     try {
//       return await firebaseAuth.signInWithProvider(MicrosoftAuthProvider());
//     } catch (e) {
//       print('Microsoft sign-in error: $e');
//       rethrow;
//     }
//   }

//   Future<UserCredential> signInWithMicrosoft2() async {
//     final microsoftProvider = MicrosoftAuthProvider();
//     if (kIsWeb) {
//       return await FirebaseAuth.instance.signInWithPopup(microsoftProvider);
//     } else {
//       return await FirebaseAuth.instance.signInWithProvider(microsoftProvider);
//     }
//   }

//   Future<UserCredential?> signInWithMicrosoft365() async {
//     try {
//       print(">> Initializing Microsoft Auth");
//       final provider = OAuthProvider("microsoft.com");

//       provider
//         ..addScope("User.Read")
//         ..addScope("email")
//         ..setCustomParameters({'prompt': 'select_account'});

//       print(">> Starting sign-in...");
//       final userCredential = await firebaseAuth.signInWithProvider(provider);

//       print(">> Sign-in complete: ${userCredential.user?.email}");

//       return userCredential;
//     } catch (e, stack) {
//       print(" Sign-in error: $e");
//       print(" Sign-in error Stack: $stack");
//       return null;
//     }
//   }
// }
