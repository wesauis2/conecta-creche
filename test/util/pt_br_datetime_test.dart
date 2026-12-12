import 'package:conecta_creche/util/pt_br_datetime.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('date / time / dateTime pt-BR', () {
    final when = DateTime(2026, 8, 30, 14, 5);
    expect(PtBrDateTime.date(when), '30/08/2026');
    expect(PtBrDateTime.time(when), '14:05');
    expect(PtBrDateTime.dateTime(when), '30/08/2026 14:05');
  });

  test('dayKey yyyy-mm-dd -> dd/mm/yyyy', () {
    expect(PtBrDateTime.dayKey('2026-08-30'), '30/08/2026');
    expect(PtBrDateTime.dayKey('2026-9-1'), '01/09/2026');
  });

  test('timeFromMinutes', () {
    expect(PtBrDateTime.timeFromMinutes(8 * 60 + 30), '08:30');
  });
}
