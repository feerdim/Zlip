import 'package:flutter_test/flutter_test.dart';
import 'package:zlip/core/math/reconciliation_engine.dart';
import 'package:zlip/core/math/split_engine.dart';
import 'package:zlip/data/models/bill.dart';
import 'package:zlip/features/ocr/grabfood_parser.dart';
import 'package:zlip/features/ocr/receipt_parser.dart';

OcrLine _line(
  String text, {
  required double left,
  required double top,
  double height = 36,
  double width = 320,
}) =>
    OcrLine(
      text: text,
      left: left,
      top: top,
      right: left + width,
      bottom: top + height,
    );

/// Fixtures modeled directly on the 3 real GrabFood screenshots in
/// `_brain/30_assets/samples/grabfood/` (1080x2400).
OcrPage _samplePage1() => OcrPage(
      width: 1080,
      height: 2400,
      lines: [
        _line('18 Des 2026, 10:41', left: 320, top: 180, width: 420),
        _line('No. Order (Pengemudi)', left: 40, top: 340, width: 420),
        _line('A-A7DF2DOGXWDSAV', left: 560, top: 342, width: 380),
        _line("Ciz n' Chic - Untar", left: 190, top: 500, width: 400),
        _line('GF-577 • Diantar', left: 190, top: 560, width: 360),
        _line('Jl. Letjen S. Parman No. 23, Tomang, Grogol Petam...', left: 120, top: 710, width: 880),
        _line('office', left: 120, top: 820, width: 120),
        _line('Catatan untuk pengemudi', left: 40, top: 960, width: 440),
        _line('tolong dititipkan di pos satpam', left: 40, top: 1015, width: 480),
        _line('Simpan grup agar mudah pesan bareng lagi nanti.', left: 80, top: 1180, width: 700),
        _line('Ringkasan pesanan bareng', left: 40, top: 1560, width: 480),
        _line('Sudah ambil makananmu?', left: 220, top: 1690, width: 480),
        _line('Kasih tahu ketua grup, agar semua anggota', left: 220, top: 1745, width: 620),
        _line('mendapatkan apa yang mereka pesan.', left: 220, top: 1795, width: 580),
        _line('Kamu: 1 hidangan', left: 40, top: 1920, width: 360),
        // Split qty and item name into two left OcrLines on same Y row.
        _line('1x', left: 40, top: 2020, width: 50),
        _line('Chic Schnitzel', left: 145, top: 2024, width: 290),
        _line('50.000', left: 890, top: 2022, width: 140),
        _line('mushroom', left: 145, top: 2080, width: 180),
        _line('blackpepper', left: 145, top: 2130, width: 210),
        _line('rice', left: 145, top: 2180, width: 90),
        _line('Andreas: 1 hidangan', left: 40, top: 2280, width: 380),
        // Bottom edge of Screenshot 1: Andreas item visible, notes clipped off.
        _line('1x', left: 40, top: 2350, width: 50),
        _line('Chic Steak', left: 145, top: 2352, width: 240),
        _line('51.500', left: 890, top: 2350, width: 140),
      ],
    );

OcrPage _samplePage2() => OcrPage(
      width: 1080,
      height: 2400,
      lines: [
        _line('18 Des 2026, 10:41', left: 320, top: 180, width: 420),
        // Orphan head: Kamu's item appears without its header.
        _line('1x', left: 40, top: 340, width: 50),
        _line('Chic Schnitzel', left: 145, top: 342, width: 290),
        _line('50.000', left: 890, top: 340, width: 140),
        _line('mushroom', left: 145, top: 398, width: 180),
        _line('blackpepper', left: 145, top: 448, width: 210),
        _line('rice', left: 145, top: 498, width: 90),
        _line('Andreas: 1 hidangan', left: 40, top: 610, width: 380),
        _line('1x', left: 40, top: 710, width: 50),
        _line('Chic Steak', left: 145, top: 712, width: 240),
        _line('51.500', left: 890, top: 710, width: 140),
        _line('barbeque', left: 145, top: 768, width: 180),
        _line('fries', left: 145, top: 818, width: 100),
        _line('Steven: 1 hidangan', left: 40, top: 930, width: 360),
        _line('1x', left: 40, top: 1030, width: 50),
        _line('Chic Schnitzel', left: 145, top: 1032, width: 290),
        _line('53.000', left: 890, top: 1030, width: 140),
        _line('mushroom', left: 145, top: 1088, width: 180),
        _line('fries', left: 145, top: 1138, width: 100),
        _line('listi: 1 hidangan', left: 40, top: 1250, width: 300),
        _line('1x', left: 40, top: 1350, width: 50),
        _line('Ayam Sambal Bawang+Ice teh Manis', left: 145, top: 1352, width: 640),
        _line('35.500', left: 890, top: 1350, width: 140),
        _line('Naufal Hanif I: 1 hidangan', left: 40, top: 1470, width: 460),
        _line('1x', left: 40, top: 1570, width: 50),
        _line('Chic Schnitzel', left: 145, top: 1572, width: 290),
        _line('53.000', left: 890, top: 1570, width: 140),
        _line('mushroom', left: 145, top: 1628, width: 180),
        _line('blackpepper', left: 145, top: 1678, width: 210),
        _line('fries', left: 145, top: 1728, width: 100),
        _line('Sukron Nurtad... (Ketua grup): 1 hidangan', left: 40, top: 1840, width: 720),
        _line('1x', left: 40, top: 1940, width: 50),
        _line('Chic Schnitzel', left: 145, top: 1942, width: 290),
        _line('50.000', left: 890, top: 1940, width: 140),
        _line('mushroom', left: 145, top: 1998, width: 180),
        _line('blackpepper', left: 145, top: 2048, width: 210),
        _line('rice', left: 145, top: 2098, width: 90),
        _line('Kurangi detail', left: 40, top: 2210, width: 250),
        _line('Subtotal', left: 40, top: 2330, width: 180),
        _line('Rp293.000', left: 820, top: 2330, width: 210),
      ],
    );

