import 'package:conecta_creche/fcm/fcm_delivery_status.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FcmDeliveryStatus.tryParse', () {
    test('parses known values', () {
      expect(FcmDeliveryStatus.tryParse('pending'), FcmDeliveryStatus.pending);
      expect(FcmDeliveryStatus.tryParse('sent'), FcmDeliveryStatus.sent);
      expect(FcmDeliveryStatus.tryParse('failed'), FcmDeliveryStatus.failed);
      expect(FcmDeliveryStatus.tryParse('skipped'), FcmDeliveryStatus.skipped);
    });

    test('unknown or null -> null', () {
      expect(FcmDeliveryStatus.tryParse(null), isNull);
      expect(FcmDeliveryStatus.tryParse(''), isNull);
      expect(FcmDeliveryStatus.tryParse('done'), isNull);
    });
  });

  group('resolveDeliveryStatus', () {
    test('no tokens -> skipped', () {
      expect(
        resolveDeliveryStatus(tokenCount: 0, successCount: 0),
        FcmDeliveryStatus.skipped,
      );
    });

    test('any success -> sent', () {
      expect(
        resolveDeliveryStatus(tokenCount: 3, successCount: 1),
        FcmDeliveryStatus.sent,
      );
    });

    test('all failed -> failed', () {
      expect(
        resolveDeliveryStatus(tokenCount: 2, successCount: 0),
        FcmDeliveryStatus.failed,
      );
    });
  });
}
