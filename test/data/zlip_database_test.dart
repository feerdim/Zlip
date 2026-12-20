import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:zlip/data/db/zlip_database.dart';
import 'package:zlip/data/models/bill.dart';

Bill _sampleBill({
  String id = 'bill-1',
  PlatformSource platform = PlatformSource.grabfood,
  String merchantName = "Ciz n' Chic - Untar",
  String orderDate = '2026-12-18',
  int? receiptSubtotal = 293000,
  int finalTotal = 133920,
  int createdAt = 1000,
  int updatedAt = 1000,
}) {
  return Bill(
    id: id,
    platform: platform,
    merchantName: merchantName,
    orderDate: orderDate,
    receiptSubtotal: receiptSubtotal,
    finalTotal: finalTotal,
    createdAt: createdAt,
    updatedAt: updatedAt,
    participants: [
      Participant(id: '$id-p2', billId: id, name: 'Andreas', sortOrder: 1),
      Participant(id: '$id-p1', billId: id, name: 'Ferdian', sortOrder: 0),
    ],
    items: [
      BillItem(
        id: '$id-i2',
        billId: id,
        participantId: '$id-p2',
        name: 'Chicken Katsu',
        notes: null,
        quantity: 1,
        totalPrice: 51500,
        sortOrder: 1,
      ),
      BillItem(
        id: '$id-i1',
        billId: id,
        participantId: '$id-p1',
        name: 'Chic Schnitzel',
        notes: 'mushroom, blackpepper',
        quantity: 1,
        totalPrice: 50000,
        sortOrder: 0,
      ),
      BillItem(
        id: '$id-i3',
        billId: id,
        participantId: null,
        name: 'Es Teh',
        notes: null,
        quantity: 1,
        totalPrice: 8000,
        sortOrder: 2,
      ),
    ],
    adjustments: [
      BillAdjustment(
        id: '$id-a2',
        billId: id,
        label: '46% off',
        type: AdjustmentType.discount,
        amount: 134780,
        sortOrder: 1,
      ),
      BillAdjustment(
        id: '$id-a1',
        billId: id,
        label: 'Ongkos kirim',
        type: AdjustmentType.fee,
        amount: 13000,
        sortOrder: 0,
      ),
    ],
  );
}

