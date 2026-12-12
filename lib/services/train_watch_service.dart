import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../models/vehicle.dart';
import '../utils/formatters.dart';
import 'irail_api_service.dart';
import 'irail_language.dart';

/// Watches a train and keeps a live local notification updated every 2 minutes
/// (Android: `NotifJobWorker` + `Utils.createNotif`).
class TrainWatchService extends ChangeNotifier {
  TrainWatchService._();
  static final instance = TrainWatchService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  final Map<String, Timer> _timers = {};
  bool _initialized = false;

  bool isWatching(String vehicleId) =>
      _timers.containsKey(_normalizeId(vehicleId));

  String _normalizeId(String id) => id.replaceFirst('BE.NMBS.', '');

  int _notifId(String cleanId) => cleanId.hashCode & 0x7fffffff;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    _initialized = true;
    try {
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwin = DarwinInitializationSettings();
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: android,
          iOS: darwin,
          macOS: darwin,
        ),
      );
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        await _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestNotificationsPermission();
      }
    } catch (_) {}
  }

  Future<bool> toggleWatch({
    required VehicleResponse vehicle,
    required IrailApiService api,
    required IrailLanguage language,
  }) async {
    final cleanId = _normalizeId(
      vehicle.id.isNotEmpty ? vehicle.id : (vehicle.vehicleInfo?.name ?? ''),
    );
    if (isWatching(cleanId)) {
      await stopWatch(cleanId);
      return false;
    }

    await _ensureInitialized();
    await _showNotification(vehicle, cleanId);

    _timers[cleanId]?.cancel();
    _timers[cleanId] = Timer.periodic(const Duration(minutes: 2), (_) async {
      try {
        final latest = await api.getVehicle(cleanId, language: language);
        if (latest.hasArrived) {
          await stopWatch(cleanId);
          return;
        }
        await _showNotification(latest, cleanId);
      } catch (_) {}
    });
    notifyListeners();
    return true;
  }

  Future<void> stopWatch(String vehicleId) async {
    final cleanId = _normalizeId(vehicleId);
    _timers.remove(cleanId)?.cancel();
    try {
      await _plugin.cancel(id: _notifId(cleanId));
    } catch (_) {}
    notifyListeners();
  }

  Future<void> _showNotification(
    VehicleResponse vehicle,
    String cleanId,
  ) async {
    final name = vehicle.vehicleInfo?.shortName ?? formatTrainName(cleanId);
    final maxDelay = vehicle.currentMaxDelayMinutes;
    final title = maxDelay > 0 ? "$name · +$maxDelay'" : name;

    final upcoming = vehicle.stops.where((s) => !s.left).take(5).toList();
    final lines = <String>[
      for (final s in upcoming)
        '${formatClock(s.time)}${s.delayMinutes > 0 ? " +${s.delayMinutes}'" : ''} · ${s.station}${s.platform.isNotEmpty ? ' (Pl. ${s.platform})' : ''}',
    ];
    final summary = lines.isNotEmpty ? lines.first : 'Suivi en direct';

    try {
      await _plugin.show(
        id: _notifId(cleanId),
        title: title,
        body: summary,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            'TRAIN_WATCH',
            'Suivi des trains',
            channelDescription: 'Retards et quais en direct pour vos trains suivis',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
            ongoing: true,
            onlyAlertOnce: true,
            styleInformation: lines.length > 1
                ? InboxStyleInformation(
                    lines,
                    contentTitle: title,
                    summaryText: '${upcoming.length} prochains arrêts',
                  )
                : null,
          ),
          iOS: const DarwinNotificationDetails(),
        ),
      );
    } catch (_) {}
  }
}
