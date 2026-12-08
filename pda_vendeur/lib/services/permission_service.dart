// import 'package:permission_handler/permission_handler.dart';

// class AppPermissions {
//   static final List<Permission> permissions = [
//     Permission.location,
//     Permission.camera,
//     Permission.notification,
//   ];

//   static Future<bool> get allGranted async {
//     try {
//       for (final permission in permissions) {
//         final status = await permission.status;
//         if (!status.isGranted) {
//           return false;
//         }
//       }
//       return true;
//     } catch (e) {
//       print('Error checking permissions: $e');
//       return false;
//     }
//   }

//   static Future<bool> isGranted(Permission permission) async {
//     try {
//       final status = await permission.status;
//       return status.isGranted;
//     } catch (e) {
//       print('Error checking $permission: $e');
//       return false;
//     }
//   }
// }
