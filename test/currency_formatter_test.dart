import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weddingmanagementf/core/utils/currency_formatter.dart';

void main() {
  group('CurrencyFormatter.format', () {
    test('zero', () => expect(CurrencyFormatter.format(0), 'Rp 0'));
    test('thousands', () => expect(CurrencyFormatter.format(1500000), 'Rp 1.500.000'));
    test('negative', () => expect(CurrencyFormatter.format(-5000), '-Rp 5.000'));
  });
  group('CurrencyFormatter.parse', () {
    test('dotted', () => expect(CurrencyFormatter.parse('1.500.000'), 1500000));
    test('empty', () => expect(CurrencyFormatter.parse(''), 0));
    test('garbage', () => expect(CurrencyFormatter.parse('abc'), 0));
  });
  group('CurrencyFormatter.shortFormat', () {
    test('million', () => expect(CurrencyFormatter.shortFormat(1500000), '1,5Jt'));
    test('billion', () => expect(CurrencyFormatter.shortFormat(5000000000), '5M'));
  });
  group('CurrencyFormatter.formatInput', () {
    test('thousands', () => expect(CurrencyFormatter.formatInput('1500000'), '1.500.000'));
    test('strips leading zeros', () => expect(CurrencyFormatter.formatInput('0012000'), '12.000'));
    test('empty', () => expect(CurrencyFormatter.formatInput(''), ''));
  });
  group('CurrencyInputFormatter', () {
    const formatter = CurrencyInputFormatter();

    TextEditingValue apply(String text) => formatter.formatEditUpdate(
          const TextEditingValue(),
          TextEditingValue(
            text: text,
            selection: TextSelection.collapsed(offset: text.length),
          ),
        );

    test('formats while typing', () {
      expect(apply('1500000').text, '1.500.000');
    });
    test('ignores non-digits', () {
      expect(apply('12ab34').text, '1.234');
    });
    test('keeps empty input empty', () {
      expect(apply('abc').text, '');
    });
    test('keeps cursor at end when typing', () {
      final result = apply('1500');
      expect(result.text, '1.500');
      expect(result.selection.baseOffset, 5);
    });
  });
}