OcrPage _samplePage3() => OcrPage(
      width: 1080,
      height: 2400,
      lines: [
        _line('18 Des 2026, 10:41', left: 320, top: 180, width: 420),
        // Orphan head: Naufal's header clipped off above top edge.
        _line('1x', left: 40, top: 340, width: 50),
        _line('Chic Schnitzel', left: 145, top: 342, width: 290),
        _line('53.000', left: 890, top: 340, width: 140),
        _line('mushroom', left: 145, top: 398, width: 180),
        _line('blackpepper', left: 145, top: 448, width: 210),
        _line('fries', left: 145, top: 498, width: 100),
        _line('Sukron Nurtad... (Ketua grup): 1 hidangan', left: 40, top: 610, width: 720),
        _line('1x', left: 40, top: 710, width: 50),
        _line('Chic Schnitzel', left: 145, top: 712, width: 290),
        _line('50.000', left: 890, top: 710, width: 140),
        _line('mushroom', left: 145, top: 768, width: 180),
        _line('blackpepper', left: 145, top: 818, width: 210),
        _line('rice', left: 145, top: 868, width: 90),
        _line('Kurangi detail', left: 40, top: 990, width: 250),
        _line('Subtotal', left: 40, top: 1120, width: 180),
        _line('Rp293.000', left: 820, top: 1120, width: 210),
        _line('Ongkos kirim (i)', left: 40, top: 1190, width: 280),
        _line('13.000', left: 890, top: 1190, width: 140),
        _line('Biaya platform (i)', left: 40, top: 1260, width: 300),
        _line('2.000', left: 910, top: 1260, width: 120),
        _line('Rp10.000 off delivery', left: 110, top: 1330, width: 400),
        _line('-10.000', left: 870, top: 1330, width: 160),
        _line('46% off (up to Rp200.000)', left: 110, top: 1400, width: 480),
        _line('-134.780', left: 850, top: 1400, width: 180),
        _line('Up to 10% off Group Orders', left: 110, top: 1470, width: 500),
        _line('-29.300', left: 870, top: 1470, width: 160),
        _line('Total Harga', left: 40, top: 1610, width: 240),
        // OVO icon OCR artifact sitting next to the total price in right column.
        _line('O', left: 740, top: 1610, width: 45),
        _line('Rp133.920', left: 820, top: 1610, width: 210),
        _line('Jenis pemisahan tagihan', left: 40, top: 1690, width: 420),
        _line('Profil', left: 40, top: 1840, width: 120),
        _line('Pribadi', left: 890, top: 1840, width: 140),
        _line('Hubungi Grab', left: 400, top: 2240, width: 280),
      ],
    );

