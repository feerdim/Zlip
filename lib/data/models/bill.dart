enum PlatformSource {
  grabfood,
  gofood,
  shopeefood,
  manual;

  static PlatformSource fromDb(String value) {
    for (final source in PlatformSource.values) {
      if (source.name == value) return source;
    }
    return PlatformSource.manual;
  }
}

enum AdjustmentType {
  fee,
  discount;

  static AdjustmentType fromDb(String value) =>
      value == 'fee' ? AdjustmentType.fee : AdjustmentType.discount;
}

class Participant {
  const Participant({
    required this.id,
    required this.billId,
    required this.name,
    this.isPaid = false,
    this.sortOrder = 0,
  });

  final String id;
  final String billId;
  final String name;
  final bool isPaid;
  final int sortOrder;

  Participant copyWith({
    String? id,
    String? billId,
    String? name,
    bool? isPaid,
    int? sortOrder,
  }) {
    return Participant(
      id: id ?? this.id,
      billId: billId ?? this.billId,
      name: name ?? this.name,
      isPaid: isPaid ?? this.isPaid,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'bill_id': billId,
        'name': name,
        'is_paid': isPaid ? 1 : 0,
        'sort_order': sortOrder,
      };

  factory Participant.fromMap(Map<String, Object?> map) => Participant(
        id: map['id']! as String,
        billId: map['bill_id']! as String,
        name: map['name']! as String,
        isPaid: (map['is_paid'] as int? ?? 0) != 0,
        sortOrder: map['sort_order'] as int? ?? 0,
      );
}

class BillItem {
  const BillItem({
    required this.id,
    required this.billId,
    this.participantId,
    required this.name,
    this.notes,
    this.quantity = 1,
    required this.totalPrice,
    this.sortOrder = 0,
  });

  final String id;
  final String billId;
  final String? participantId;
  final String name;
  final String? notes;
  final int quantity;
  final int totalPrice;
  final int sortOrder;

  BillItem copyWith({
    String? id,
    String? billId,
    String? participantId,
    bool clearParticipantId = false,
    String? name,
    String? notes,
    bool clearNotes = false,
    int? quantity,
    int? totalPrice,
    int? sortOrder,
  }) {
    return BillItem(
      id: id ?? this.id,
      billId: billId ?? this.billId,
      participantId:
          clearParticipantId ? null : (participantId ?? this.participantId),
      name: name ?? this.name,
      notes: clearNotes ? null : (notes ?? this.notes),
      quantity: quantity ?? this.quantity,
      totalPrice: totalPrice ?? this.totalPrice,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'bill_id': billId,
        'participant_id': participantId,
        'name': name,
        'notes': notes,
        'quantity': quantity,
        'total_price': totalPrice,
        'sort_order': sortOrder,
      };

  factory BillItem.fromMap(Map<String, Object?> map) => BillItem(
        id: map['id']! as String,
        billId: map['bill_id']! as String,
        participantId: map['participant_id'] as String?,
        name: map['name']! as String,
        notes: map['notes'] as String?,
        quantity: map['quantity'] as int? ?? 1,
        totalPrice: map['total_price']! as int,
        sortOrder: map['sort_order'] as int? ?? 0,
      );
}

class BillAdjustment {
  const BillAdjustment({
    required this.id,
    required this.billId,
    required this.label,
    required this.type,
    required this.amount,
    this.sortOrder = 0,
  });

  final String id;
  final String billId;
  final String label;
  final AdjustmentType type;
  final int amount;
  final int sortOrder;

  BillAdjustment copyWith({
    String? id,
    String? billId,
    String? label,
    AdjustmentType? type,
    int? amount,
    int? sortOrder,
  }) {
    return BillAdjustment(
      id: id ?? this.id,
      billId: billId ?? this.billId,
      label: label ?? this.label,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'bill_id': billId,
        'label': label,
        'type': type.name,
        'amount': amount,
        'sort_order': sortOrder,
      };

  factory BillAdjustment.fromMap(Map<String, Object?> map) => BillAdjustment(
        id: map['id']! as String,
        billId: map['bill_id']! as String,
        label: map['label']! as String,
        type: AdjustmentType.fromDb(map['type']! as String),
        amount: map['amount']! as int,
        sortOrder: map['sort_order'] as int? ?? 0,
      );
}

class Bill {
  const Bill({
    required this.id,
    this.platform = PlatformSource.grabfood,
    required this.merchantName,
    required this.orderDate,
    this.receiptSubtotal,
    required this.finalTotal,
    required this.createdAt,
    required this.updatedAt,
    this.participants = const [],
    this.items = const [],
    this.adjustments = const [],
  });

  final String id;
  final PlatformSource platform;
  final String merchantName;
  final String orderDate;
  final int? receiptSubtotal;
  final int finalTotal;
  final int createdAt;
  final int updatedAt;
  final List<Participant> participants;
  final List<BillItem> items;
  final List<BillAdjustment> adjustments;

  Bill copyWith({
    String? id,
    PlatformSource? platform,
    String? merchantName,
    String? orderDate,
    int? receiptSubtotal,
    bool clearReceiptSubtotal = false,
    int? finalTotal,
    int? createdAt,
    int? updatedAt,
    List<Participant>? participants,
    List<BillItem>? items,
    List<BillAdjustment>? adjustments,
  }) {
    return Bill(
      id: id ?? this.id,
      platform: platform ?? this.platform,
      merchantName: merchantName ?? this.merchantName,
      orderDate: orderDate ?? this.orderDate,
      receiptSubtotal:
          clearReceiptSubtotal ? null : (receiptSubtotal ?? this.receiptSubtotal),
      finalTotal: finalTotal ?? this.finalTotal,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      participants: participants ?? this.participants,
      items: items ?? this.items,
      adjustments: adjustments ?? this.adjustments,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'platform': platform.name,
        'merchant_name': merchantName,
        'order_date': orderDate,
        'receipt_subtotal': receiptSubtotal,
        'final_total': finalTotal,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };

  factory Bill.fromMap(
    Map<String, Object?> map, {
    List<Participant> participants = const [],
    List<BillItem> items = const [],
    List<BillAdjustment> adjustments = const [],
  }) =>
      Bill(
        id: map['id']! as String,
        platform: PlatformSource.fromDb(map['platform'] as String? ?? 'grabfood'),
        merchantName: map['merchant_name']! as String,
        orderDate: map['order_date']! as String,
        receiptSubtotal: map['receipt_subtotal'] as int?,
        finalTotal: map['final_total']! as int,
        createdAt: map['created_at']! as int,
        updatedAt: map['updated_at']! as int,
        participants: participants,
        items: items,
        adjustments: adjustments,
      );
}
