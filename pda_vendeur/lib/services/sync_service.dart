import 'dart:async';
import 'package:flutter/material.dart';
import 'package:pda_vendeur_flutter/services/data_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

/// Dispatcher pour les tâches en arrière-plan
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    if (task == SyncService.taskName) {
      await SyncService.handleDailySync();
    } else if (task.startsWith("retrySyncTask_")) {
      int attempt = int.tryParse(task.split("_").last) ?? 1;
      await SyncService.handleDailySync(retryAttempt: attempt);
    } else if (task == SyncService.resetTaskName) {
      await SyncService.resetDailySync();
    }
    return Future.value(true);
  });
}

class SyncService {
  static const String lastSyncKey = 'last_sync';
  static const String isSyncRunningKey = 'syncing';
  static const String retryCountKey = 'retry_count';
  static const String taskName = 'dailySyncTask';
  static const String resetTaskName = 'resetDailySync';
  static const int maxRetries = 4;

  // Notifier pour l'UI
  static final ValueNotifier<bool> isSyncingNotifier = ValueNotifier<bool>(false);

  static Future<void> init() async {
    await Workmanager().initialize(callbackDispatcher, isInDebugMode: true);
    isSyncingNotifier.value = await getIsSyncRunning();

    await Workmanager().registerPeriodicTask(
      taskName,
      taskName,
      frequency: const Duration(hours: 24),
      initialDelay: const Duration(seconds: 10),
      constraints: Constraints(networkType: NetworkType.connected),
    );

    await Workmanager().registerPeriodicTask(
      resetTaskName,
      resetTaskName,
      frequency: const Duration(hours: 24),
      initialDelay: _timeUntilMidnight(),
    );
  }

  @pragma('vm:entry-point')
  static Future<void> handleDailySync({int retryAttempt = 0}) async {
    final now = DateTime.now();
    if (!await _shouldSyncToday() || await getIsSyncRunning()) return;

    if (now.hour < 8) {
      final delay = DateTime(now.year, now.month, now.day, 8).difference(now);
      await Workmanager().registerOneOffTask("retrySyncTask_1", "retrySyncTask_1", initialDelay: delay);
      return;
    }

    if (!await _isOnline()) {
      if (retryAttempt < maxRetries) {
        await _setRetryCount(retryAttempt + 1);
        await Workmanager().registerOneOffTask(
          "retrySyncTask_${retryAttempt + 1}",
          "retrySyncTask_${retryAttempt + 1}",
          initialDelay: const Duration(hours: 1),
        );
      }
      return;
    }
    await _runSync();
  }

  static Future<void> _runSync() async {
    await setIsSyncRunning(true);
    try {
      var dataService = DataService();
      await dataService.init();
      await dataService.syncDataWithFirestore();
      await setLastSyncDate();
      print("Sync success");
    } catch (e) {
      print("Sync error: $e");
    } finally {
      await setIsSyncRunning(false);
    }
  }

  // --- Helpers ---
  static Future<bool> getIsSyncRunning() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(isSyncRunningKey) ?? false;
  }

  static Future<void> setIsSyncRunning(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(isSyncRunningKey, value);
    // On met à jour le notifier pour que l'UI réagisse
    isSyncingNotifier.value = value;
  }

  static Future<void> setLastSyncDate() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(lastSyncKey, DateTime.now().toIso8601String());
  }

  static Future<bool> _shouldSyncToday() async {
    final prefs = await SharedPreferences.getInstance();
    final lastSyncStr = prefs.getString(lastSyncKey);
    if (lastSyncStr == null) return true;
    final lastSyncDate = DateTime.tryParse(lastSyncStr);
    if (lastSyncDate == null) return true;
    final now = DateTime.now();
    return !(lastSyncDate.year == now.year && lastSyncDate.month == now.month && lastSyncDate.day == now.day);
  }

  static Future<void> resetDailySync() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(retryCountKey);
    await setIsSyncRunning(false);
  }

  static Duration _timeUntilMidnight() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day + 1).difference(now);
  }

  static Future<bool> _isOnline() async => true; // À remplacer par votre logique http si besoin
  static Future<void> _setRetryCount(int v) async => (await SharedPreferences.getInstance()).setInt(retryCountKey, v);
}

// --- EXEMPLE D'UTILISATION DANS VOTRE WIDGET UI ---
class SyncStatusWidget extends StatelessWidget {
  const SyncStatusWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: SyncService.isSyncingNotifier,
      builder: (context, isSyncing, child) {
        return IconButton(
          icon: isSyncing 
            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) 
            : const Icon(Icons.sync),
          onPressed: isSyncing ? null : () async {
            // Lancement manuel
            await SyncService.handleDailySync();
            if (!SyncService.isSyncingNotifier.value) {
               ScaffoldMessenger.of(context).showSnackBar(
                 const SnackBar(content: Text("Synchronisation terminée !"))
               );
            }
          },
        );
      },
    );
  }
}