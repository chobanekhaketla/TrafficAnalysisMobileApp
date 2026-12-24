class EventEnvelope {
  final String eventType;
  final String eventId;
  final String idempotencyKey;
  final String producerId;
  final String correlationId;
  final int schemaVersion;
  final String occurredAt;
  final String payload;
  final String contentType;

  EventEnvelope({
    required this.eventType,
    required this.eventId,
    required this.idempotencyKey,
    required this.producerId,
    required this.correlationId,
    required this.schemaVersion,
    required this.occurredAt,
    required this.payload,
    required this.contentType,
  });

  Map<String, dynamic> toJson() {
    return {
      'eventType': eventType,
      'eventId': eventId,
      'idempotencyKey': idempotencyKey,
      'producerId': producerId,
      'correlationId': correlationId,
      'schemaVersion': schemaVersion,
      'occurredAt': occurredAt,
      'payload': payload,
      'contentType': contentType,
    };
  }
}
