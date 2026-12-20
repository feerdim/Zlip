import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:zlip/core/theme/zlip_theme.dart';
import 'package:zlip/data/db/zlip_database.dart';
import 'package:zlip/data/models/bill.dart';
import 'package:zlip/data/models/parsed_receipt.dart';
import 'package:zlip/features/review/review_screen.dart';
import 'package:zlip/features/split_result/split_result_screen.dart';

ParsedReceipt _sampleParsedReceipt() => const ParsedReceipt(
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
        ParsedItem(
          name: 'Chic Steak',
          notes: 'barbeque, fries',
          quantity: 1,
          totalPrice: 51500,
          participantName: null,
        ),
      ],
      adjustments: [
        ParsedAdjustment(
          label: 'Ongkos kirim',
          type: AdjustmentType.fee,
          amount: 10000,
        ),
      ],
      receiptSubtotal: 101500,
      finalTotal: 161500,
    );

Widget _wrap(Widget child) => MaterialApp(
      theme: ZlipTheme.light(),
      home: child,
    );

void main() {
  setUpAll(sqfliteFfiInit);

  Future<ZlipDatabase> openMemoryDb(WidgetTester tester) async {
    return (await tester.runAsync(
      () => ZlipDatabase.open(
        path: inMemoryDatabasePath,
        factory: databaseFactoryFfi,
      ),
    ))!;
  }

  testWidgets(
      'renders soft warning, bottom unassigned group, hard block, and resolves to Hitung split',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final db = await openMemoryDb(tester);
    addTearDown(() => tester.runAsync(db.close));

    await tester.pumpWidget(
      _wrap(ReviewScreen(database: db, parsedReceipt: _sampleParsedReceipt())),
    );
    await tester.pumpAndSettle();

    expect(find.text('Review struk'), findsOneWidget);
    expect(find.text('Selisih Rp50.000 dari total struk'), findsOneWidget);
    expect(find.text('+ Pemilik'), findsOneWidget);
    expect(find.text('Belum ada pemilik (1)'), findsOneWidget);
    expect(find.text('1 item belum memiliki pemilik'), findsOneWidget);
    expect(find.text('Tentukan pemilik semua item'), findsOneWidget);

    final assignedY = tester.getTopLeft(find.text('1x Chic Schnitzel')).dy;
    final unassignedY =
        tester.getTopLeft(find.text('Belum ada pemilik (1)')).dy;
    expect(unassignedY, greaterThan(assignedY));

    // Add owner Andreas via pinned + Pemilik button.
    await tester.tap(find.text('+ Pemilik'));
    await tester.pumpAndSettle();
    expect(find.text('Tambah pemilik'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Andreas');
    await tester.tap(find.text('Simpan pemilik'));
    await tester.pumpAndSettle();

    expect(find.text('Andreas'), findsNWidgets(2));

    // Assign unassigned item via Pilih pemilik -> Edit item sheet.
    await tester.ensureVisible(find.text('Pilih pemilik'));
    await tester.tap(find.text('Pilih pemilik'));
    await tester.pumpAndSettle();
    expect(find.text('Edit item'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Andreas'),
      ),
    );
    await tester.tap(find.text('Simpan item'));
    await tester.pumpAndSettle();

    expect(find.text('Item diperbarui'), findsOneWidget);
    expect(find.text('Belum ada pemilik (1)'), findsNothing);
    expect(find.text('Hitung split'), findsOneWidget);

    // Tap Hitung split -> saves to SQLite and opens SplitResultScreen.
    await tester.tap(find.text('Hitung split'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();

    expect(find.byType(SplitResultScreen), findsOneWidget);
    final bills = await tester.runAsync(db.getAllBills);
    expect(bills, hasLength(1));
    expect(bills!.single.participants.map((p) => p.name).toList(), [
      'Ferdian',
      'Andreas',
    ]);
  });

  testWidgets('deleting an owner moves their items back to unassigned hard block',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final db = await openMemoryDb(tester);
    addTearDown(() => tester.runAsync(db.close));

    const balanced = ParsedReceipt(
      platform: PlatformSource.grabfood,
      merchantName: 'Warung Maju',
      orderDate: '2026-12-18',
      isGroupOrder: true,
      participantNames: ['Ferdian'],
      items: [
        ParsedItem(
          name: 'Nasi Goreng',
          quantity: 1,
          totalPrice: 30000,
          participantName: 'Ferdian',
        ),
      ],
      receiptSubtotal: 30000,
      finalTotal: 30000,
    );

    await tester.pumpWidget(
      _wrap(ReviewScreen(database: db, parsedReceipt: balanced)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Total struk cocok'), findsOneWidget);
    expect(find.text('Hitung split'), findsOneWidget);

    await tester.tap(find.byTooltip('Edit pemilik Ferdian'));
    await tester.pumpAndSettle();
    expect(find.text('Edit pemilik'), findsOneWidget);

    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus pemilik?'), findsOneWidget);

    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(find.text('Edit pemilik'), findsOneWidget);

    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Hapus'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Belum ada pemilik (1)'), findsOneWidget);
    expect(find.text('Tentukan pemilik semua item'), findsOneWidget);

    // Delete item also asks confirmation before removing.
    await tester.tap(find.text('Pilih pemilik'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus item?'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Hapus'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('1x Nasi Goreng'), findsNothing);
    expect(find.text('Belum ada pemilik (1)'), findsNothing);
  });

  testWidgets('supports adding item, discount adjustment, and editing bill info',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final db = await openMemoryDb(tester);
    addTearDown(() => tester.runAsync(db.close));

    await tester.pumpWidget(_wrap(ReviewScreen(database: db)));
    await tester.pumpAndSettle();

    // Edit bill info.
    await tester.tap(find.byTooltip('Edit info struk'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Bakmi GM');
    await tester.tap(find.text('Simpan perubahan'));
    await tester.pumpAndSettle();
    expect(find.text('Bakmi GM'), findsOneWidget);

    // Add item.
    await tester.ensureVisible(find.text('+ Tambah item'));
    await tester.tap(find.text('+ Tambah item'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Es Teh Manis');
    await tester.enterText(find.byType(TextField).at(2), '10000');
    await tester.tap(
      find.descendant(
        of: find.byType(FilledButton),
        matching: find.text('Tambah item'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Item ditambahkan'), findsOneWidget);
    expect(find.text('1x Es Teh Manis'), findsOneWidget);

    // Add discount adjustment.
    await tester.ensureVisible(find.text('+ Tambah biaya atau diskon'));
    await tester.tap(find.text('+ Tambah biaya atau diskon'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Diskon (-)'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Promo hemat');
    await tester.enterText(find.byType(TextField).at(1), '2000');
    await tester.tap(find.text('Tambah ke struk'));
    await tester.pumpAndSettle();

    expect(find.text('Promo hemat'), findsOneWidget);
    expect(find.text('-Rp2.000'), findsOneWidget);
  });
}
