import 'package:material_ui/material_ui.dart';
import 'package:zlip/core/theme/zlip_theme.dart';
import 'package:zlip/data/models/bill.dart';

class OwnerSheetResult {
  const OwnerSheetResult({this.name, this.deleted = false});

  final String? name;
  final bool deleted;
}

Future<OwnerSheetResult?> showOwnerSheet(
  BuildContext context, {
  Participant? existing,
  List<String> currentOwnerNames = const [],
}) {
  return showModalBottomSheet<OwnerSheetResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: ZlipColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(ZlipRadius.sheet)),
    ),
    builder: (_) => _OwnerSheet(
      existing: existing,
      currentOwnerNames: currentOwnerNames,
    ),
  );
}

class _OwnerSheet extends StatefulWidget {
  const _OwnerSheet({
    this.existing,
    this.currentOwnerNames = const [],
  });

  final Participant? existing;
  final List<String> currentOwnerNames;

  @override
  State<_OwnerSheet> createState() => _OwnerSheetState();
}

class _OwnerSheetState extends State<_OwnerSheet> {
  late final TextEditingController _nameController;
  String? _errorText;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existing?.name ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _confirmDelete() async {
    final existing = widget.existing;
    if (existing == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: ZlipColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ZlipRadius.card),
        ),
        title: const Text('Hapus pemilik?', style: ZlipTypography.heading),
        content: Text(
          'Semua item milik ${existing.name} akan dipindahkan ke Belum ada pemilik.',
          style: ZlipTypography.body.copyWith(color: ZlipColors.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            style: TextButton.styleFrom(foregroundColor: ZlipColors.textMuted),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: ZlipColors.statusErrorInk,
              textStyle: ZlipTypography.bodySemiBold,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      Navigator.of(context).pop(const OwnerSheetResult(deleted: true));
    }
  }

  void _submit() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _errorText = 'Nama teman wajib diisi');
      return;
    }
    Navigator.of(context).pop(OwnerSheetResult(name: name));
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SheetHeader(
              title: _isEdit ? 'Edit pemilik' : 'Tambah pemilik',
              trailing: _isEdit
                  ? TextButton(
                      onPressed: _confirmDelete,
                      style: TextButton.styleFrom(
                        foregroundColor: ZlipColors.statusErrorInk,
                        overlayColor: ZlipColors.statusErrorBg,
                        padding: const EdgeInsets.symmetric(
                          horizontal: ZlipSpacing.sm,
                          vertical: ZlipSpacing.xs,
                        ),
                        minimumSize: const Size(44, 36),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(ZlipRadius.pill),
                        ),
                        textStyle: ZlipTypography.bodyMedium,
                      ),
                      child: const Text('Hapus'),
                    )
                  : IconButton(
                      tooltip: 'Tutup',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.close,
                        size: 20,
                        color: ZlipColors.textMuted,
                      ),
                      constraints: const BoxConstraints.tightFor(
                        width: 36,
                        height: 36,
                      ),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(ZlipSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Nama teman', style: ZlipTypography.labelSemiBold),
                  const SizedBox(height: ZlipSpacing.xs),
                  TextField(
                    controller: _nameController,
                    autofocus: true,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.done,
                    onChanged: (_) {
                      if (_errorText != null) setState(() => _errorText = null);
                    },
                    onSubmitted: (_) => _submit(),
                    style: ZlipTypography.body,
                    decoration: InputDecoration(
                      hintText: 'Contoh: Andreas',
                      hintStyle: ZlipTypography.body.copyWith(
                        color: ZlipColors.textMuted,
                      ),
                      errorText: _errorText,
                    ),
                  ),
                  const SizedBox(height: ZlipSpacing.md),
                  Text(
                    _isEdit
                        ? 'Jika pemilik dihapus, semua item miliknya otomatis dipindahkan ke Belum ada pemilik.'
                        : 'Nama ini langsung muncul di daftar pemilik dan bisa dipilih untuk item pesanan.',
                    style: ZlipTypography.small,
                  ),
                  if (!_isEdit && widget.currentOwnerNames.isNotEmpty) ...[
                    const SizedBox(height: ZlipSpacing.md),
                    Text(
                      'Pemilik saat ini: ${widget.currentOwnerNames.join(', ')}',
                      style: ZlipTypography.small,
                    ),
                  ],
                ],
              ),
            ),
            _SheetFooter(
              label: _isEdit ? 'Simpan perubahan' : 'Simpan pemilik',
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({required this.title, required this.trailing});

  final String title;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: ZlipColors.hairline)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          ZlipSpacing.lg,
          ZlipSpacing.sm,
          ZlipSpacing.sm,
          ZlipSpacing.md,
        ),
        child: Column(
          children: [
            Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(right: ZlipSpacing.sm),
              decoration: BoxDecoration(
                color: ZlipColors.hairline,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: ZlipSpacing.md),
            Row(
              children: [
                Expanded(child: Text(title, style: ZlipTypography.heading)),
                trailing,
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetFooter extends StatelessWidget {
  const _SheetFooter({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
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
            onPressed: onPressed,
            child: Text(label),
          ),
        ),
      ),
    );
  }
}