void main() {
  setUpAll(sqfliteFfiInit);

  late Directory tempDir;
  late String dbPath;
  late ZlipDatabase db;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('zlip_db_test_');
    dbPath = p.join(tempDir.path, 'zlip_test.db');
    db = await ZlipDatabase.open(path: dbPath, factory: databaseFactoryFfi);
  });

  tearDown(() async {
    await db.close();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  Future<ZlipDatabase> reopen() async {
    await db.close();
    db = await ZlipDatabase.open(path: dbPath, factory: databaseFactoryFfi);
    return db;
  }

  test('saves, reads, and orders bills and children correctly', () async {
    final older = _sampleBill(
      id: 'bill-old',
      merchantName: 'Warung Lama',
      createdAt: 1000,
    );
    final newer = _sampleBill(
      id: 'bill-new',
      platform: PlatformSource.manual,
      merchantName: 'Kopi Baru',
      receiptSubtotal: null,
      finalTotal: 45000,
      createdAt: 2000,
    );

    await db.saveBill(older);
    await db.saveBill(newer);

    final loaded = await db.getBillById('bill-new');
    expect(loaded, isNotNull);
    expect(loaded!.platform, PlatformSource.manual);
    expect(loaded.receiptSubtotal, isNull);
    expect(loaded.participants.map((p) => p.name).toList(), ['Ferdian', 'Andreas']);
    expect(loaded.items.map((i) => i.name).toList(), [
      'Chic Schnitzel',
      'Chicken Katsu',
      'Es Teh',
    ]);
    expect(loaded.items[0].notes, 'mushroom, blackpepper');
    expect(loaded.items[1].notes, isNull);
    expect(loaded.items[2].participantId, isNull);
    expect(loaded.adjustments.map((a) => a.label).toList(), [
      'Ongkos kirim',
      '46% off',
    ]);

    final all = await db.getAllBills();
    expect(all.map((b) => b.id).toList(), ['bill-new', 'bill-old']);
    expect(await db.getBillById('missing'), isNull);
  });

  test('updates existing bill atomically without orphan children', () async {
    await db.saveBill(_sampleBill());

    final updated = Bill(
      id: 'bill-1',
      platform: PlatformSource.grabfood,
      merchantName: 'Merchant Updated',
      orderDate: '2026-12-19',
      receiptSubtotal: 50000,
      finalTotal: 52000,
      createdAt: 1000,
      updatedAt: 3000,
      participants: const [
        Participant(id: 'bill-1-p9', billId: 'bill-1', name: 'Budi', sortOrder: 0),
      ],
      items: const [
        BillItem(
          id: 'bill-1-i9',
          billId: 'bill-1',
          participantId: 'bill-1-p9',
          name: 'Nasi Goreng',
          quantity: 1,
          totalPrice: 50000,
          sortOrder: 0,
        ),
      ],
      adjustments: const [
        BillAdjustment(
          id: 'bill-1-a9',
          billId: 'bill-1',
          label: 'Biaya aplikasi',
          type: AdjustmentType.fee,
          amount: 2000,
          sortOrder: 0,
        ),
      ],
    );

    await db.saveBill(updated);
    final loaded = await db.getBillById('bill-1');

    expect(loaded!.merchantName, 'Merchant Updated');
    expect(loaded.finalTotal, 52000);
    expect(loaded.participants.map((p) => p.id).toList(), ['bill-1-p9']);
    expect(loaded.items.map((i) => i.id).toList(), ['bill-1-i9']);
    expect(loaded.adjustments.map((a) => a.id).toList(), ['bill-1-a9']);
  });

  test('persists bills and paid toggle across reopen', () async {
    await db.saveBill(_sampleBill());

    await db.setParticipantPaid('bill-1-p1', isPaid: true);
    await reopen();

    var loaded = await db.getBillById('bill-1');
    expect(
      loaded!.participants.firstWhere((p) => p.id == 'bill-1-p1').isPaid,
      isTrue,
    );
    expect(
      loaded.participants.firstWhere((p) => p.id == 'bill-1-p2').isPaid,
      isFalse,
    );

    await db.setParticipantPaid('bill-1-p1', isPaid: false);
    await reopen();

    loaded = await db.getBillById('bill-1');
    expect(
      loaded!.participants.firstWhere((p) => p.id == 'bill-1-p1').isPaid,
      isFalse,
    );
  });

  test('ON DELETE SET NULL unassigns items when participant is deleted', () async {
    await db.saveBill(_sampleBill());
    await reopen();

    await db.deleteParticipant('bill-1-p1');
    await reopen();

    final loaded = await db.getBillById('bill-1');
    expect(loaded!.participants.map((p) => p.id).toList(), ['bill-1-p2']);

    final i1 = loaded.items.firstWhere((i) => i.id == 'bill-1-i1');
    final i2 = loaded.items.firstWhere((i) => i.id == 'bill-1-i2');
    expect(i1.participantId, isNull);
    expect(i2.participantId, 'bill-1-p2');
  });

  test('ON DELETE CASCADE removes all child rows when bill is deleted', () async {
    await db.saveBill(_sampleBill(id: 'bill-1'));
    await db.saveBill(_sampleBill(id: 'bill-2'));

    await db.deleteBill('bill-1');
    await db.close();

    final rawDb = await databaseFactoryFfi.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(singleInstance: false),
    );
    try {
      for (final table in ['participants', 'bill_items', 'bill_adjustments']) {
        final deletedCount = await rawDb.query(
          table,
          where: 'bill_id = ?',
          whereArgs: ['bill-1'],
        );
        final keptCount = await rawDb.query(
          table,
          where: 'bill_id = ?',
          whereArgs: ['bill-2'],
        );
        expect(deletedCount, isEmpty, reason: 'Expected $table rows cascaded');
        expect(keptCount, isNotEmpty, reason: 'Expected other bill intact');
      }
    } finally {
      await rawDb.close();
      db = await ZlipDatabase.open(path: dbPath, factory: databaseFactoryFfi);
    }
  });

  test('manages alias_self_name in app_settings with trimming and clearing', () async {
    expect(await db.getAliasSelfName(), isNull);

    await db.setAliasSelfName('  Ferdian  ');
    await reopen();
    expect(await db.getAliasSelfName(), 'Ferdian');

    await db.setAliasSelfName('Ferdian M.');
    expect(await db.getAliasSelfName(), 'Ferdian M.');

    await db.setAliasSelfName('   ');
    await reopen();
    expect(await db.getAliasSelfName(), isNull);

    await db.setAliasSelfName('Ferdian');
    await db.setAliasSelfName(null);
    expect(await db.getAliasSelfName(), isNull);
  });
}
