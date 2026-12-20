import 'package:flutter_test/flutter_test.dart';
import 'package:zlip/core/utils/formatters.dart';

void main() {
  group('formatRupiah', () {
    test('formats zero, small, thousands, and millions', () {
      expect(formatRupiah(0), 'Rp0');
      expect(formatRupiah(500), 'Rp500');
      expect(formatRupiah(2000), 'Rp2.000');
      expect(formatRupiah(133920), 'Rp133.920');
      expect(formatRupiah(1250000), 'Rp1.250.000');
    });

    test('formats negative values', () {
      expect(formatRupiah(-10000), '-Rp10.000');
      expect(formatRupiah(-134780), '-Rp134.780');
    });

    test('respects showSign option', () {
      expect(formatRupiah(13000, showSign: true), '+Rp13.000');
      expect(formatRupiah(-10000, showSign: true), '-Rp10.000');
      expect(formatRupiah(0, showSign: true), 'Rp0');
    });
  });

  group('parseRupiah', () {
    test('parses GrabFood receipt price strings', () {
      expect(parseRupiah('Rp293.000'), 293000);
      expect(parseRupiah('Rp 133.920'), 133920);
      expect(parseRupiah('51.500'), 51500);
      expect(parseRupiah('-134.780'), -134780);
      expect(parseRupiah('-Rp10.000'), -10000);
      expect(parseRupiah('Rp -10.000'), -10000);
      expect(parseRupiah('+Rp13.000'), 13000);
      expect(parseRupiah('133,920'), 133920);
      expect(parseRupiah('50000'), 50000);
      expect(parseRupiah('0'), 0);
      expect(parseRupiah('-0'), 0);
    });

    test('returns null for empty or non-numeric strings', () {
      expect(parseRupiah(''), isNull);
      expect(parseRupiah('   '), isNull);
      expect(parseRupiah('Rp'), isNull);
      expect(parseRupiah('gratis'), isNull);
    });
  });

  group('date formatters', () {
    test('formats DateTime with Indonesian 3-letter month and padded day', () {
      expect(formatDateId(DateTime(2026, 12, 18)), '18 Des 2026');
      expect(formatDateId(DateTime(2026, 5, 9)), '09 Mei 2026');
      expect(formatDateId(DateTime(2026, 8, 1)), '01 Agu 2026');
      expect(formatDateId(DateTime(2026, 10, 25)), '25 Okt 2026');
    });

    test('formats ISO date string and falls back cleanly on invalid input', () {
      expect(formatIsoDateId('2026-12-18'), '18 Des 2026');
      expect(formatIsoDateId('2026-05-09'), '09 Mei 2026');
      expect(formatIsoDateId('bukan-tanggal'), 'bukan-tanggal');
    });

    test('serializes DateTime to ISO YYYY-MM-DD', () {
      expect(toIsoDate(DateTime(2026, 12, 18)), '2026-12-18');
      expect(toIsoDate(DateTime(2026, 5, 9)), '2026-05-09');
    });
  });
}
