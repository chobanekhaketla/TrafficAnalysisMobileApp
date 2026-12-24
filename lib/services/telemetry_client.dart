import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';
import '../config/app_config.dart';
import '../models/event_envelope.dart';
import '../generated/contracts.pb.dart';

/// Outcome of a send attempt, distinguishing failures worth retrying later
/// (rate-limited, network/server trouble) from failures that will never
/// succeed no matter how many times the outbox retries them.
enum SendResult { success, retryable, permanent }

class TelemetryClient {
  Future<SendResult> sendDetection(VehicleDetection detection) async {
    final envelope = EventEnvelope(
      eventType: 'VehicleDetected.v1',
      eventId: detection.eventId,
      idempotencyKey: const Uuid().v4(),
      producerId: AppConfig.producerId,
      correlationId: const Uuid().v4(),
      schemaVersion: 1,
      occurredAt: DateTime.now().toUtc().toIso8601String(),
      payload: base64Encode(detection.writeToBuffer()),
      contentType: 'application/x-protobuf',
    );

    return await sendEnvelope(envelope);
  }

  Future<SendResult> sendEnvelope(EventEnvelope envelope) async {
    final http.Response response;
    try {
      response = await http.post(
        Uri.parse('${AppConfig.baseUrl}/api/v1/telemetry'),
        headers: {
          'Content-Type': 'application/json',
          'X-Api-Key': AppConfig.apiKey,
        },
        body: jsonEncode(envelope.toJson()),
      );
    } catch (_) {
      // Network failure (no connectivity, timeout, DNS, etc.) — worth retrying.
      return SendResult.retryable;
    }

    if (response.statusCode == 202) return SendResult.success;

    if (response.statusCode == 429) {
      final body = jsonDecode(response.body);
      return body['accepted'] == true ? SendResult.success : SendResult.retryable;
    }

    // 400 (malformed envelope) and 401 (bad API key) will never succeed by
    // retrying the same request — requeuing them forever wastes battery and
    // storage. 5xx and anything else are treated as transient/retryable.
    if (response.statusCode == 400 || response.statusCode == 401) {
      return SendResult.permanent;
    }

    return SendResult.retryable;
  }
}
