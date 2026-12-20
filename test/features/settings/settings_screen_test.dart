import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:zlip/core/theme/zlip_theme.dart';
import 'package:zlip/data/db/zlip_database.dart';
import 'package:zlip/features/settings/settings_screen.dart';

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

  testWidgets('pre-fills alias, saves trimmed value, and shows confirmation',
      (tester) async {
    final db = await openMemoryDb(tester);
    addTearDown(() => tester.runAsync(db.close));

    await tester.runAsync(() => db.setAliasSelfName('Ferdian'));

    await tester.pumpWidget(_wrap(SettingsScreen(database: db)));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();

    expect(find.text('Pengaturan'), findsOneWidget);
    expect(find.text('Nama pengganti "Kamu" atau "You"'), findsOneWidget);
    expect(find.text('Ferdian'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '  Ferdian M.  ');
    await tester.tap(find.text('Simpan'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();

    expect(find.text('Nama tersimpan'), findsOneWidget);
    final saved = await tester.runAsync(db.getAliasSelfName);
    expect(saved, 'Ferdian M.');
  });

  testWidgets('clears alias_self_name when saved empty', (tester) async {
    final db = await openMemoryDb(tester);
    addTearDown(() => tester.runAsync(db.close));

    await tester.runAsync(() => db.setAliasSelfName('Ferdian'));

    await tester.pumpWidget(_wrap(SettingsScreen(database: db)));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '   ');
    await tester.tap(find.text('Simpan'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();

    expect(find.text('Nama tersimpan'), findsOneWidget);
    final saved = await tester.runAsync(db.getAliasSelfName);
    expect(saved, isNull);
  });
}
