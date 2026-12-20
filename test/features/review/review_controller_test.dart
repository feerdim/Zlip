import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:zlip/data/db/zlip_database.dart';
import 'package:zlip/data/models/bill.dart';
import 'package:zlip/data/models/parsed_receipt.dart';
import 'package:zlip/features/review/review_controller.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  group('ReviewController', () {
    test('fromParsedReceipt computes soft warning and balances when item added', () {
      const receipt = ParsedReceipt(
        platform: PlatformSource.grabfood,
        merchantName: "Ciz n' Chic - Untar",
        orderDate: '2026-12-18',
        isGroupOrder: true,
        participantNames: ['Ferdian'],
        items: [
          ParsedItem(
            name: 'Chic Schnitzel',
            notes: 'mushroom',
            quantity: 1,
            totalPrice: 50000,
            participantName: 'Ferdian',
          ),
        ],
        adjustments: [
          ParsedAdjustment(
            label: 'Ongkos kirim',
            type: AdjustmentType.fee,
            amount: 5000,
          ),
        ],
        receiptSubtotal: 100000,
        finalTotal: 105000,
      );

      final controller = ReviewController.fromParsedReceipt(
        receipt,
        now: DateTime(2026, 12, 18, 12, 0),
      );

      expect(controller.merchantName, "Ciz n' Chic - Untar");
      expect(controller.reconciliation.hasSoftWarning, isTrue);
      expect(controller.reconciliation.dominantDiff, -50000);
      expect(controller.reconciliation.canCalculate, isTrue);

      final ferdian = controller.participants.single;
      controller.addItem(
        name: 'Chic Steak',
        quantity: 1,
        totalPrice: 50000,
        participantId: ferdian.id,
      );

      expect(controller.reconciliation.isBalanced, isTrue);
      expect(controller.subtotalForParticipant(ferdian.id), 100000);
    });

    test('manual mode auto-syncs finalTotal until overridden explicitly', () {
      final controller = ReviewController.manual(
        now: DateTime(2026, 12, 20),
      );
      expect(controller.platform, PlatformSource.manual);
      expect(controller.orderDate, '2026-12-20');
      expect(controller.finalTotal, 0);
      expect(controller.reconciliation.canCalculate, isFalse);

      final budi = controller.addParticipant('Budi');
      controller.addItem(
        name: 'Bakmi Ayam',
        quantity: 1,
        totalPrice: 30000,
        participantId: budi.id,
      );
      expect(controller.finalTotal, 30000);

      controller.addAdjustment(
        label: 'Diskon',
        type: AdjustmentType.discount,
        amount: 5000,
      );
      expect(controller.finalTotal, 25000);
      expect(controller.reconciliation.isBalanced, isTrue);

      controller.updateFinalTotal(28000);
      controller.addItem(
        name: 'Es Teh',
        quantity: 1,
        totalPrice: 6000,
        participantId: budi.id,
      );
      expect(controller.finalTotal, 28000);
      expect(controller.reconciliation.hasSoftWarning, isTrue);
    });

    test('fromExistingBill preserves id, createdAt, and participant isPaid', () {
      const existing = Bill(
        id: 'existing-1',
        platform: PlatformSource.grabfood,
        merchantName: 'Bakmi GM',
        orderDate: '2026-12-15',
        receiptSubtotal: 50000,
        finalTotal: 50000,
        createdAt: 12345,
        updatedAt: 12345,
        participants: [
          Participant(
            id: 'p1',
            billId: 'existing-1',
            name: 'Ferdian',
            isPaid: true,
          ),
        ],
        items: [
          BillItem(
            id: 'i1',
            billId: 'existing-1',
            participantId: 'p1',
            name: 'Bakmi Spesial',
            totalPrice: 50000,
          ),
        ],
      );

      final controller = ReviewController.fromExistingBill(existing);
      controller.renameParticipant('p1', 'Ferdian M.');
      final built = controller.buildBill(
        now: DateTime.fromMillisecondsSinceEpoch(99999),
      );

      expect(built.id, 'existing-1');
      expect(built.createdAt, 12345);
      expect(built.updatedAt, 99999);
      expect(built.participants.single.name, 'Ferdian M.');
      expect(built.participants.single.isPaid, isTrue);
    });

    test('deleteParticipant moves items to unassigned and enables hard block', () {
      final controller = ReviewController.manual();
      final p1 = controller.addParticipant('Ferdian');
      final p2 = controller.addParticipant('Steven');
      controller.addItem(
        name: 'Menu A',
        quantity: 1,
        totalPrice: 25000,
        participantId: p1.id,
      );
      controller.addItem(
        name: 'Menu B',
        quantity: 1,
        totalPrice: 30000,
        participantId: p2.id,
      );
      controller.setFilter(p1.id);

      expect(controller.reconciliation.canCalculate, isTrue);

      controller.deleteParticipant(p1.id);

      expect(controller.activeFilter, ReviewController.filterAll);
      expect(controller.unassignedItems, hasLength(1));
      expect(controller.unassignedItems.single.name, 'Menu A');
      expect(controller.reconciliation.canCalculate, isFalse);
      expect(controller.showUnassignedGroup, isTrue);
    });

    test('saveAndBuildBill blocks when unassigned and saves when valid', () async {
      final db = await ZlipDatabase.open(
        path: inMemoryDatabasePath,
        factory: databaseFactoryFfi,
      );
      addTearDown(db.close);

      final controller = ReviewController.manual();
      controller.addItem(name: 'Kopi', quantity: 1, totalPrice: 20000);

      expect(await controller.saveAndBuildBill(db), isNull);
      expect(await db.getAllBills(), isEmpty);

      final p = controller.addParticipant('Ferdian');
      controller.updateItem(
        id: controller.items.single.id,
        name: 'Kopi',
        quantity: 1,
        totalPrice: 20000,
        participantId: p.id,
      );

      final saved = await controller.saveAndBuildBill(db);
      expect(saved, isNotNull);

      final loaded = await db.getBillById(saved!.id);
      expect(loaded, isNotNull);
      expect(loaded!.finalTotal, 20000);
      expect(loaded.participants.single.name, 'Ferdian');
      expect(loaded.items.single.participantId, loaded.participants.single.id);
    });
  });
}
