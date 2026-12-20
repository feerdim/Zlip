import 'package:flutter/foundation.dart';
import 'package:zlip/core/math/reconciliation_engine.dart';
import 'package:zlip/core/utils/formatters.dart';
import 'package:zlip/data/db/zlip_database.dart';
import 'package:zlip/data/models/bill.dart';
import 'package:zlip/data/models/parsed_receipt.dart';

class ReviewController extends ChangeNotifier {
  ReviewController._({
    required this._billId,
    required this._platform,
    required this._createdAt,
    required this._merchantName,
    required this._orderDate,
    required this._receiptSubtotal,
    required this._finalTotal,
    required this._autoSyncFinalTotal,
    required this._participants,
    required this._items,
    required this._adjustments,
  });

  static const String filterAll = '__all__';
  static const String filterUnassigned = '__unassigned__';

  final String _billId;
  final PlatformSource _platform;
  final int _createdAt;

  String _merchantName;
  String _orderDate;
  final int? _receiptSubtotal;
  int _finalTotal;
  bool _autoSyncFinalTotal;
  final List<Participant> _participants;
  final List<BillItem> _items;
  final List<BillAdjustment> _adjustments;
  String _activeFilter = filterAll;
  int _idCounter = 0;

  factory ReviewController.fromParsedReceipt(
    ParsedReceipt receipt, {
    DateTime? now,
  }) {
    final ts = now ?? DateTime.now();
    final billId = 'bill_${ts.microsecondsSinceEpoch}';
    var seq = 0;

    final participants = <Participant>[];
    final participantIdByName = <String, String>{};

    void ensureParticipant(String rawName) {
      final name = rawName.trim();
      if (name.isEmpty || participantIdByName.containsKey(name)) return;
      final id = '${billId}_p_${seq++}';
      participantIdByName[name] = id;
      participants.add(
        Participant(
          id: id,
          billId: billId,
          name: name,
          sortOrder: participants.length,
        ),
      );
    }

    for (final name in receipt.participantNames) {
      ensureParticipant(name);
    }
    for (final item in receipt.items) {
      if (item.participantName != null) {
        ensureParticipant(item.participantName!);
      }
    }

    final items = <BillItem>[];
    for (final item in receipt.items) {
      final ownerName = item.participantName?.trim();
      final ownerId =
          (ownerName != null && ownerName.isNotEmpty) ? participantIdByName[ownerName] : null;
      items.add(
        BillItem(
          id: '${billId}_i_${seq++}',
          billId: billId,
          participantId: ownerId,
          name: item.name,
          notes: item.notes,
          quantity: item.quantity,
          totalPrice: item.totalPrice,
          sortOrder: items.length,
        ),
      );
    }

    final adjustments = <BillAdjustment>[];
    for (final adj in receipt.adjustments) {
      adjustments.add(
        BillAdjustment(
          id: '${billId}_a_${seq++}',
          billId: billId,
          label: adj.label,
          type: adj.type,
          amount: adj.amount,
          sortOrder: adjustments.length,
        ),
      );
    }

    final merchant = receipt.merchantName?.trim();
    final controller = ReviewController._(
      billId: billId,
      platform: receipt.platform,
      createdAt: ts.millisecondsSinceEpoch,
      merchantName: (merchant != null && merchant.isNotEmpty)
          ? merchant
          : 'Pesanan GrabFood',
      orderDate: receipt.orderDate ?? toIsoDate(ts),
      receiptSubtotal: receipt.receiptSubtotal,
      finalTotal: receipt.finalTotal ?? 0,
      autoSyncFinalTotal: receipt.finalTotal == null,
      participants: participants,
      items: items,
      adjustments: adjustments,
    ).._idCounter = seq;

    if (controller._autoSyncFinalTotal) {
      controller._finalTotal = controller._computeRawTotal();
    }
    return controller;
  }

  factory ReviewController.manual({DateTime? now}) {
    final ts = now ?? DateTime.now();
    return ReviewController._(
      billId: 'bill_${ts.microsecondsSinceEpoch}',
      platform: PlatformSource.manual,
      createdAt: ts.millisecondsSinceEpoch,
      merchantName: 'Tagihan baru',
      orderDate: toIsoDate(ts),
      receiptSubtotal: null,
      finalTotal: 0,
      autoSyncFinalTotal: true,
      participants: <Participant>[],
      items: <BillItem>[],
      adjustments: <BillAdjustment>[],
    );
  }

