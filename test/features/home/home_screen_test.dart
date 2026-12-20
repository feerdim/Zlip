import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:zlip/core/theme/zlip_theme.dart';
import 'package:zlip/data/db/zlip_database.dart';
import 'package:zlip/data/models/bill.dart';
import 'package:zlip/features/home/home_screen.dart';
import 'package:zlip/features/ocr/receipt_parser.dart';
import 'package:zlip/features/review/review_screen.dart';
import 'package:zlip/features/split_result/split_result_screen.dart';

OcrPage _validGrabFoodPage() => const OcrPage(
      width: 1080,
      height: 2400,
      lines: [
        OcrLine(text: '18 Des 2026, 10:41', left: 320, top: 180, right: 740, bottom: 216),
        OcrLine(text: "Ciz n' Chic - Untar", left: 190, top: 500, right: 590, bottom: 536),
        OcrLine(text: 'GF-577 • Diantar', left: 190, top: 560, right: 550, bottom: 596),
        OcrLine(text: 'Kamu: 1 hidangan', left: 40, top: 700, right: 400, bottom: 736),
        OcrLine(text: '1x Chic Schnitzel', left: 40, top: 790, right: 420, bottom: 826),
        OcrLine(text: '50.000', left: 890, top: 790, right: 1030, bottom: 826),
        OcrLine(text: 'Subtotal', left: 40, top: 900, right: 220, bottom: 936),
        OcrLine(text: 'Rp50.000', left: 830, top: 900, right: 1030, bottom: 936),
        OcrLine(text: 'Total Harga', left: 40, top: 980, right: 280, bottom: 1016),
        OcrLine(text: 'Rp50.000', left: 830, top: 980, right: 1030, bottom: 1016),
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

  testWidgets('renders empty state and dock actions', (tester) async {
    final db = await openMemoryDb(tester);
    addTearDown(() => tester.runAsync(db.close));

    await tester.pumpWidget(_wrap(HomeScreen(database: db)));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Zlip'), findsOneWidget);
    expect(find.text('Riwayat tagihan'), findsOneWidget);
    expect(
      find.text(
        'Belum ada tagihan. Pilih screenshot struk GrabFood untuk mulai bagi tagihan.',
      ),
      findsOneWidget,
    );
    expect(find.byTooltip('Pengaturan'), findsOneWidget);
    expect(find.text('Scan struk GrabFood'), findsOneWidget);
    expect(find.text('Buat tagihan manual'), findsOneWidget);
  });

  testWidgets('renders bill history with progress colors and opens result stub',
      (tester) async {
    final db = await openMemoryDb(tester);
    addTearDown(() => tester.runAsync(db.close));

    await tester.runAsync(() async {
      await db.saveBill(
        const Bill(
          id: 'bill-old',
          merchantName: 'Bakmi GM - Central Park',
          orderDate: '2026-12-15',
          finalTotal: 215400,
          createdAt: 1000,
          updatedAt: 1000,
          participants: [
            Participant(id: 'p1', billId: 'bill-old', name: 'A', isPaid: true),
            Participant(id: 'p2', billId: 'bill-old', name: 'B', isPaid: true),
          ],
        ),
      );
      await db.saveBill(
        const Bill(
          id: 'bill-new',
          merchantName: "Ciz n' Chic - Untar",
          orderDate: '2026-12-18',
          finalTotal: 133920,
          createdAt: 2000,
          updatedAt: 2000,
          participants: [
            Participant(id: 'p3', billId: 'bill-new', name: 'Ferdian', isPaid: true),
            Participant(id: 'p4', billId: 'bill-new', name: 'Andreas', isPaid: false),
          ],
        ),
      );
    });

    await tester.pumpWidget(_wrap(HomeScreen(database: db)));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();

    expect(find.text("Ciz n' Chic - Untar"), findsOneWidget);
    expect(find.text('18 Des 2026'), findsOneWidget);
    expect(find.text('Rp133.920'), findsOneWidget);
    expect(find.text('1/2 lunas'), findsOneWidget);
    expect(find.text('Bakmi GM - Central Park'), findsOneWidget);
    expect(find.text('15 Des 2026'), findsOneWidget);
    expect(find.text('Rp215.400'), findsOneWidget);
    expect(find.text('2/2 lunas'), findsOneWidget);

    final firstTop = tester.getTopLeft(find.text("Ciz n' Chic - Untar")).dy;
    final secondTop = tester.getTopLeft(find.text('Bakmi GM - Central Park')).dy;
    expect(firstTop, lessThan(secondTop));

    final halfLabel = tester.widget<Text>(find.text('1/2 lunas'));
    expect(
      halfLabel.style?.color,
      ZlipColors.paymentProgressLabelColor(0.5),
    );
    final fullLabel = tester.widget<Text>(find.text('2/2 lunas'));
    expect(fullLabel.style?.color, ZlipColors.statusOkInk);

    final gradients = tester
        .widgetList<DecoratedBox>(find.byType(DecoratedBox))
        .map((w) => w.decoration)
        .whereType<BoxDecoration>()
        .map((d) => d.gradient)
        .whereType<LinearGradient>()
        .toList();
    expect(gradients, contains(ZlipColors.paymentProgressGradient(0.5)));
    expect(gradients, contains(ZlipColors.paymentProgressGradient(1.0)));

    await tester.tap(find.text("Ciz n' Chic - Untar"));
    await tester.pumpAndSettle();
    expect(find.byType(SplitResultScreen), findsOneWidget);
  });

  testWidgets('scans valid GrabFood screenshot and navigates to ReviewScreen',
      (tester) async {
    final db = await openMemoryDb(tester);
    addTearDown(() => tester.runAsync(db.close));

    await tester.runAsync(() => db.setAliasSelfName('Ferdian'));

    await tester.pumpWidget(
      _wrap(
        HomeScreen(
          database: db,
          pickImages: () async => ['/tmp/grab_1.png'],
          extractPages: (_) async => [_validGrabFoodPage()],
        ),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Scan struk GrabFood'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();

    expect(find.byType(ReviewScreen), findsOneWidget);
    expect(find.text("Ciz n' Chic - Untar"), findsOneWidget);
    expect(find.text('1x Chic Schnitzel'), findsOneWidget);
  });

  testWidgets('shows recovery sheet for non-GrabFood image and opens manual review',
      (tester) async {
    final db = await openMemoryDb(tester);
    addTearDown(() => tester.runAsync(db.close));

    await tester.pumpWidget(
      _wrap(
        HomeScreen(
          database: db,
          pickImages: () async => ['/tmp/random.png'],
          extractPages: (_) async => const [
            OcrPage(
              width: 1080,
              height: 2400,
              lines: [
                OcrLine(text: 'Bukan struk', left: 100, top: 200, right: 400, bottom: 236),
              ],
            ),
          ],
        ),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Scan struk GrabFood'));
    await tester.pumpAndSettle();

    expect(find.text('Struk GrabFood tidak terbaca'), findsOneWidget);
    expect(find.text('Pilih ulang screenshot'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Buat tagihan manual'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ReviewScreen), findsOneWidget);
    expect(find.text('Tagihan baru'), findsOneWidget);
  });

  testWidgets('caps picked screenshots at 10 and informs user', (tester) async {
    final db = await openMemoryDb(tester);
    addTearDown(() => tester.runAsync(db.close));

    List<String>? receivedPaths;
    await tester.pumpWidget(
      _wrap(
        HomeScreen(
          database: db,
          pickImages: () async => List.generate(12, (i) => '/tmp/img_$i.png'),
          extractPages: (paths) async {
            receivedPaths = paths;
            return [_validGrabFoodPage()];
          },
        ),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Scan struk GrabFood'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();

    expect(receivedPaths, hasLength(10));
    expect(
      find.text('Maksimal 10 screenshot. 10 gambar pertama akan dipindai.'),
      findsOneWidget,
    );
  });
}
