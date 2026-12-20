import 'package:zlip/data/models/bill.dart';

class ReconciliationResult {
  const ReconciliationResult({
    required this.itemsSubtotal,
    required this.feesTotal,
    required this.discountsTotal,
    required this.computedTotal,
    required this.receiptSubtotal,
    required this.finalTotal,
    required this.subtotalDiff,
    required this.totalDiff,
    required this.unassignedCount,
    required this.itemCount,
  });

  final int itemsSubtotal;
  final int feesTotal;
  final int discountsTotal;
  final int computedTotal;
  final int? receiptSubtotal;
  final int finalTotal;
  final int subtotalDiff;
  final int totalDiff;
  final int unassignedCount;
  final int itemCount;

  bool get isBalanced => subtotalDiff == 0 && totalDiff == 0;
  bool get hasSoftWarning => !isBalanced;
  int get dominantDiff => totalDiff != 0 ? totalDiff : subtotalDiff;
  bool get canCalculate =>
      unassignedCount == 0 && itemCount > 0 && itemsSubtotal > 0;
}

class ReconciliationEngine {
  const ReconciliationEngine._();

  static ReconciliationResult evaluate({
    required List<BillItem> items,
    required List<BillAdjustment> adjustments,
    required int finalTotal,
    int? receiptSubtotal,
  }) {
    var itemsSubtotal = 0;
    var unassignedCount = 0;
    for (final item in items) {
      itemsSubtotal += item.totalPrice;
      if (item.participantId == null || item.participantId!.isEmpty) {
        unassignedCount++;
      }
    }

    var feesTotal = 0;
    var discountsTotal = 0;
    for (final adj in adjustments) {
      if (adj.type == AdjustmentType.fee) {
        feesTotal += adj.amount;
      } else {
        discountsTotal += adj.amount;
      }
    }

    final computedTotal = itemsSubtotal + feesTotal - discountsTotal;
    final subtotalDiff =
        receiptSubtotal != null ? itemsSubtotal - receiptSubtotal : 0;
    final totalDiff = computedTotal - finalTotal;

    return ReconciliationResult(
      itemsSubtotal: itemsSubtotal,
      feesTotal: feesTotal,
      discountsTotal: discountsTotal,
      computedTotal: computedTotal,
      receiptSubtotal: receiptSubtotal,
      finalTotal: finalTotal,
      subtotalDiff: subtotalDiff,
      totalDiff: totalDiff,
      unassignedCount: unassignedCount,
      itemCount: items.length,
    );
  }
}
