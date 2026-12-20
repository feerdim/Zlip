import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:zlip/core/theme/zlip_theme.dart';
import 'package:zlip/data/db/zlip_database.dart';
import 'package:zlip/data/models/bill.dart';
import 'package:zlip/features/review/review_screen.dart';
import 'package:zlip/features/split_result/share_card_widget.dart';
import 'package:zlip/features/split_result/share_service.dart';
import 'package:zlip/features/split_result/split_result_screen.dart';

Bill _sampleGrabFoodBill() => const Bill(
      id: 'bill-grab-1',
      platform: PlatformSource.grabfood,
      merchantName: "Ciz n' Chic - Untar",
      orderDate: '2026-12-18',
      receiptSubtotal: 293000,
      finalTotal: 133920,
      createdAt: 1000,
      updatedAt: 1000,
      participants: [
        Participant(id: 'p1', billId: 'bill-grab-1', name: 'Ferdian', isPaid: true),
        Participant(id: 'p2', billId: 'bill-grab-1', name: 'Andreas', isPaid: true),
        Participant(id: 'p3', billId: 'bill-grab-1', name: 'Steven'),
        Participant(id: 'p4', billId: 'bill-grab-1', name: 'listi'),
        Participant(id: 'p5', billId: 'bill-grab-1', name: 'Naufal Hanif I'),
        Participant(id: 'p6', billId: 'bill-grab-1', name: 'Sukron'),
      ],
      items: [
        BillItem(
          id: 'i1',
          billId: 'bill-grab-1',
          participantId: 'p1',
          name: 'Chic Schnitzel',
          quantity: 1,
          totalPrice: 50000,
        ),
        BillItem(
          id: 'i2',
          billId: 'bill-grab-1',
          participantId: 'p2',
          name: 'Chic Steak',
          quantity: 1,
          totalPrice: 51500,
        ),
        BillItem(
          id: 'i3',
          billId: 'bill-grab-1',
          participantId: 'p3',
          name: 'Chic Cordon Bleu',
          quantity: 1,
          totalPrice: 53000,
        ),
        BillItem(
          id: 'i4',
          billId: 'bill-grab-1',
          participantId: 'p4',
          name: 'Chicken Katsu',
          quantity: 1,
          totalPrice: 35500,
        ),
        BillItem(
          id: 'i5',
          billId: 'bill-grab-1',
          participantId: 'p5',
          name: 'Chic Cordon Bleu',
          quantity: 1,
          totalPrice: 53000,
        ),
        BillItem(
          id: 'i6',
          billId: 'bill-grab-1',
          participantId: 'p6',
          name: 'Chic Schnitzel',
          quantity: 1,
          totalPrice: 50000,
        ),
      ],
    );

