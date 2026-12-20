import 'package:material_ui/material_ui.dart';
import 'package:zlip/core/theme/zlip_theme.dart';
import 'package:zlip/core/utils/formatters.dart';
import 'package:zlip/data/models/bill.dart';

class AdjustmentSheetResult {
  const AdjustmentSheetResult({
    this.label,
    this.type = AdjustmentType.fee,
    this.amount = 0,
    this.deleted = false,
  });

  final String? label;
  final AdjustmentType type;
  final int amount;
  final bool deleted;
}

Future<AdjustmentSheetResult?> showAdjustmentSheet(
  BuildContext context, {
  BillAdjustment? existing,
}) {
  return showModalBottomSheet<AdjustmentSheetResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: ZlipColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(ZlipRadius.sheet)),
    ),
    builder: (_) => _AdjustmentSheet(existing: existing),
  );
}

class _AdjustmentSheet extends StatefulWidget {
  const _AdjustmentSheet({this.existing});

  final BillAdjustment? existing;

  @override
  State<_AdjustmentSheet> createState() => _AdjustmentSheetState();
}

class _AdjustmentSheetState extends State<_AdjustmentSheet> {
  late final TextEditingController _labelController;
  late final TextEditingController _amountController;
  late AdjustmentType _type;
  String? _labelError;
  String? _amountError;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _labelController = TextEditingController(text: existing?.label ?? '');
    _amountController = TextEditingController(
      text: existing != null ? formatRupiah(existing.amount) : '',
    );
    _type = existing?.type ?? AdjustmentType.fee;
  }

  @override
  void dispose() {
    _labelController.dispose();
    _amountController.dispose();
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
        title: Text(
          existing.type == AdjustmentType.fee ? 'Hapus biaya?' : 'Hapus diskon?',
          style: ZlipTypography.heading,
        ),
        content: Text(
          '${existing.label} akan dihapus dari ringkasan struk.',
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
      Navigator.of(context).pop(const AdjustmentSheetResult(deleted: true));
    }
  }

  void _submit() {
    final label = _labelController.text.trim();
    final parsed = parseRupiah(_amountController.text)?.abs();

    String? labelErr;
    String? amountErr;
    if (label.isEmpty) {
      labelErr = 'Keterangan wajib diisi';
    }
    if (parsed == null || parsed <= 0) {
      amountErr = 'Nominal harus lebih dari Rp0';
    }
    if (labelErr != null || amountErr != null) {
      setState(() {
        _labelError = labelErr;
        _amountError = amountErr;
      });
      return;
    }

    Navigator.of(context).pop(
      AdjustmentSheetResult(
        label: label,
        type: _type,
        amount: parsed!,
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
                            _isEdit
                                ? 'Edit biaya atau diskon'
                                : 'Tambah biaya atau diskon',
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
                  Container(
                    padding: const EdgeInsets.all(ZlipSpacing.xs),
                    decoration: BoxDecoration(
                      color: ZlipColors.canvas,
                      borderRadius: BorderRadius.circular(ZlipRadius.cta),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _SegmentOption(
                            label: 'Biaya (+)',
                            selected: _type == AdjustmentType.fee,
                            onTap: () =>
                                setState(() => _type = AdjustmentType.fee),
                          ),
                        ),
                        const SizedBox(width: ZlipSpacing.xs),
                        Expanded(
                          child: _SegmentOption(
                            label: 'Diskon (-)',
                            selected: _type == AdjustmentType.discount,
                            onTap: () =>
                                setState(() => _type = AdjustmentType.discount),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: ZlipSpacing.lg),
                  const Text('Keterangan', style: ZlipTypography.labelSemiBold),
                  const SizedBox(height: ZlipSpacing.xs),
                  TextField(
                    controller: _labelController,
                    autofocus: !_isEdit,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) {
                      if (_labelError != null) {
                        setState(() => _labelError = null);
                      }
                    },
                    style: ZlipTypography.body,
                    decoration: InputDecoration(
                      hintText: _type == AdjustmentType.fee
                          ? 'Contoh: Biaya kemasan, Ongkos kirim'
                          : 'Contoh: Diskon promo, Voucher ongkir',
                      hintStyle: ZlipTypography.body.copyWith(
                        color: ZlipColors.textMuted,
                      ),
                      errorText: _labelError,
                    ),
                  ),
                  const SizedBox(height: ZlipSpacing.lg),
                  const Text('Nominal', style: ZlipTypography.labelSemiBold),
                  const SizedBox(height: ZlipSpacing.xs),
                  TextField(
                    controller: _amountController,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.right,
                    textInputAction: TextInputAction.done,
                    onChanged: (_) {
                      if (_amountError != null) {
                        setState(() => _amountError = null);
                      }
                    },
                    onSubmitted: (_) => _submit(),
                    style: ZlipTypography.tabular(ZlipTypography.bodySemiBold),
                    decoration: InputDecoration(
                      hintText: 'Rp0',
                      hintStyle: ZlipTypography.tabular(
                        ZlipTypography.body.copyWith(
                          color: ZlipColors.textMuted,
                        ),
                      ),
                      errorText: _amountError,
                    ),
                  ),
                  const SizedBox(height: ZlipSpacing.lg),
                  const Text(
                    'Biaya dan diskon otomatis dibagi proporsional ke seluruh peserta.',
                    style: ZlipTypography.small,
                  ),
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
                    child: Text(
                      _isEdit ? 'Simpan perubahan' : 'Tambah ke struk',
                    ),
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

class _SegmentOption extends StatelessWidget {
  const _SegmentOption({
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
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? ZlipColors.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(ZlipRadius.pill),
        ),
        child: Text(
          label,
          style: (selected
                  ? ZlipTypography.labelSemiBold
                  : ZlipTypography.label)
              .copyWith(
            color: selected ? ZlipColors.primary : ZlipColors.textMuted,
          ),
        ),
      ),
    );
  }
}
