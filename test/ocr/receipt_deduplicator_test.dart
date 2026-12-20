import 'package:flutter_test/flutter_test.dart';
import 'package:zlip/data/models/bill.dart';
import 'package:zlip/data/models/parsed_receipt.dart';
import 'package:zlip/features/ocr/receipt_deduplicator.dart';
import 'package:zlip/features/ocr/receipt_parser.dart';

void main() {
  group('ReceiptDeduplicator', () {
    test('merges orphanHead overlap, inherits owner, and keeps longer notes', () {
      const page1 = ParsedPage(
        platform: PlatformSource.grabfood,
        hasOrderHeader: true,
        merchantName: 'Warung Test',
        isGroupOrder: true,
        items: [
          ParsedItem(
            name: 'Chic Schnitzel',
            notes: 'mushroom, blackpepper, rice',
            quantity: 1,
            totalPrice: 50000,
            participantName: 'Ferdian',
          ),
          ParsedItem(
            name: 'Chic Steak',
            notes: 'barbeque',
            quantity: 1,
            totalPrice: 51500,
            participantName: 'Andreas',
          ),
        ],
      );
      const page2 = ParsedPage(
        platform: PlatformSource.grabfood,
        isGroupOrder: true,
        items: [
          ParsedItem(
            name: 'Chic Steak',
            notes: 'barbeque, fries',
            quantity: 1,
            totalPrice: 51500,
            participantName: null,
            isOrphanHead: true,
          ),
          ParsedItem(
            name: 'Ayam Sambal',
            quantity: 1,
            totalPrice: 35500,
            participantName: 'listi',
          ),
        ],
        receiptSubtotal: 137000,
        finalTotal: 137000,
      );

      final result = ReceiptDeduplicator.merge([page1, page2]);

      expect(result.items, hasLength(3));
      expect(result.items[1].participantName, 'Andreas');
      expect(result.items[1].isOrphanHead, isFalse);
      expect(result.items[1].notes, 'barbeque, fries');
    });

    test('does not merge identical items owned by two different participants', () {
      const page1 = ParsedPage(
        platform: PlatformSource.grabfood,
        hasOrderHeader: true,
        isGroupOrder: true,
        items: [
          ParsedItem(
            name: 'Chic Schnitzel',
            notes: 'mushroom, blackpepper, rice',
            quantity: 1,
            totalPrice: 50000,
            participantName: 'Ferdian',
          ),
        ],
      );
      const page2 = ParsedPage(
        platform: PlatformSource.grabfood,
        isGroupOrder: true,
        items: [
          ParsedItem(
            name: 'Chic Schnitzel',
            notes: 'mushroom, blackpepper, rice',
            quantity: 1,
            totalPrice: 50000,
            participantName: 'Sukron',
          ),
        ],
        finalTotal: 100000,
      );

      final result = ReceiptDeduplicator.merge([page1, page2]);

      expect(result.items, hasLength(2));
      expect(result.participantNames, ['Ferdian', 'Sukron']);

      const sukronA = ParsedItem(
        name: 'Chic Schnitzel',
        quantity: 1,
        totalPrice: 50000,
        participantName: 'Sukron A.',
      );
      const sukronB = ParsedItem(
        name: 'Chic Schnitzel',
        quantity: 1,
        totalPrice: 50000,
        participantName: 'Sukron B.',
      );
      expect(ReceiptDeduplicator.itemsMatch(sukronA, sukronB), isFalse);
    });

    test('applies 0.85 fuzzy name similarity threshold for OCR typos', () {
      const typoA = ParsedItem(
        name: 'Chic Schnitzel',
        quantity: 1,
        totalPrice: 50000,
        participantName: 'Ferdian',
      );
      const typoB = ParsedItem(
        name: 'Chic Schnitzet',
        quantity: 1,
        totalPrice: 50000,
        isOrphanHead: true,
      );
      const different = ParsedItem(
        name: 'Chic Steak',
        quantity: 1,
        totalPrice: 50000,
        isOrphanHead: true,
      );

      expect(ReceiptDeduplicator.itemsMatch(typoA, typoB), isTrue);
      expect(ReceiptDeduplicator.itemsMatch(typoA, different), isFalse);
    });

    test('orders 4 shuffled pages and picks complete financial block', () {
      const p1 = ParsedPage(
        platform: PlatformSource.grabfood,
        hasOrderHeader: true,
        merchantName: 'Resto 4',
        isGroupOrder: true,
        items: [
          ParsedItem(name: 'Item A', quantity: 1, totalPrice: 10000, participantName: 'A'),
          ParsedItem(name: 'Item B', quantity: 1, totalPrice: 20000, participantName: 'B'),
        ],
      );
      const p2 = ParsedPage(
        platform: PlatformSource.grabfood,
        isGroupOrder: true,
        items: [
          ParsedItem(name: 'Item B', quantity: 1, totalPrice: 20000, isOrphanHead: true),
          ParsedItem(name: 'Item C', quantity: 1, totalPrice: 30000, participantName: 'C'),
        ],
      );
      const p3 = ParsedPage(
        platform: PlatformSource.grabfood,
        isGroupOrder: true,
        items: [
          ParsedItem(name: 'Item C', quantity: 1, totalPrice: 30000, isOrphanHead: true),
          ParsedItem(name: 'Item D', quantity: 1, totalPrice: 40000, participantName: 'D'),
        ],
        receiptSubtotal: 100000,
      );
      const p4 = ParsedPage(
        platform: PlatformSource.grabfood,
        isGroupOrder: true,
        items: [
          ParsedItem(name: 'Item D', quantity: 1, totalPrice: 40000, isOrphanHead: true),
        ],
        receiptSubtotal: 100000,
        adjustments: [
          ParsedAdjustment(label: 'Ongkos kirim', type: AdjustmentType.fee, amount: 5000),
        ],
        finalTotal: 105000,
      );

      final result = ReceiptDeduplicator.merge([p3, p4, p2, p1]);

      expect(result.items.map((i) => i.name).toList(), [
        'Item A',
        'Item B',
        'Item C',
        'Item D',
      ]);
      expect(result.participantNames, ['A', 'B', 'C', 'D']);
      expect(result.adjustments, hasLength(1));
      expect(result.finalTotal, 105000);
    });
  });
}
