import 'package:material_ui/material_ui.dart';
import 'package:zlip/core/theme/zlip_theme.dart';
import 'package:zlip/data/db/zlip_database.dart';
import 'package:zlip/features/home/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final database = await ZlipDatabase.open();
  runApp(ZlipApp(database: database));
}

class ZlipApp extends StatelessWidget {
  const ZlipApp({super.key, required this.database});

  final ZlipDatabase database;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Zlip',
      debugShowCheckedModeBanner: false,
      theme: ZlipTheme.light(),
      home: HomeScreen(database: database),
    );
  }
}
