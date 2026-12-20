import 'package:material_ui/material_ui.dart';
import 'package:zlip/core/theme/zlip_theme.dart';
import 'package:zlip/core/utils/formatters.dart';
import 'package:zlip/data/models/bill.dart';
import 'package:zlip/features/review/sheets/owner_sheet.dart';

class ItemSheetResult {
  const ItemSheetResult({
    this.name,
    this.notes,
    this.quantity = 1,
    this.totalPrice = 0,
    this.participantId,
    this.deleted = false,
  });

  final String? name;
  final String? notes;
  final int quantity;
  final int totalPrice;
  final String? participantId;
  final bool deleted;
}

Future<ItemSheetResult?> showItemSheet(
  BuildContext context, {
  BillItem? existing,
  required List<Participant> participants,
  required Participant Function(String name) onAddParticipant,
  String? initialParticipantId,
}) {
  return showModalBottomSheet<ItemSheetResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: ZlipColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(ZlipRadius.sheet)),
    ),
    builder: (_) => _ItemSheet(
      existing: existing,
      participants: participants,
      onAddParticipant: onAddParticipant,
      initialParticipantId: initialParticipantId,
    ),
  );
}

class _ItemSheet extends StatefulWidget {
  const _ItemSheet({
    this.existing,
    required this.participants,
    required this.onAddParticipant,
    this.initialParticipantId,
  });

  final BillItem? existing;
  final List<Participant> participants;
  final Participant Function(String name) onAddParticipant;
  final String? initialParticipantId;

  @override
  State<_ItemSheet> createState() => _ItemSheetState();
}

