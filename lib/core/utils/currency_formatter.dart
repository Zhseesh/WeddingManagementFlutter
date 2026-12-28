import 'package:flutter/services.dart';

class CurrencyFormatter {
  /// Format integer rupiah menjadi string dengan pemisah ribuan titik.
  /// Contoh: 1500000 -> "Rp 1.500.000"
  static String format(int amount) {
    final negative = amount < 0;
    final str = amount.abs().toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(str[i]);
    }
    return '${negative ? "-" : ""}Rp $buffer';
  }

  /// Format singkat untuk space terbatas (mis. center donut chart).
  /// Contoh:
  ///   57000000        -> "57Jt"
  ///   1500000         -> "1,5Jt"
  ///   5000000000      -> "5M"
  ///   500000          -> "500Rb"
  ///   500             -> "500"
  static String shortFormat(int amount) {
    if (amount == 0) return '0';
    final abs = amount.abs();
    final sign = amount < 0 ? '-' : '';

    String fmt(double v, String suffix) {
      final isWhole = v == v.truncateToDouble();
      final str = isWhole ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
      return '$sign${str.replaceAll('.', ',')}$suffix';
    }

    if (abs >= 1000000000000) return fmt(abs / 1000000000000, 'T');
    if (abs >= 1000000000) return fmt(abs / 1000000000, 'M');
    if (abs >= 1000000) return fmt(abs / 1000000, 'Jt');
    if (abs >= 1000) return fmt(abs / 1000, 'Rb');
    return '$sign$abs';
  }

  /// Parse string "1.500.000" atau "1500000" menjadi int.
  static int parse(String input) {
    final cleaned = input.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleaned.isEmpty) return 0;
    return int.tryParse(cleaned) ?? 0;
  }

  /// Format digit polos menjadi pemisah ribuan tanpa prefiks "Rp".
  /// Contoh: "1500000" -> "1.500.000".
  static String formatInput(String input) {
    final digits = input.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return '';
    final normalized = digits.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    final buffer = StringBuffer();
    for (int i = 0; i < normalized.length; i++) {
      if (i > 0 && (normalized.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(normalized[i]);
    }
    return buffer.toString();
  }
}

/// Input rupiah yang otomatis memberi pemisah ribuan saat diketik.
class CurrencyInputFormatter extends TextInputFormatter {
  const CurrencyInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final raw = newValue.text;
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length > 15) return oldValue;

    final formatted = CurrencyFormatter.formatInput(raw);
    if (formatted.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    final rawCursor =
        newValue.selection.isValid ? newValue.selection.baseOffset : raw.length;
    final clampedCursor = rawCursor.clamp(0, raw.length);
    final digitsBefore =
        raw.substring(0, clampedCursor).replaceAll(RegExp(r'[^0-9]'), '').length;

    var offset = formatted.length;
    if (digitsBefore == 0) {
      offset = 0;
    } else {
      var seen = 0;
      for (var i = 0; i < formatted.length; i++) {
        if (RegExp(r'[0-9]').hasMatch(formatted[i])) {
          seen++;
          if (seen == digitsBefore) {
            offset = i + 1;
            break;
          }
        }
      }
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}