import 'package:flutter_test/flutter_test.dart';
import 'package:zlip/core/math/reconciliation_engine.dart';
import 'package:zlip/data/models/bill.dart';

BillItem _item(String id, String? participantId, int price) => BillItem(
      id: id,
      billId: 'bill-1',
      participantId: participantId,
      name: 'Item $id',
      totalPrice: price,
    );

BillAdjustment _adj(String id, AdjustmentType type, int amount) =>
    BillAdjustment(
      id: id,
      billId: 'bill-1',
      label: id,
      type: type,
      amount: amount,
    );

void main() {
  group('ReconciliationEngine', () {
    final grabFoodItems = [
      _item('i1', 'p1', 50000),
      _item('i2', 'p2', 51500),
      _item('i3', 'p3', 53000),
      _item('i4', 'p4', 35500),
      _item('i5', 'p5', 53000),
      _item('i6', 'p6', 50000),
    ];

    final grabFoodAdjustments = [
      _adj('ongkir', AdjustmentType.fee, 13000),
      _adj('biaya-aplikasi', AdjustmentType.fee, 2000),
      _adj('diskon-ongkir', AdjustmentType.discount, 10000),
      _adj('diskon-46', AdjustmentType.discount, 134780),
      _adj('diskon-10', AdjustmentType.discount, 29300),
    ];

    test('balances real GrabFood sample with no warnings or blocks', () {
      final result = ReconciliationEngine.evaluate(
        items: grabFoodItems,
        adjustments: grabFoodAdjustments,
        receiptSubtotal: 293000,
        finalTotal: 133920,
      );

      expect(result.itemsSubtotal, 293000);
      expect(result.feesTotal, 15000);
      expect(result.discountsTotal, 174080);
      expect(result.computedTotal, 133920);
      expect(result.subtotalDiff, 0);
      expect(result.totalDiff, 0);
      expect(result.isBalanced, isTrue);
      expect(result.hasSoftWarning, isFalse);
      expect(result.dominantDiff, 0);
      expect(result.unassignedCount, 0);
      expect(result.canCalculate, isTrue);
    });

    test('reports layer 1 mismatch only as non-blocking soft warning', () {
      final result = ReconciliationEngine.evaluate(
        items: grabFoodItems,
        adjustments: grabFoodAdjustments,
        receiptSubtotal: 295000,
        finalTotal: 133920,
      );

      expect(result.subtotalDiff, -2000);
      expect(result.totalDiff, 0);
      expect(result.isBalanced, isFalse);
      expect(result.hasSoftWarning, isTrue);
      expect(result.dominantDiff, -2000);
      expect(result.canCalculate, isTrue);
    });

    test('reports layer 2 mismatch only as non-blocking soft warning', () {
      final result = ReconciliationEngine.evaluate(
        items: grabFoodItems,
        adjustments: grabFoodAdjustments,
        receiptSubtotal: 293000,
        finalTotal: 130000,
      );

      expect(result.subtotalDiff, 0);
      expect(result.totalDiff, 3920);
      expect(result.isBalanced, isFalse);
      expect(result.hasSoftWarning, isTrue);
      expect(result.dominantDiff, 3920);
      expect(result.canCalculate, isTrue);
    });

    test('prioritizes totalDiff over subtotalDiff when both differ', () {
      final result = ReconciliationEngine.evaluate(
        items: grabFoodItems,
        adjustments: grabFoodAdjustments,
        receiptSubtotal: 290000,
        finalTotal: 135000,
      );

      expect(result.subtotalDiff, 3000);
      expect(result.totalDiff, -1080);
      expect(result.dominantDiff, -1080);
      expect(result.hasSoftWarning, isTrue);
      expect(result.canCalculate, isTrue);
    });

    test('handles manual bill without receiptSubtotal', () {
      final balanced = ReconciliationEngine.evaluate(
        items: [_item('i1', 'p1', 40000)],
        adjustments: [_adj('fee', AdjustmentType.fee, 5000)],
        finalTotal: 45000,
      );
      expect(balanced.subtotalDiff, 0);
      expect(balanced.totalDiff, 0);
      expect(balanced.isBalanced, isTrue);
      expect(balanced.canCalculate, isTrue);

      final mismatched = ReconciliationEngine.evaluate(
        items: [_item('i1', 'p1', 40000)],
        adjustments: [_adj('fee', AdjustmentType.fee, 5000)],
        finalTotal: 50000,
      );
      expect(mismatched.subtotalDiff, 0);
      expect(mismatched.totalDiff, -5000);
      expect(mismatched.hasSoftWarning, isTrue);
      expect(mismatched.dominantDiff, -5000);
    });

    test('hard blocks when unassigned items exist, even if balanced', () {
      final itemsWithNull = [
        _item('i1', 'p1', 50000),
        _item('i2', null, 50000),
      ];
      final nullResult = ReconciliationEngine.evaluate(
        items: itemsWithNull,
        adjustments: const [],
        receiptSubtotal: 100000,
        finalTotal: 100000,
      );
      expect(nullResult.isBalanced, isTrue);
      expect(nullResult.unassignedCount, 1);
      expect(nullResult.canCalculate, isFalse);

      final emptyOwnerResult = ReconciliationEngine.evaluate(
        items: [_item('i1', '', 50000)],
        adjustments: const [],
        finalTotal: 50000,
      );
      expect(emptyOwnerResult.unassignedCount, 1);
      expect(emptyOwnerResult.canCalculate, isFalse);
    });

    test('hard blocks when items are empty or subtotal is zero', () {
      final emptyResult = ReconciliationEngine.evaluate(
        items: const [],
        adjustments: const [],
        finalTotal: 0,
      );
      expect(emptyResult.itemCount, 0);
      expect(emptyResult.canCalculate, isFalse);

      final zeroSubtotalResult = ReconciliationEngine.evaluate(
        items: [_item('i1', 'p1', 0)],
        adjustments: const [],
        finalTotal: 0,
      );
      expect(zeroSubtotalResult.itemCount, 1);
      expect(zeroSubtotalResult.itemsSubtotal, 0);
      expect(zeroSubtotalResult.canCalculate, isFalse);
    });
  });
}
