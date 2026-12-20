import 'package:flutter_test/flutter_test.dart';
import 'package:zlip/core/math/split_engine.dart';
import 'package:zlip/data/models/bill.dart';

Participant _participant(String id, String name, int sortOrder) => Participant(
      id: id,
      billId: 'bill-1',
      name: name,
      sortOrder: sortOrder,
    );

BillItem _item(String id, String? participantId, int price) => BillItem(
      id: id,
      billId: 'bill-1',
      participantId: participantId,
      name: 'Item $id',
      totalPrice: price,
    );

void main() {
  group('SplitEngine', () {
    test('matches GrabFood sample ceiling split exactly', () {
      final participants = [
        _participant('p1', 'Ferdian', 0),
        _participant('p2', 'Andreas', 1),
        _participant('p3', 'Budi', 2),
        _participant('p4', 'Citra', 3),
        _participant('p5', 'Dina', 4),
        _participant('p6', 'Sukron', 5),
      ];
      final items = [
        _item('i1', 'p1', 50000),
        _item('i2', 'p2', 51500),
        _item('i3', 'p3', 53000),
        _item('i4', 'p4', 35500),
        _item('i5', 'p5', 53000),
        _item('i6', 'p6', 50000),
      ];

      final result = SplitEngine.calculate(
        participants: participants,
        items: items,
        finalTotal: 133920,
      );

      expect(result.itemsSubtotal, 293000);
      expect(result.finalTotal, 133920);
      expect(
        result.splits.map((s) => s.finalShare).toList(),
        [22854, 23539, 24225, 16226, 24225, 22854],
      );
      expect(result.collectedTotal, 133923);
      expect(result.roundingSurplus, 3);
    });

    test('does not increment by +1 when division is exact', () {
      final equalSplit = SplitEngine.calculate(
        participants: [_participant('p1', 'A', 0), _participant('p2', 'B', 1)],
        items: [_item('i1', 'p1', 50000), _item('i2', 'p2', 50000)],
        finalTotal: 80000,
      );

      expect(equalSplit.splits.map((s) => s.finalShare).toList(), [40000, 40000]);
      expect(equalSplit.collectedTotal, 80000);
      expect(equalSplit.roundingSurplus, 0);

      final ratioSplit = SplitEngine.calculate(
        participants: [_participant('p1', 'A', 0), _participant('p2', 'B', 1)],
        items: [_item('i1', 'p1', 10000), _item('i2', 'p2', 20000)],
        finalTotal: 60000,
      );

      expect(ratioSplit.splits.map((s) => s.finalShare).toList(), [20000, 40000]);
      expect(ratioSplit.collectedTotal, 60000);
      expect(ratioSplit.roundingSurplus, 0);
    });

    test('aggregates multiple items per participant before rounding once', () {
      final result = SplitEngine.calculate(
        participants: [_participant('p1', 'A', 0), _participant('p2', 'B', 1)],
        items: [
          _item('i1', 'p1', 10000),
          _item('i2', 'p1', 10000),
          _item('i3', 'p2', 10000),
        ],
        finalTotal: 10000,
      );

      expect(result.splits[0].itemsSubtotal, 20000);
      expect(result.splits[0].finalShare, 6667);
      expect(result.splits[1].finalShare, 3334);
      expect(result.collectedTotal, 10001);
      expect(result.roundingSurplus, 1);
    });

    test('handles finalTotal zero or negative', () {
      final participants = [_participant('p1', 'A', 0), _participant('p2', 'B', 1)];
      final items = [_item('i1', 'p1', 25000), _item('i2', 'p2', 25000)];

      final zeroTotal = SplitEngine.calculate(
        participants: participants,
        items: items,
        finalTotal: 0,
      );
      expect(zeroTotal.splits.map((s) => s.finalShare).toList(), [0, 0]);
      expect(zeroTotal.collectedTotal, 0);
      expect(zeroTotal.roundingSurplus, 0);

      final negativeTotal = SplitEngine.calculate(
        participants: participants,
        items: items,
        finalTotal: -5000,
      );
      expect(negativeTotal.splits.map((s) => s.finalShare).toList(), [0, 0]);
      expect(negativeTotal.collectedTotal, 0);
      expect(negativeTotal.roundingSurplus, 0);
    });

    test('handles itemsSubtotal zero and zero-subtotal participants', () {
      final participants = [_participant('p1', 'A', 0), _participant('p2', 'B', 1)];

      final emptyItems = SplitEngine.calculate(
        participants: participants,
        items: const [],
        finalTotal: 50000,
      );
      expect(emptyItems.itemsSubtotal, 0);
      expect(emptyItems.splits.map((s) => s.finalShare).toList(), [0, 0]);
      expect(emptyItems.collectedTotal, 0);

      final zeroPriced = SplitEngine.calculate(
        participants: participants,
        items: [_item('i1', 'p1', 0), _item('i2', 'p2', 0)],
        finalTotal: 50000,
      );
      expect(zeroPriced.itemsSubtotal, 0);
      expect(zeroPriced.splits.map((s) => s.finalShare).toList(), [0, 0]);

      final oneZeroOwner = SplitEngine.calculate(
        participants: participants,
        items: [_item('i1', 'p1', 30000)],
        finalTotal: 25000,
      );
      expect(oneZeroOwner.splits[0].finalShare, 25000);
      expect(oneZeroOwner.splits[1].finalShare, 0);
      expect(oneZeroOwner.collectedTotal, 25000);
    });

    test('distributes 100% of finalTotal under surcharge/soft-warning', () {
      final result = SplitEngine.calculate(
        participants: [_participant('p1', 'A', 0), _participant('p2', 'B', 1)],
        items: [_item('i1', 'p1', 20000), _item('i2', 'p2', 30000)],
        finalTotal: 67500,
      );

      expect(result.splits.map((s) => s.finalShare).toList(), [27000, 40500]);
      expect(result.collectedTotal, greaterThanOrEqualTo(67500));
    });
  });
}