  factory ReviewController.fromExistingBill(Bill bill) {
    final controller = ReviewController._(
      billId: bill.id,
      platform: bill.platform,
      createdAt: bill.createdAt,
      merchantName: bill.merchantName,
      orderDate: bill.orderDate,
      receiptSubtotal: bill.receiptSubtotal,
      finalTotal: bill.finalTotal,
      autoSyncFinalTotal: false,
      participants: List<Participant>.of(bill.participants),
      items: List<BillItem>.of(bill.items),
      adjustments: List<BillAdjustment>.of(bill.adjustments),
    );
    controller._autoSyncFinalTotal = bill.platform == PlatformSource.manual &&
        bill.finalTotal == controller._computeRawTotal();
    return controller;
  }

  String get billId => _billId;
  PlatformSource get platform => _platform;
  String get merchantName => _merchantName;
  String get orderDate => _orderDate;
  int? get receiptSubtotal => _receiptSubtotal;
  int get finalTotal => _finalTotal;
  String get activeFilter => _activeFilter;

  List<Participant> get participants => List.unmodifiable(_participants);
  List<BillItem> get items => List.unmodifiable(_items);
  List<BillAdjustment> get adjustments => List.unmodifiable(_adjustments);

  ReconciliationResult get reconciliation => ReconciliationEngine.evaluate(
        items: _items,
        adjustments: _adjustments,
        finalTotal: _finalTotal,
        receiptSubtotal: _receiptSubtotal,
      );

  List<BillItem> itemsForParticipant(String participantId) =>
      _items.where((item) => item.participantId == participantId).toList();

  int subtotalForParticipant(String participantId) => _items
      .where((item) => item.participantId == participantId)
      .fold<int>(0, (sum, item) => sum + item.totalPrice);

  List<BillItem> get unassignedItems => _items
      .where((item) => item.participantId == null || item.participantId!.isEmpty)
      .toList();

  int get unassignedSubtotal =>
      unassignedItems.fold<int>(0, (sum, item) => sum + item.totalPrice);

  List<Participant> get visibleParticipants {
    if (_activeFilter == filterAll) return participants;
    if (_activeFilter == filterUnassigned) return const [];
    return _participants.where((p) => p.id == _activeFilter).toList();
  }

  bool get showUnassignedGroup =>
      unassignedItems.isNotEmpty &&
      (_activeFilter == filterAll || _activeFilter == filterUnassigned);

  String _nextId(String prefix) {
    final ts = DateTime.now().microsecondsSinceEpoch;
    return '${_billId}_${prefix}_${ts}_${_idCounter++}';
  }

  int _computeRawTotal() {
    var total = 0;
    for (final item in _items) {
      total += item.totalPrice;
    }
    for (final adj in _adjustments) {
      total += adj.type == AdjustmentType.fee ? adj.amount : -adj.amount;
    }
    return total < 0 ? 0 : total;
  }

  void _syncFinalTotalIfNeeded() {
    if (_autoSyncFinalTotal) {
      _finalTotal = _computeRawTotal();
    }
  }

  void setFilter(String filter) {
    if (_activeFilter == filter) return;
    _activeFilter = filter;
    notifyListeners();
  }

  void updateBillInfo({
    required String merchantName,
    required String orderDate,
  }) {
    final trimmed = merchantName.trim();
    if (trimmed.isEmpty) return;
    _merchantName = trimmed;
    _orderDate = orderDate;
    notifyListeners();
  }

  void updateFinalTotal(int amount) {
    _autoSyncFinalTotal = false;
    _finalTotal = amount < 0 ? 0 : amount;
    notifyListeners();
  }

  Participant addParticipant(String name) {
    final trimmed = name.trim();
    final participant = Participant(
      id: _nextId('p'),
      billId: _billId,
      name: trimmed,
      sortOrder: _participants.length,
    );
    _participants.add(participant);
    notifyListeners();
    return participant;
  }

  void renameParticipant(String participantId, String newName) {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return;
    final index = _participants.indexWhere((p) => p.id == participantId);
    if (index == -1) return;
    _participants[index] = _participants[index].copyWith(name: trimmed);
    notifyListeners();
  }

  void deleteParticipant(String participantId) {
    final removed = _participants.indexWhere((p) => p.id == participantId);
    if (removed == -1) return;
    _participants.removeAt(removed);

    for (var i = 0; i < _items.length; i++) {
      if (_items[i].participantId == participantId) {
        _items[i] = _items[i].copyWith(clearParticipantId: true);
      }
    }

    if (_activeFilter == participantId) {
      _activeFilter = filterAll;
    }
    notifyListeners();
  }

