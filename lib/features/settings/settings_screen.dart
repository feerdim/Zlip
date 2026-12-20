import 'package:material_ui/material_ui.dart';
import 'package:zlip/core/theme/zlip_theme.dart';
import 'package:zlip/data/db/zlip_database.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.database,
  });

  final ZlipDatabase database;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _controller = TextEditingController();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadAlias();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadAlias() async {
    final alias = await widget.database.getAliasSelfName();
    if (!mounted) return;
    if (alias != null) {
      _controller.text = alias;
    }
  }

  Future<void> _save() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      await widget.database.setAliasSelfName(_controller.text);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Nama tersimpan')));
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ZlipColors.surface,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Kembali',
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back, size: 22),
          constraints: const BoxConstraints.tightFor(width: 40, height: 40),
        ),
        title: const Text('Pengaturan'),
        titleSpacing: ZlipSpacing.sm,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: ZlipSpacing.lg,
                      vertical: ZlipSpacing.xl,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Nama pengganti "Kamu" atau "You"',
                          style: ZlipTypography.bodySemiBold,
                        ),
                        const SizedBox(height: ZlipSpacing.sm),
                        TextField(
                          controller: _controller,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _save(),
                          style: ZlipTypography.body,
                          decoration: InputDecoration(
                            hintText: 'Contoh: Ferdian',
                            hintStyle: ZlipTypography.body.copyWith(
                              color: ZlipColors.textMuted,
                            ),
                          ),
                        ),
                        const SizedBox(height: ZlipSpacing.sm),
                        const Text(
                          'Otomatis mengganti label "Kamu" atau "You" saat memindai struk GrabFood Group Order. Kosongkan jika ingin tetap memakai label asli.',
                          style: ZlipTypography.small,
                        ),
                      ],
                    ),
                  ),
                  const Divider(),
                  const Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: ZlipSpacing.lg,
                      vertical: ZlipSpacing.xl,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Penyimpanan lokal',
                          style: ZlipTypography.bodySemiBold,
                        ),
                        SizedBox(height: ZlipSpacing.xs),
                        Text(
                          'Semua riwayat tagihan dan nama ini hanya tersimpan di perangkat ini. Tidak perlu akun atau login.',
                          style: ZlipTypography.small,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          DecoratedBox(
            decoration: const BoxDecoration(
              color: ZlipColors.surface,
              border: Border(top: BorderSide(color: ZlipColors.hairline)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  ZlipSpacing.lg,
                  ZlipSpacing.md,
                  ZlipSpacing.lg,
                  ZlipSpacing.xl,
                ),
                child: FilledButton(
                  onPressed: _isSaving ? null : _save,
                  child: const Text('Simpan'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
