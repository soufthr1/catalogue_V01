// import 'package:awesome_notifications/awesome_notifications.dart';

// class NotificationService {
//   static Future<void> init() async {
//     await AwesomeNotifications().initialize(
//       null, // icône par défaut : '@mipmap/ic_launcher'
//       [
//         NotificationChannel(
//           channelKey: 'sync_channel',
//           channelName: 'Notifications de synchronisation',
//           channelDescription:
//               'Notifications lorsque la synchronisation démarre ou se termine',
//           importance: NotificationImportance.High,
//         ),
//       ],
//     );
//   }

//   static Future<void> showNotification({
//     required String title,
//     required String body,
//   }) async {
//     await AwesomeNotifications().createNotification(
//       content: NotificationContent(
//         id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
//         channelKey: 'sync_channel',
//         title: title,
//         body: body,
//       ),
//     );
//   }
// }