void main() {
  const parser = GrabFoodParser();

  group('GrabFoodParser (3 real sample screenshots)', () {
    test('parses 6 participants, 6 items, 2 fees, 3 discounts, and reconciles cleanly', () {
      final pages = [_samplePage1(), _samplePage2(), _samplePage3()];
      expect(parser.canParse(pages), isTrue);

      final receipt = parser.parse(pages, selfAliasName: 'Ferdian');

      expect(receipt.platform, PlatformSource.grabfood);
      expect(receipt.isGroupOrder, isTrue);
      expect(receipt.merchantName, "Ciz n' Chic - Untar");
      expect(receipt.orderDate, '2026-12-18');
      expect(receipt.receiptSubtotal, 293000);
      expect(receipt.finalTotal, 133920);

      expect(
        receipt.participantNames,
        [
          'Ferdian',
          'Andreas',
          'Steven',
          'listi',
          'Naufal Hanif I',
          'Sukron N.',
        ],
      );

      expect(receipt.items, hasLength(6));
      expect(receipt.items.fold<int>(0, (sum, i) => sum + i.totalPrice), 293000);
      expect(receipt.items[0].participantName, 'Ferdian');
      expect(receipt.items[0].name, 'Chic Schnitzel');
      expect(receipt.items[0].totalPrice, 50000);
      expect(receipt.items[0].notes, 'mushroom, blackpepper, rice');
      expect(receipt.items[1].participantName, 'Andreas');
      expect(receipt.items[1].name, 'Chic Steak');
      expect(receipt.items[1].totalPrice, 51500);
      expect(receipt.items[1].notes, 'barbeque, fries');
      expect(receipt.items[2].participantName, 'Steven');
      expect(receipt.items[2].totalPrice, 53000);
      expect(receipt.items[2].notes, 'mushroom, fries');
      expect(receipt.items[3].participantName, 'listi');
      expect(receipt.items[3].name, 'Ayam Sambal Bawang+Ice teh Manis');
      expect(receipt.items[3].totalPrice, 35500);
      expect(receipt.items[3].notes, isNull);
      expect(receipt.items[4].participantName, 'Naufal Hanif I');
      expect(receipt.items[4].totalPrice, 53000);
      expect(receipt.items[4].notes, 'mushroom, blackpepper, fries');
      expect(receipt.items[5].participantName, 'Sukron N.');
      expect(receipt.items[5].name, 'Chic Schnitzel');
      expect(receipt.items[5].totalPrice, 50000);
      expect(receipt.items[5].notes, 'mushroom, blackpepper, rice');

      final fees =
          receipt.adjustments.where((a) => a.type == AdjustmentType.fee).toList();
      final discounts = receipt.adjustments
          .where((a) => a.type == AdjustmentType.discount)
          .toList();
      expect(fees, hasLength(2));
      expect(fees[0].label, 'Ongkos kirim');
      expect(fees[0].amount, 13000);
      expect(fees[1].label, 'Biaya platform');
      expect(fees[1].amount, 2000);
      expect(discounts, hasLength(3));
      expect(discounts[0].label, 'Rp10.000 off delivery');
      expect(discounts[0].amount, 10000);
      expect(discounts[1].label, '46% off (up to Rp200.000)');
      expect(discounts[1].amount, 134780);
      expect(discounts[2].label, 'Up to 10% off Group Orders');
      expect(discounts[2].amount, 29300);

      // End-to-end check against Milestone 2 math engines.
      final participants = <Participant>[
        for (var i = 0; i < receipt.participantNames.length; i++)
          Participant(
            id: 'p$i',
            billId: 'b1',
            name: receipt.participantNames[i],
            sortOrder: i,
          ),
      ];
      final ownerIds = {for (final p in participants) p.name: p.id};
      final billItems = <BillItem>[
        for (var i = 0; i < receipt.items.length; i++)
          BillItem(
            id: 'i$i',
            billId: 'b1',
            participantId: ownerIds[receipt.items[i].participantName],
            name: receipt.items[i].name,
            notes: receipt.items[i].notes,
            quantity: receipt.items[i].quantity,
            totalPrice: receipt.items[i].totalPrice,
            sortOrder: i,
          ),
      ];
      final billAdjustments = <BillAdjustment>[
        for (var i = 0; i < receipt.adjustments.length; i++)
          BillAdjustment(
            id: 'a$i',
            billId: 'b1',
            label: receipt.adjustments[i].label,
            type: receipt.adjustments[i].type,
            amount: receipt.adjustments[i].amount,
            sortOrder: i,
          ),
      ];

      final recon = ReconciliationEngine.evaluate(
        items: billItems,
        adjustments: billAdjustments,
        receiptSubtotal: receipt.receiptSubtotal,
        finalTotal: receipt.finalTotal!,
      );
      expect(recon.isBalanced, isTrue);
      expect(recon.canCalculate, isTrue);

      final split = SplitEngine.calculate(
        participants: participants,
        items: billItems,
        finalTotal: receipt.finalTotal!,
      );
      expect(
        split.splits.map((s) => s.finalShare).toList(),
        [22854, 23539, 24225, 16226, 24225, 22854],
      );
      expect(split.collectedTotal, 133923);
    });

    test('produces identical result regardless of shuffled screenshot order', () {
      final orders = [
        [_samplePage3(), _samplePage1(), _samplePage2()],
        [_samplePage2(), _samplePage3(), _samplePage1()],
        [_samplePage2(), _samplePage1(), _samplePage3()],
      ];

      for (final pages in orders) {
        final receipt = parser.parse(pages, selfAliasName: 'Ferdian');
        expect(receipt.participantNames, hasLength(6));
        expect(receipt.items, hasLength(6));
        expect(receipt.adjustments, hasLength(5));
        expect(receipt.receiptSubtotal, 293000);
        expect(receipt.finalTotal, 133920);
        expect(receipt.items[1].notes, 'barbeque, fries');
      }
    });

    test('replaces Kamu/You only when alias is set and strips role suffixes', () {
      final englishPage = OcrPage(
        width: 1080,
        height: 2400,
        lines: [
          _line('You: 1 item', left: 40, top: 200, width: 260),
          _line('1x Burger', left: 40, top: 300, width: 200),
          _line('40.000', left: 890, top: 300, width: 140),
          _line('Budi (Group leader): 1 item', left: 40, top: 420, width: 520),
          _line('1x Fries', left: 40, top: 520, width: 180),
          _line('20.000', left: 890, top: 520, width: 140),
          _line('Sukron Nurtad… (Ketua grup): 1 hidangan', left: 40, top: 640, width: 700),
          _line('1x Salad', left: 40, top: 740, width: 180),
          _line('15.000', left: 890, top: 740, width: 140),
          _line('Ferdian...: 1 hidangan', left: 40, top: 860, width: 380),
          _line('1x Es Teh', left: 40, top: 960, width: 180),
          _line('5.000', left: 890, top: 960, width: 140),
          _line('Subtotal', left: 40, top: 1080, width: 180),
          _line('Rp80.000', left: 830, top: 1080, width: 200),
          _line('Total Harga', left: 40, top: 1160, width: 240),
          _line('Rp80.000', left: 830, top: 1160, width: 200),
        ],
      );

      final withoutAlias = parser.parse([englishPage]);
      expect(withoutAlias.participantNames, ['You', 'Budi', 'Sukron N.', 'Ferdian']);

      final withAlias = parser.parse([englishPage], selfAliasName: 'Ferdian');
      expect(withAlias.participantNames, ['Ferdian', 'Budi', 'Sukron N.']);
    });

    test('parses regular (non-group) order with unassigned items', () {
      final regularPage = OcrPage(
        width: 1080,
        height: 2400,
        lines: [
          _line('20 Des 2026, 12:10', left: 320, top: 180, width: 420),
          _line('No. Order', left: 40, top: 300, width: 200),
          _line('Kopi Kenangan - Slipi', left: 190, top: 440, width: 420),
          _line('GF-102 • Diantar', left: 190, top: 500, width: 320),
          _line('2x Kopi Kenangan Mantan', left: 40, top: 700, width: 480),
          _line('38.000', left: 890, top: 700, width: 140),
          _line('less sugar', left: 90, top: 755, width: 200),
          _line('1x Roti Coklat', left: 40, top: 860, width: 300),
          _line('15.000', left: 890, top: 860, width: 140),
          _line('Subtotal', left: 40, top: 1000, width: 180),
          _line('Rp53.000', left: 830, top: 1000, width: 200),
          _line('Ongkos kirim', left: 40, top: 1070, width: 260),
          _line('10.000', left: 890, top: 1070, width: 140),
          _line('Total Harga', left: 40, top: 1150, width: 240),
          _line('Rp63.000', left: 830, top: 1150, width: 200),
        ],
      );

      expect(parser.canParse([regularPage]), isTrue);
      final receipt = parser.parse([regularPage], selfAliasName: 'Ferdian');

      expect(receipt.isGroupOrder, isFalse);
      expect(receipt.participantNames, isEmpty);
      expect(receipt.merchantName, 'Kopi Kenangan - Slipi');
      expect(receipt.orderDate, '2026-12-20');
      expect(receipt.items, hasLength(2));
      expect(receipt.items.every((i) => i.participantName == null), isTrue);
      expect(receipt.items.every((i) => !i.isOrphanHead), isTrue);
      expect(receipt.items[0].quantity, 2);
      expect(receipt.items[0].notes, 'less sugar');
      expect(receipt.receiptSubtotal, 53000);
      expect(receipt.finalTotal, 63000);
    });

    test('rejects non-GrabFood and empty pages safely', () {
      expect(parser.canParse(const []), isFalse);
      final emptyReceipt = parser.parse(const []);
      expect(emptyReceipt.items, isEmpty);
      expect(emptyReceipt.finalTotal, isNull);

      final randomImage = OcrPage(
        width: 1080,
        height: 2400,
        lines: [
          _line('Hello world', left: 100, top: 200),
          _line('Random screenshot without receipt', left: 100, top: 300, width: 600),
        ],
      );
      expect(parser.canParse([randomImage]), isFalse);
      final parsed = parser.parse([randomImage]);
      expect(parsed.items, isEmpty);
      expect(parsed.receiptSubtotal, isNull);
      expect(parsed.finalTotal, isNull);
    });
  });
}
