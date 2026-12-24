import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../models/event_envelope.dart';
import 'telemetry_client.dart';
import 'detection_log_service.dart';

class OutboxQueue {
  static const String _queueKey = 'outboxQueue';
  final TelemetryClient _client;
  final DetectionLogService _log;

  // Serializes every read-modify-write cycle against the persisted queue.
  // Without this, a burst of enqueue() calls from one capture can race a
  // concurrent processQueue() flush: processQueue() snapshots the queue at
  // the start and overwrites it wholesale at the end, so an item added
  // mid-flush can be silently wiped out by that stale write-back.
  Future<void> _lock = Future.value();

  OutboxQueue(this._client, this._log) {
    Connectivity().onConnectivityChanged.listen((List<ConnectivityResult> results) {
      if (!results.contains(ConnectivityResult.none)) {
        processQueue();
      }
    });
  }

  Future<T> _synchronized<T>(Future<T> Function() task) {
    final previous = _lock;
    final completer = Completer<void>();
    _lock = completer.future;
    return previous.then((_) => task()).whenComplete(completer.complete);
  }

  Future<void> enqueue(EventEnvelope envelope) async {
    await _synchronized(() async {
      final prefs = await SharedPreferences.getInstance();
      final queue = prefs.getStringList(_queueKey) ?? [];
      queue.add(jsonEncode(envelope.toJson()));
      await prefs.setStringList(_queueKey, queue);
    });
    processQueue();
  }

  Future<void> processQueue() {
    return _synchronized(() async {
      final prefs = await SharedPreferences.getInstance();
      final queue = prefs.getStringList(_queueKey) ?? [];

      if (queue.isEmpty) return;

      // Attempt to send items
      List<String> remainingQueue = [];
      for (String itemStr in queue) {
        Map<String, dynamic>? json;
        try {
          json = jsonDecode(itemStr) as Map<String, dynamic>;
          final envelope = EventEnvelope(
            eventType: json['eventType'],
            eventId: json['eventId'],
            idempotencyKey: json['idempotencyKey'],
            producerId: json['producerId'],
            correlationId: json['correlationId'],
            schemaVersion: json['schemaVersion'],
            occurredAt: json['occurredAt'],
            payload: json['payload'],
            contentType: json['contentType'],
          );

          final result = await _client.sendEnvelope(envelope);
          switch (result) {
            case SendResult.success:
              await _log.updateStatus(envelope.idempotencyKey, DetectionLogStatus.sent);
              break;
            case SendResult.retryable:
              remainingQueue.add(itemStr);
              await _log.updateStatus(envelope.idempotencyKey, DetectionLogStatus.retrying);
              break;
            case SendResult.permanent:
              // Retrying a malformed envelope or a bad API key can never
              // succeed, so it's dropped from the queue, not requeued.
              await _log.updateStatus(envelope.idempotencyKey, DetectionLogStatus.failed);
              break;
          }
        } catch (e) {
          remainingQueue.add(itemStr);
          final idempotencyKey = json?['idempotencyKey'] as String?;
          if (idempotencyKey != null) {
            await _log.updateStatus(idempotencyKey, DetectionLogStatus.retrying);
          }
        }
      }

      await prefs.setStringList(_queueKey, remainingQueue);
    });
  }
}