class _ItemSheetState extends State<_ItemSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _notesController;
  late final TextEditingController _priceController;
  late int _quantity;
  late String? _selectedOwnerId;
  late List<Participant> _participants;
  String? _nameError;
  String? _priceError;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _notesController = TextEditingController(text: existing?.notes ?? '');
    _priceController = TextEditingController(
      text: existing != null ? formatRupiah(existing.totalPrice) : '',
    );
    _quantity = existing?.quantity ?? 1;
    _selectedOwnerId = existing != null
        ? existing.participantId
        : widget.initialParticipantId;
    _participants = List<Participant>.of(widget.participants);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _notesController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _addOwnerInline() async {
    final result = await showOwnerSheet(
      context,
      currentOwnerNames: _participants.map((p) => p.name).toList(),
    );
    if (!mounted || result == null || result.deleted || result.name == null) {
      return;
    }
    final added = widget.onAddParticipant(result.name!);
    setState(() {
      _participants.add(added);
      _selectedOwnerId = added.id;
    });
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
        title: const Text('Hapus item?', style: ZlipTypography.heading),
        content: Text(
          '${existing.name} akan dihapus dari daftar struk.',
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
      Navigator.of(context).pop(const ItemSheetResult(deleted: true));
    }
  }

  void _submit() {
    final name = _nameController.text.trim();
    final parsedPrice = parseRupiah(_priceController.text);

    String? nameErr;
    String? priceErr;
    if (name.isEmpty) {
      nameErr = 'Nama menu wajib diisi';
    }
    if (parsedPrice == null || parsedPrice < 0) {
      priceErr = 'Masukkan harga valid';
    }
    if (nameErr != null || priceErr != null) {
      setState(() {
        _nameError = nameErr;
        _priceError = priceErr;
      });
      return;
    }

    Navigator.of(context).pop(
      ItemSheetResult(
        name: name,
        notes: _notesController.text.trim(),
        quantity: _quantity,
        totalPrice: parsedPrice!,
        participantId: _selectedOwnerId,
      ),
    );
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
            DecoratedBox(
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
                        Expanded(
                          child: Text(
                            _isEdit ? 'Edit item' : 'Tambah item',
                            style: ZlipTypography.heading,
                          ),
                        ),
                        if (_isEdit)
                          TextButton(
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
                                borderRadius:
                                    BorderRadius.circular(ZlipRadius.pill),
                              ),
                              textStyle: ZlipTypography.bodyMedium,
                            ),
                            child: const Text('Hapus'),
                          )
                        else
                          IconButton(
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
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(ZlipSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Nama menu', style: ZlipTypography.labelSemiBold),
                  const SizedBox(height: ZlipSpacing.xs),
                  TextField(
                    controller: _nameController,
                    autofocus: !_isEdit,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) {
                      if (_nameError != null) setState(() => _nameError = null);
                    },
                    style: ZlipTypography.body,
                    decoration: InputDecoration(
                      hintText: 'Contoh: Es Teh Manis',
                      hintStyle: ZlipTypography.body.copyWith(
                        color: ZlipColors.textMuted,
                      ),
                      errorText: _nameError,
                    ),
                  ),
                  const SizedBox(height: ZlipSpacing.lg),
                  Text(
                    _isEdit
                        ? 'Catatan atau topping'
                        : 'Catatan atau topping (opsional)',
                    style: ZlipTypography.labelSemiBold,
                  ),
                  const SizedBox(height: ZlipSpacing.xs),
                  TextField(
                    controller: _notesController,
                    textInputAction: TextInputAction.next,
                    style: ZlipTypography.body,
                    decoration: InputDecoration(
                      hintText: 'Contoh: less sugar, extra sambal',
                      hintStyle: ZlipTypography.body.copyWith(
                        color: ZlipColors.textMuted,
                      ),
                    ),
                  ),
                  const SizedBox(height: ZlipSpacing.lg),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Jumlah',
                              style: ZlipTypography.labelSemiBold,
                            ),
                            const SizedBox(height: ZlipSpacing.xs),
                            Container(
                              height: ZlipSpacing.ctaHeight,
                              padding: const EdgeInsets.symmetric(
                                horizontal: ZlipSpacing.sm,
                              ),
                              decoration: BoxDecoration(
                                color: ZlipColors.surface,
                                border: Border.all(color: ZlipColors.hairline),
                                borderRadius:
                                    BorderRadius.circular(ZlipRadius.cta),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  IconButton(
                                    tooltip: 'Kurangi jumlah',
                                    onPressed: _quantity > 1
                                        ? () => setState(() => _quantity--)
                                        : null,
                                    icon: const Icon(Icons.remove, size: 18),
                                    constraints: const BoxConstraints.tightFor(
                                      width: 32,
                                      height: 32,
                                    ),
                                    padding: EdgeInsets.zero,
                                  ),
                                  Text(
                                    '$_quantity',
                                    style: ZlipTypography.tabular(
                                      ZlipTypography.bodySemiBold,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Tambah jumlah',
                                    onPressed: () =>
                                        setState(() => _quantity++),
                                    icon: const Icon(Icons.add, size: 18),
                                    constraints: const BoxConstraints.tightFor(
                                      width: 32,
                                      height: 32,
                                    ),
                                    padding: EdgeInsets.zero,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: ZlipSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Harga total',
                              style: ZlipTypography.labelSemiBold,
                            ),
                            const SizedBox(height: ZlipSpacing.xs),
                            TextField(
                              controller: _priceController,
                              keyboardType: TextInputType.number,
                              textAlign: TextAlign.right,
                              textInputAction: TextInputAction.done,
                              onChanged: (_) {
                                if (_priceError != null) {
                                  setState(() => _priceError = null);
                                }
                              },
                              onSubmitted: (_) => _submit(),
                              style: ZlipTypography.tabular(
                                ZlipTypography.bodySemiBold,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Rp0',
                                hintStyle: ZlipTypography.tabular(
                                  ZlipTypography.body.copyWith(
                                    color: ZlipColors.textMuted,
                                  ),
                                ),
                                errorText: _priceError,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: ZlipSpacing.lg),
                  const Text('Pemilik', style: ZlipTypography.labelSemiBold),
                  const SizedBox(height: ZlipSpacing.sm),
                  Wrap(
                    spacing: ZlipSpacing.sm,
                    runSpacing: ZlipSpacing.sm,
                    children: [
                      for (final p in _participants)
                        _OwnerSelectPill(
                          label: p.name,
                          selected: _selectedOwnerId == p.id,
                          onTap: () => setState(() => _selectedOwnerId = p.id),
                        ),
                      _OwnerSelectPill(
                        label: 'Belum diatur',
                        selected: _selectedOwnerId == null,
                        onTap: () => setState(() => _selectedOwnerId = null),
                      ),
                      InkWell(
                        onTap: _addOwnerInline,
                        borderRadius: BorderRadius.circular(ZlipRadius.pill),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: ZlipSpacing.md,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: ZlipColors.accentSoft,
                            border: Border.all(color: ZlipColors.accentSoft),
                            borderRadius:
                                BorderRadius.circular(ZlipRadius.pill),
                          ),
                          child: Text(
                            '+ Pemilik',
                            style: ZlipTypography.labelSemiBold.copyWith(
                              color: ZlipColors.statusOkInk,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_isEdit) ...[
                    const SizedBox(height: ZlipSpacing.lg),
                    const Text(
                      'Untuk memecah item, ubah jumlah dan harga lalu tambah item baru untuk teman lain.',
                      style: ZlipTypography.small,
                    ),
                  ],
                ],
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
                    onPressed: _submit,
                    child: Text(_isEdit ? 'Simpan item' : 'Tambah item'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OwnerSelectPill extends StatelessWidget {
  const _OwnerSelectPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(ZlipRadius.pill),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: ZlipSpacing.md,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          color: selected ? ZlipColors.primaryContainer : ZlipColors.canvas,
          border: Border.all(
            color: selected ? ZlipColors.primary : Colors.transparent,
          ),
          borderRadius: BorderRadius.circular(ZlipRadius.pill),
        ),
        child: Text(
          label,
          style: (selected
                  ? ZlipTypography.labelSemiBold
                  : ZlipTypography.label)
              .copyWith(
            color: selected ? ZlipColors.primary : ZlipColors.textPrimary,
          ),
        ),
      ),
    );
  }
}
