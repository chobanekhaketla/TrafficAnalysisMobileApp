import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Local, on-device record of what this phone attempted to send, so it can be
/// cross-referenced against what actually landed in the backend/dashboard.
enum DetectionLogStatus { queued, sent, retrying, failed }

class DetectionLogEntry {
  final String eventId;
  final String idempotencyKey;
  final String cameraId;
  final String vehicleType;
  final double confidence;
  final String occurredAt;
  DetectionLogStatus status;
  DateTime lastUpdated;

  DetectionLogEntry({
    required this.eventId,
    required this.idempotencyKey,
    required this.cameraId,
    required this.vehicleType,
    required this.confidence,
    required this.occurredAt,
    required this.status,
    required this.lastUpdated,
  });

  Map<String, dynamic> toJson() => {
        'eventId': eventId,
        'idempotencyKey': idempotencyKey,
        'cameraId': cameraId,
        'vehicleType': vehicleType,
        'confidence': confidence,
        'occurredAt': occurredAt,
        'status': status.name,
        'lastUpdated': lastUpdated.toIso8601String(),
      };

  factory DetectionLogEntry.fromJson(Map<String, dynamic> json) => DetectionLogEntry(
        eventId: json['eventId'] as String,
        idempotencyKey: json['idempotencyKey'] as String,
        cameraId: json['cameraId'] as String,
        vehicleType: json['vehicleType'] as String,
        confidence: (json['confidence'] as num).toDouble(),
        occurredAt: json['occurredAt'] as String,
        status: DetectionLogStatus.values.byName(json['status'] as String),
        lastUpdated: DateTime.parse(json['lastUpdated'] as String),
      );
}

class DetectionLogService {
  static const String _logKey = 'detectionLog';

  // Caps on-device storage growth — oldest entries fall off once exceeded.
  static const int _maxEntries = 500;

  // Same chained-Future serialization pattern as OutboxQueue, for the same
  // reason: without it, a queued entry written by logQueued() and a status
  // update from updateStatus() racing each other could clobber one another's
  // read-modify-write cycle against SharedPreferences.
  Future<void> _lock = Future.value();

  Future<T> _synchronized<T>(Future<T> Function() task) {
    final previous = _lock;
    final completer = Completer<void>();
    _lock = completer.future;
    return previous.then((_) => task()).whenComplete(completer.complete);
  }

  Future<void> logQueued({
    required String eventId,
    required String idempotencyKey,
    required String cameraId,
    required String vehicleType,
    required double confidence,
    required String occurredAt,
  }) {
    return _synchronized(() async {
      final prefs = await SharedPreferences.getInstance();
      final entries = _readEntries(prefs);
      entries.insert(
        0,
        DetectionLogEntry(
          eventId: eventId,
          idempotencyKey: idempotencyKey,
          cameraId: cameraId,
          vehicleType: vehicleType,
          confidence: confidence,
          occurredAt: occurredAt,
          status: DetectionLogStatus.queued,
          lastUpdated: DateTime.now(),
        ),
      );
      await _writeEntries(prefs, entries.take(_maxEntries).toList());
    });
  }

  Future<void> updateStatus(String idempotencyKey, DetectionLogStatus status) {
    return _synchronized(() async {
      final prefs = await SharedPreferences.getInstance();
      final entries = _readEntries(prefs);
      final index = entries.indexWhere((e) => e.idempotencyKey == idempotencyKey);
      if (index == -1) return;
      entries[index].status = status;
      entries[index].lastUpdated = DateTime.now();
      await _writeEntries(prefs, entries);
    });
  }

  Future<List<DetectionLogEntry>> getEntries() {
    return _synchronized(() async {
      final prefs = await SharedPreferences.getInstance();
      return _readEntries(prefs);
    });
  }

  Future<void> clear() {
    return _synchronized(() async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_logKey);
    });
  }

  /// Writes the current log to a timestamped JSON file under the app's
  /// external storage directory (browsable via a file manager under
  /// `Android/data/{package}/files` without needing extra permissions) and
  /// returns the full file path so the caller can show it to the user.
  Future<String> exportToFile() async {
    final entries = await getEntries();
    final dir = await getExternalStorageDirectory() ?? await getApplicationDocumentsDirectory();
    final timestamp = DateTime.now().toIso8601String().replaceAll(RegExp(r'[:.]'), '-');
    final file = File('${dir.path}/detection_log_$timestamp.json');
    final jsonList = entries.map((e) => e.toJson()).toList();
    await file.writeAsString(const JsonEncoder.withIndent('  ').convert(jsonList));
    return file.path;
  }

  List<DetectionLogEntry> _readEntries(SharedPreferences prefs) {
    final raw = prefs.getStringList(_logKey) ?? [];
    return raw
        .map((s) => DetectionLogEntry.fromJson(jsonDecode(s) as Map<String, dynamic>))
        .toList();
  }

  Future<void> _writeEntries(SharedPreferences prefs, List<DetectionLogEntry> entries) {
    return prefs.setStringList(
      _logKey,
      entries.map((e) => jsonEncode(e.toJson())).toList(),
    );
  }
}
