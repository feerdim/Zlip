import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:zlip/data/models/bill.dart';

class ZlipDatabase {
  ZlipDatabase._(this._db);

  static const int schemaVersion = 1;
  static const String defaultDbName = 'zlip.db';
  static const String aliasSelfNameKey = 'alias_self_name';

  final Database _db;

  static Future<ZlipDatabase> open({
    String? path,
    DatabaseFactory? factory,
  }) async {
    final dbFactory = factory ?? databaseFactory;
    final dbPath = path ?? p.join(await dbFactory.getDatabasesPath(), defaultDbName);
    final db = await dbFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        singleInstance: dbPath != inMemoryDatabasePath,
        // Must run in onConfigure so foreign keys stay enforced on every reopen.
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: (db, version) async {
          await db.execute('''
CREATE TABLE bills (
  id               TEXT PRIMARY KEY,
  platform         TEXT NOT NULL DEFAULT 'grabfood',
  merchant_name    TEXT NOT NULL,
  order_date       TEXT NOT NULL,
  receipt_subtotal INTEGER,
  final_total      INTEGER NOT NULL,
  created_at       INTEGER NOT NULL,
  updated_at       INTEGER NOT NULL
)''');
          await db.execute('''
CREATE TABLE participants (
  id         TEXT PRIMARY KEY,
  bill_id    TEXT NOT NULL REFERENCES bills(id) ON DELETE CASCADE,
  name       TEXT NOT NULL,
  is_paid    INTEGER NOT NULL DEFAULT 0,
  sort_order INTEGER NOT NULL DEFAULT 0
)''');
          await db.execute('''
CREATE TABLE bill_items (
  id             TEXT PRIMARY KEY,
  bill_id        TEXT NOT NULL REFERENCES bills(id) ON DELETE CASCADE,
  participant_id TEXT REFERENCES participants(id) ON DELETE SET NULL,
  name           TEXT NOT NULL,
  notes          TEXT,
  quantity       INTEGER NOT NULL DEFAULT 1,
  total_price    INTEGER NOT NULL,
  sort_order     INTEGER NOT NULL DEFAULT 0
)''');
          await db.execute('''
CREATE TABLE bill_adjustments (
  id         TEXT PRIMARY KEY,
  bill_id    TEXT NOT NULL REFERENCES bills(id) ON DELETE CASCADE,
  label      TEXT NOT NULL,
  type       TEXT NOT NULL,
  amount     INTEGER NOT NULL,
  sort_order INTEGER NOT NULL DEFAULT 0
)''');
          await db.execute('''
CREATE TABLE app_settings (
  key   TEXT PRIMARY KEY,
  value TEXT
)''');
        },
      ),
    );
    return ZlipDatabase._(db);
  }

  Future<void> close() => _db.close();

  Future<void> saveBill(Bill bill) async {
    await _db.transaction((txn) async {
      final existing = await txn.query(
        'bills',
        columns: ['id'],
        where: 'id = ?',
        whereArgs: [bill.id],
        limit: 1,
      );

      if (existing.isEmpty) {
        await txn.insert('bills', bill.toMap());
      } else {
        await txn.update(
          'bills',
          bill.toMap(),
          where: 'id = ?',
          whereArgs: [bill.id],
        );
      }

      await txn.delete('bill_items', where: 'bill_id = ?', whereArgs: [bill.id]);
      await txn.delete('bill_adjustments', where: 'bill_id = ?', whereArgs: [bill.id]);
      await txn.delete('participants', where: 'bill_id = ?', whereArgs: [bill.id]);

      for (final participant in bill.participants) {
        await txn.insert('participants', participant.toMap());
      }
      for (final item in bill.items) {
        await txn.insert('bill_items', item.toMap());
      }
      for (final adjustment in bill.adjustments) {
        await txn.insert('bill_adjustments', adjustment.toMap());
      }
    });
  }

  Future<Bill?> getBillById(String billId) async {
    final rows = await _db.query(
      'bills',
      where: 'id = ?',
      whereArgs: [billId],
      limit: 1,
    );
    if (rows.isEmpty) return null;

    final participantRows = await _db.query(
      'participants',
      where: 'bill_id = ?',
      whereArgs: [billId],
      orderBy: 'sort_order ASC',
    );
    final itemRows = await _db.query(
      'bill_items',
      where: 'bill_id = ?',
      whereArgs: [billId],
      orderBy: 'sort_order ASC',
    );
    final adjustmentRows = await _db.query(
      'bill_adjustments',
      where: 'bill_id = ?',
      whereArgs: [billId],
      orderBy: 'sort_order ASC',
    );

    return Bill.fromMap(
      rows.first,
      participants: participantRows.map(Participant.fromMap).toList(),
      items: itemRows.map(BillItem.fromMap).toList(),
      adjustments: adjustmentRows.map(BillAdjustment.fromMap).toList(),
    );
  }

  Future<List<Bill>> getAllBills() async {
    final billRows = await _db.query(
      'bills',
      orderBy: 'created_at DESC, id DESC',
    );
    if (billRows.isEmpty) return const [];

    final participantRows = await _db.query(
      'participants',
      orderBy: 'sort_order ASC',
    );
    final itemRows = await _db.query(
      'bill_items',
      orderBy: 'sort_order ASC',
    );
    final adjustmentRows = await _db.query(
      'bill_adjustments',
      orderBy: 'sort_order ASC',
    );

    final participantsByBill = <String, List<Participant>>{};
    for (final row in participantRows) {
      final participant = Participant.fromMap(row);
      participantsByBill.putIfAbsent(participant.billId, () => []).add(participant);
    }

    final itemsByBill = <String, List<BillItem>>{};
    for (final row in itemRows) {
      final item = BillItem.fromMap(row);
      itemsByBill.putIfAbsent(item.billId, () => []).add(item);
    }

    final adjustmentsByBill = <String, List<BillAdjustment>>{};
    for (final row in adjustmentRows) {
      final adjustment = BillAdjustment.fromMap(row);
      adjustmentsByBill.putIfAbsent(adjustment.billId, () => []).add(adjustment);
    }

    return billRows.map((row) {
      final id = row['id']! as String;
      return Bill.fromMap(
        row,
        participants: participantsByBill[id] ?? const [],
        items: itemsByBill[id] ?? const [],
        adjustments: adjustmentsByBill[id] ?? const [],
      );
    }).toList();
  }

  Future<void> deleteBill(String billId) async {
    await _db.delete('bills', where: 'id = ?', whereArgs: [billId]);
  }

  Future<void> deleteParticipant(String participantId) async {
    await _db.delete('participants', where: 'id = ?', whereArgs: [participantId]);
  }

  Future<void> setParticipantPaid(
    String participantId, {
    required bool isPaid,
  }) async {
    await _db.update(
      'participants',
      {'is_paid': isPaid ? 1 : 0},
      where: 'id = ?',
      whereArgs: [participantId],
    );
  }

  Future<String?> getSetting(String key) async {
    final rows = await _db.query(
      'app_settings',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> setSetting(String key, String? value) async {
    if (value == null) {
      await _db.delete('app_settings', where: 'key = ?', whereArgs: [key]);
      return;
    }
    await _db.insert(
      'app_settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<String?> getAliasSelfName() => getSetting(aliasSelfNameKey);

  Future<void> setAliasSelfName(String? name) {
    final trimmed = name?.trim();
    return setSetting(
      aliasSelfNameKey,
      (trimmed == null || trimmed.isEmpty) ? null : trimmed,
    );
  }
}
