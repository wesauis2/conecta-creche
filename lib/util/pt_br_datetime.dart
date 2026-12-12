/// Formatação de data/hora em pt-BR para exibição na UI.
///
/// Padrão do app: `dd/mm/yyyy hh:mm`. Chaves civis `yyyy-mm-dd` viram
/// `dd/mm/yyyy`. Não altera persistência (continua ISO / dayKey).
abstract final class PtBrDateTime {
  static String _two(int n) => n.toString().padLeft(2, '0');

  /// `dd/mm/yyyy`
  static String date(DateTime when) {
    return '${_two(when.day)}/${_two(when.month)}/${when.year}';
  }

  /// `hh:mm`
  static String time(DateTime when) {
    return '${_two(when.hour)}:${_two(when.minute)}';
  }

  /// `dd/mm/yyyy hh:mm`
  static String dateTime(DateTime when) => '${date(when)} ${time(when)}';

  /// Converte dayKey `yyyy-mm-dd` -> `dd/mm/yyyy`.
  static String dayKey(String key) {
    final parts = key.split('-');
    if (parts.length != 3) {
      return key;
    }
    final y = parts[0];
    final m = parts[1].padLeft(2, '0');
    final d = parts[2].padLeft(2, '0');
    return '$d/$m/$y';
  }

  /// Minutos desde meia-noite -> `hh:mm`.
  static String timeFromMinutes(num minutes) {
    final total = minutes.round().clamp(0, 24 * 60 - 1);
    return '${_two(total ~/ 60)}:${_two(total % 60)}';
  }
}