Bill _exactEvenBill() => const Bill(
      id: 'bill-exact',
      platform: PlatformSource.manual,
      merchantName: 'Warung Sederhana',
      orderDate: '2026-12-19',
      finalTotal: 60000,
      createdAt: 1000,
      updatedAt: 1000,
      participants: [
        Participant(id: 'e1', billId: 'bill-exact', name: 'A'),
        Participant(id: 'e2', billId: 'bill-exact', name: 'B'),
      ],
      items: [
        BillItem(
          id: 'ei1',
          billId: 'bill-exact',
          participantId: 'e1',
          name: 'Soto',
          quantity: 1,
          totalPrice: 30000,
        ),
        BillItem(
          id: 'ei2',
          billId: 'bill-exact',
          participantId: 'e2',
          name: 'Rawon',
          quantity: 1,
          totalPrice: 30000,
        ),
      ],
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

  testWidgets('displays split shares, rounding surplus note, and persists paid toggles',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final db = await openMemoryDb(tester);
    addTearDown(() => tester.runAsync(db.close));

    final bill = _sampleGrabFoodBill();
    await tester.runAsync(() => db.saveBill(bill));

    await tester.pumpWidget(_wrap(SplitResultScreen(database: db, bill: bill)));
    await tester.pumpAndSettle();

    expect(find.text('Hasil split'), findsOneWidget);
    expect(find.text("Ciz n' Chic - Untar"), findsOneWidget);
    expect(find.text('18 Des 2026'), findsOneWidget);
    expect(find.text('Rp133.920'), findsOneWidget);
    expect(find.text('2/6 lunas'), findsOneWidget);
    expect(
      find.text('Total terkumpul Rp133.923 (pembulatan Rp1 ke atas).'),
      findsOneWidget,
    );

    expect(find.text('Rp22.854'), findsNWidgets(2));
    expect(find.text('Rp23.539'), findsOneWidget);
    expect(find.text('Rp24.225'), findsNWidgets(2));
    expect(find.text('Rp16.226'), findsOneWidget);
    expect(find.text('Lunas'), findsNWidgets(2));
    expect(find.text('Belum bayar'), findsNWidgets(4));

    expect(
      tester.widget<Text>(find.text('2/6 lunas')).style?.color,
      ZlipColors.paymentProgressLabelColor(2 / 6),
    );
    var gradients = tester
        .widgetList<DecoratedBox>(find.byType(DecoratedBox))
        .map((w) => w.decoration)
        .whereType<BoxDecoration>()
        .map((d) => d.gradient)
        .whereType<LinearGradient>()
        .toList();
    expect(gradients, contains(ZlipColors.paymentProgressGradient(2 / 6)));

    // Toggle remaining unpaid participants to reach 6/6 lunas.
    for (final name in ['Steven', 'listi', 'Naufal Hanif I', 'Sukron']) {
      await tester.ensureVisible(find.text(name));
      await tester.tap(find.text(name));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pumpAndSettle();
    }

    expect(find.text('6/6 lunas'), findsOneWidget);
    expect(find.text('Lunas'), findsNWidgets(6));
    expect(find.text('Belum bayar'), findsNothing);

    expect(
      tester.widget<Text>(find.text('6/6 lunas')).style?.color,
      ZlipColors.statusOkInk,
    );
    gradients = tester
        .widgetList<DecoratedBox>(find.byType(DecoratedBox))
        .map((w) => w.decoration)
        .whereType<BoxDecoration>()
        .map((d) => d.gradient)
        .whereType<LinearGradient>()
        .toList();
    expect(gradients, contains(ZlipColors.paymentProgressGradient(1.0)));

    final stored = await tester.runAsync(() => db.getBillById(bill.id));
    expect(stored!.participants.every((p) => p.isPaid), isTrue);
  });

  testWidgets('hides rounding surplus note when exact split has no surplus',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final db = await openMemoryDb(tester);
    addTearDown(() => tester.runAsync(db.close));

    final bill = _exactEvenBill();
    await tester.runAsync(() => db.saveBill(bill));

    await tester.pumpWidget(_wrap(SplitResultScreen(database: db, bill: bill)));
    await tester.pumpAndSettle();

    expect(find.text('Rp60.000'), findsOneWidget);
    expect(find.text('0/2 lunas'), findsOneWidget);
    expect(
      tester.widget<Text>(find.text('0/2 lunas')).style?.color,
      ZlipColors.textMuted,
    );
    expect(find.textContaining('Total terkumpul'), findsNothing);
  });

  testWidgets('Edit opens ReviewScreen, updates bill on save, and refreshes split',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final db = await openMemoryDb(tester);
    addTearDown(() => tester.runAsync(db.close));

    final bill = _exactEvenBill();
    await tester.runAsync(() => db.saveBill(bill));

    await tester.pumpWidget(_wrap(SplitResultScreen(database: db, bill: bill)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();

    expect(find.byType(ReviewScreen), findsOneWidget);
    await tester.tap(find.byTooltip('Edit info struk'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Warung Baru');
    await tester.tap(find.text('Simpan perubahan'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Hitung split'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();

    expect(find.byType(SplitResultScreen), findsOneWidget);
    expect(find.byType(ReviewScreen), findsNothing);
    expect(find.text('Warung Baru'), findsOneWidget);
  });

  testWidgets('menu Hapus tagihan confirms deletion, deletes from SQLite, and returns home',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final db = await openMemoryDb(tester);
    addTearDown(() => tester.runAsync(db.close));

    final bill = _exactEvenBill();
    await tester.runAsync(() => db.saveBill(bill));

    await tester.pumpWidget(
      MaterialApp(
        theme: ZlipTheme.light(),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => SplitResultScreen(database: db, bill: bill),
                  ),
                ),
                child: const Text('Open root result'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open root result'));
    await tester.pumpAndSettle();

    // Cancel keeps the bill.
    await tester.tap(find.byTooltip('Menu lainnya'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus tagihan'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus tagihan?'), findsOneWidget);

    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(find.byType(SplitResultScreen), findsOneWidget);

    // Confirm deletes and pops back to root.
    await tester.tap(find.byTooltip('Menu lainnya'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus tagihan'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Hapus'),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();

    expect(find.text('Open root result'), findsOneWidget);
    final stored = await tester.runAsync(() => db.getBillById(bill.id));
    expect(stored, isNull);
  });

  testWidgets('Salin teks copies compact text and Bagikan gambar captures ShareCardWidget PNG',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final db = await openMemoryDb(tester);
    addTearDown(() => tester.runAsync(db.close));

    final tempDir = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('zlip_widget_share_'),
    ))!;
    addTearDown(() async {
      await tester.runAsync(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });
    });

    String? copiedText;
    String? sharedFilePath;
    final shareService = ShareService(
      copyText: (text) async {
        copiedText = text;
      },
      getTempDirectory: () async => tempDir,
      shareFile: (path) async {
        sharedFilePath = path;
      },
      now: () => DateTime.fromMillisecondsSinceEpoch(1700000001234),
    );

    final bill = _sampleGrabFoodBill();
    await tester.runAsync(() => db.saveBill(bill));

    await tester.pumpWidget(
      _wrap(
        SplitResultScreen(
          database: db,
          bill: bill,
          shareService: shareService,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // No off-screen card mounted at rest.
    expect(find.byType(ShareCardWidget), findsNothing);

    await tester.tap(find.text('Salin teks'));
    await tester.pumpAndSettle();

    expect(copiedText, contains("Ciz n' Chic - Untar (18 Des 2026)"));
    expect(copiedText, contains('Ferdian: Rp22.854'));
    expect(copiedText, contains('Dihitung pakai Zlip'));
    expect(copiedText, isNot(contains('Rp133.920')));
    expect(find.text('Teks tagihan tersalin'), findsOneWidget);

    await tester.tap(find.text('Bagikan gambar'));
    // Step frames so SVG pre-warm, OverlayEntry mount/paint, and toImage finish
    // without hanging pumpAndSettle on the button's progress spinner.
    for (var i = 0; i < 12 && sharedFilePath == null; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    }
    await tester.pump();

    expect(sharedFilePath, isNotNull);
    expect(sharedFilePath, endsWith('zlip-split-1700000001234.png'));
    final fileSize = await tester.runAsync(() => File(sharedFilePath!).length());
    expect(fileSize, greaterThan(0));
    expect(find.byType(ShareCardWidget), findsNothing);
  });
}
