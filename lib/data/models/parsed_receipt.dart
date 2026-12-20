import 'package:zlip/data/models/bill.dart';

class ParsedItem {
  const ParsedItem({
    required this.name,
    this.notes,
    this.quantity = 1,
    required this.totalPrice,
    this.participantName,
    this.isOrphanHead = false,
  });

  final String name;
  final String? notes;
  final int quantity;
  final int totalPrice;
  final String? participantName;
  final bool isOrphanHead;
}

class ParsedAdjustment {
  const ParsedAdjustment({
    required this.label,
    required this.type,
    required this.amount,
  });

  final String label;
  final AdjustmentType type;
  final int amount;
}

class ParsedReceipt {
  const ParsedReceipt({
    required this.platform,
    this.merchantName,
    this.orderDate,
    this.isGroupOrder = false,
    this.participantNames = const [],
    this.items = const [],
    this.adjustments = const [],
    this.receiptSubtotal,
    this.finalTotal,
  });

  final PlatformSource platform;
  final String? merchantName;
  final String? orderDate;
  final bool isGroupOrder;
  final List<String> participantNames;
  final List<ParsedItem> items;
  final List<ParsedAdjustment> adjustments;
  final int? receiptSubtotal;
  final int? finalTotal;
}