  void addItem({
    required String name,
    String? notes,
    required int quantity,
    required int totalPrice,
    String? participantId,
  }) {
    final cleanNotes = notes?.trim();
    _items.add(
      BillItem(
        id: _nextId('i'),
        billId: _billId,
        participantId:
            (participantId != null && participantId.isNotEmpty) ? participantId : null,
        name: name.trim(),
        notes: (cleanNotes != null && cleanNotes.isNotEmpty) ? cleanNotes : null,
        quantity: quantity < 1 ? 1 : quantity,
        totalPrice: totalPrice < 0 ? 0 : totalPrice,
        sortOrder: _items.length,
      ),
    );
    _syncFinalTotalIfNeeded();
    notifyListeners();
  }

  void updateItem({
    required String id,
    required String name,
    String? notes,
    required int quantity,
    required int totalPrice,
    String? participantId,
  }) {
    final index = _items.indexWhere((item) => item.id == id);
    if (index == -1) return;
    final cleanNotes = notes?.trim();
    final hasOwner = participantId != null && participantId.isNotEmpty;
    _items[index] = _items[index].copyWith(
      name: name.trim(),
      notes: (cleanNotes != null && cleanNotes.isNotEmpty) ? cleanNotes : null,
      clearNotes: cleanNotes == null || cleanNotes.isEmpty,
      quantity: quantity < 1 ? 1 : quantity,
      totalPrice: totalPrice < 0 ? 0 : totalPrice,
      participantId: hasOwner ? participantId : null,
      clearParticipantId: !hasOwner,
    );
    if (unassignedItems.isEmpty && _activeFilter == filterUnassigned) {
      _activeFilter = filterAll;
    }
    _syncFinalTotalIfNeeded();
    notifyListeners();
  }

  void deleteItem(String id) {
    final before = _items.length;
    _items.removeWhere((item) => item.id == id);
    if (_items.length == before) return;
    if (unassignedItems.isEmpty && _activeFilter == filterUnassigned) {
      _activeFilter = filterAll;
    }
    _syncFinalTotalIfNeeded();
    notifyListeners();
  }

  void addAdjustment({
    required String label,
    required AdjustmentType type,
    required int amount,
  }) {
    _adjustments.add(
      BillAdjustment(
        id: _nextId('a'),
        billId: _billId,
        label: label.trim(),
        type: type,
        amount: amount.abs(),
        sortOrder: _adjustments.length,
      ),
    );
    _syncFinalTotalIfNeeded();
    notifyListeners();
  }

  void updateAdjustment({
    required String id,
    required String label,
    required AdjustmentType type,
    required int amount,
  }) {
    final index = _adjustments.indexWhere((adj) => adj.id == id);
    if (index == -1) return;
    _adjustments[index] = _adjustments[index].copyWith(
      label: label.trim(),
      type: type,
      amount: amount.abs(),
    );
    _syncFinalTotalIfNeeded();
    notifyListeners();
  }

  void deleteAdjustment(String id) {
    final before = _adjustments.length;
    _adjustments.removeWhere((adj) => adj.id == id);
    if (_adjustments.length == before) return;
    _syncFinalTotalIfNeeded();
    notifyListeners();
  }

  Bill buildBill({DateTime? now}) {
    final updatedAt = (now ?? DateTime.now()).millisecondsSinceEpoch;
    return Bill(
      id: _billId,
      platform: _platform,
      merchantName: _merchantName,
      orderDate: _orderDate,
      receiptSubtotal: _receiptSubtotal,
      finalTotal: _finalTotal,
      createdAt: _createdAt,
      updatedAt: updatedAt,
      participants: [
        for (var i = 0; i < _participants.length; i++)
          _participants[i].copyWith(sortOrder: i),
      ],
      items: [
        for (var i = 0; i < _items.length; i++)
          _items[i].copyWith(sortOrder: i),
      ],
      adjustments: [
        for (var i = 0; i < _adjustments.length; i++)
          _adjustments[i].copyWith(sortOrder: i),
      ],
    );
  }

  Future<Bill?> saveAndBuildBill(ZlipDatabase database) async {
    if (!reconciliation.canCalculate) return null;
    final bill = buildBill();
    await database.saveBill(bill);
    return bill;
  }
}
