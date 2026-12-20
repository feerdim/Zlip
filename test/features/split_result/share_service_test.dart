import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zlip/core/math/split_engine.dart';
import 'package:zlip/core/theme/zlip_theme.dart';
import 'package:zlip/data/models/bill.dart';
import 'package:zlip/features/split_result/share_card_widget.dart';
import 'package:zlip/features/split_result/share_service.dart';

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
          notes: 'mushroom, blackpepper',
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

void main() {
  test('formatSummaryText outputs compact GrabFood summary without total or items', () {
    final bill = _sampleGrabFoodBill();
    final split = SplitEngine.calculate(
      participants: bill.participants,
      items: bill.items,
      finalTotal: bill.finalTotal,
    );

    final text = ShareService.formatSummaryText(bill: bill, splitResult: split);

    expect(
      text,
      "Ciz n' Chic - Untar (18 Des 2026)\n"
      '\n'
      'Ferdian: Rp22.854\n'
      'Andreas: Rp23.539\n'
      'Steven: Rp24.225\n'
      'listi: Rp16.226\n'
      'Naufal Hanif I: Rp24.225\n'
      'Sukron: Rp22.854\n'
      '\n'
      'Dihitung pakai Zlip',
    );
    expect(text, isNot(contains('Total tagihan')));
    expect(text, isNot(contains('Rp133.920')));
    expect(text, isNot(contains('Chic Schnitzel')));
    expect(text, isNot(contains('Lunas')));
    expect(text, isNot(contains('Belum bayar')));
    expect(text, isNot(contains('—')));
  });

  test('sharePngBytes writes timestamped temp file and passes path to sharer', () async {
    final tempDir = await Directory.systemTemp.createTemp('zlip_share_test_');
    addTearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    String? sharedPath;
    final sampleBytes = Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10]);
    final service = ShareService(
      getTempDirectory: () async => tempDir,
      shareFile: (path) async {
        sharedPath = path;
      },
      now: () => DateTime.fromMillisecondsSinceEpoch(1700000000000),
    );

    final returnedPath = await service.sharePngBytes(sampleBytes);

    expect(sharedPath, returnedPath);
    expect(returnedPath, endsWith('zlip-split-1700000000000.png'));
    expect(await File(returnedPath).readAsBytes(), sampleBytes);
  });

  testWidgets('ShareCardWidget renders compact 390px card without DEC-006 forbidden rows',
      (tester) async {
    final bill = _sampleGrabFoodBill();
    final split = SplitEngine.calculate(
      participants: bill.participants,
      items: bill.items,
      finalTotal: bill.finalTotal,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: ZlipTheme.light(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: ShareCardWidget(bill: bill, splitResult: split),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final cardSize = tester.getSize(find.byType(ShareCardWidget));
    expect(cardSize.width, 390);

    expect(find.text("Ciz n' Chic - Untar"), findsOneWidget);
    expect(find.text('18 Des 2026'), findsOneWidget);
    expect(find.text('Ferdian'), findsOneWidget);
    expect(find.text('Rp22.854'), findsNWidgets(2));
    expect(find.text('Andreas'), findsOneWidget);
    expect(find.text('Rp23.539'), findsOneWidget);
    expect(find.text('Steven'), findsOneWidget);
    expect(find.text('Rp24.225'), findsNWidgets(2));
    expect(find.text('listi'), findsOneWidget);
    expect(find.text('Rp16.226'), findsOneWidget);
    expect(find.text('Naufal Hanif I'), findsOneWidget);
    expect(find.text('Sukron'), findsOneWidget);
    expect(find.text('Zlip'), findsOneWidget);

    expect(find.textContaining('Total tagihan'), findsNothing);
    expect(find.textContaining('Total terkumpul'), findsNothing);
    expect(find.text('Rp133.920'), findsNothing);
    expect(find.text('Rp133.923'), findsNothing);
    expect(find.textContaining('Chic Schnitzel'), findsNothing);
    expect(find.text('Lunas'), findsNothing);
    expect(find.text('Belum bayar'), findsNothing);
  });
}
