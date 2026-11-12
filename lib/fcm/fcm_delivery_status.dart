/// Resultado de entrega FCM para um doc `notifications/{id}`.
/// Gravado em `fcmStatus` pelo worker Spark (`tool/fcm_push_worker.dart`).
enum FcmDeliveryStatus {
  pending,
  sent,
  failed,
  skipped;

  String get firestoreValue => name;

  static FcmDeliveryStatus? tryParse(String? raw) {
    return switch (raw) {
      'pending' => FcmDeliveryStatus.pending,
      'sent' => FcmDeliveryStatus.sent,
      'failed' => FcmDeliveryStatus.failed,
      'skipped' => FcmDeliveryStatus.skipped,
      _ => null,
    };
  }
}

/// Decide o status final após tentar enviar aos [tokenCount] devices.
///
/// - 0 tokens -> skipped
/// - pelo menos um sucesso -> sent
/// - tentou e nenhum sucesso -> failed
FcmDeliveryStatus resolveDeliveryStatus({
  required int tokenCount,
  required int successCount,
}) {
  if (tokenCount <= 0) {
    return FcmDeliveryStatus.skipped;
  }
  if (successCount > 0) {
    return FcmDeliveryStatus.sent;
  }
  return FcmDeliveryStatus.failed;
}
