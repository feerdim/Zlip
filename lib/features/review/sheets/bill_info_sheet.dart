import 'package:material_ui/material_ui.dart';
import 'package:zlip/core/theme/zlip_theme.dart';
import 'package:zlip/core/utils/formatters.dart';

class BillInfoSheetResult {
  const BillInfoSheetResult({
    required this.merchantName,
    required this.orderDate,
  });

  final String merchantName;
  final String orderDate;
}

Future<BillInfoSheetResult?> showBillInfoSheet(
  BuildContext context, {
  required String merchantName,
  required String orderDate,
}) {
  return showModalBottomSheet<BillInfoSheetResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: ZlipColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(ZlipRadius.sheet)),
    ),
    builder: (_) => _BillInfoSheet(
      merchantName: merchantName,
      orderDate: orderDate,
    ),
  );
}

Future<int?> showFinalTotalSheet(
  BuildContext context, {
  required int currentTotal,
}) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: ZlipColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(ZlipRadius.sheet)),
    ),
    builder: (_) => _FinalTotalSheet(currentTotal: currentTotal),
  );
}

class _BillInfoSheet extends StatefulWidget {
  const _BillInfoSheet({
    required this.merchantName,
    required this.orderDate,
  });

  final String merchantName;
  final String orderDate;

  @override
  State<_BillInfoSheet> createState() => _BillInfoSheetState();
}

class _BillInfoSheetState extends State<_BillInfoSheet> {
  late final TextEditingController _merchantController;
  late String _selectedDate;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _merchantController = TextEditingController(text: widget.merchantName);
    _selectedDate = widget.orderDate;
  }

  @override
  void dispose() {
    _merchantController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final initial = DateTime.tryParse(_selectedDate) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (!mounted || picked == null) return;
    setState(() => _selectedDate = toIsoDate(picked));
  }

  void _submit() {
    final merchant = _merchantController.text.trim();
    if (merchant.isEmpty) {
      setState(() => _errorText = 'Nama merchant wajib diisi');
      return;
    }
    Navigator.of(context).pop(
      BillInfoSheetResult(merchantName: merchant, orderDate: _selectedDate),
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
            _SimpleSheetHeader(title: 'Edit info struk'),
            Padding(
              padding: const EdgeInsets.all(ZlipSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Nama merchant',
                    style: ZlipTypography.labelSemiBold,
                  ),
                  const SizedBox(height: ZlipSpacing.xs),
                  TextField(
                    controller: _merchantController,
                    autofocus: true,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.done,
                    onChanged: (_) {
                      if (_errorText != null) setState(() => _errorText = null);
                    },
                    onSubmitted: (_) => _submit(),
                    style: ZlipTypography.body,
                    decoration: InputDecoration(
                      hintText: 'Contoh: Bakmi GM',
                      hintStyle: ZlipTypography.body.copyWith(
                        color: ZlipColors.textMuted,
                      ),
                      errorText: _errorText,
                    ),
                  ),
                  const SizedBox(height: ZlipSpacing.lg),
                  const Text(
                    'Tanggal pesanan',
                    style: ZlipTypography.labelSemiBold,
                  ),
                  const SizedBox(height: ZlipSpacing.xs),
                  InkWell(
                    onTap: _pickDate,
                    borderRadius: BorderRadius.circular(ZlipRadius.cta),
                    child: Container(
                      height: ZlipSpacing.ctaHeight,
                      padding: const EdgeInsets.symmetric(
                        horizontal: ZlipSpacing.lg,
                      ),
                      decoration: BoxDecoration(
                        color: ZlipColors.surface,
                        border: Border.all(color: ZlipColors.hairline),
                        borderRadius: BorderRadius.circular(ZlipRadius.cta),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            formatIsoDateId(_selectedDate),
                            style: ZlipTypography.tabular(ZlipTypography.body),
                          ),
                          const Icon(
                            Icons.calendar_today_outlined,
                            size: 18,
                            color: ZlipColors.textMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            _SimpleSheetFooter(label: 'Simpan perubahan', onPressed: _submit),
          ],
        ),
      ),
    );
  }
}

class _FinalTotalSheet extends StatefulWidget {
  const _FinalTotalSheet({required this.currentTotal});

  final int currentTotal;

  @override
  State<_FinalTotalSheet> createState() => _FinalTotalSheetState();
}

class _FinalTotalSheetState extends State<_FinalTotalSheet> {
  late final TextEditingController _totalController;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _totalController = TextEditingController(
      text: formatRupiah(widget.currentTotal),
    );
  }

  @override
  void dispose() {
    _totalController.dispose();
    super.dispose();
  }

  void _submit() {
    final parsed = parseRupiah(_totalController.text);
    if (parsed == null || parsed < 0) {
      setState(() => _errorText = 'Masukkan nominal valid');
      return;
    }
    Navigator.of(context).pop(parsed);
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
            _SimpleSheetHeader(title: 'Edit total tagihan'),
            Padding(
              padding: const EdgeInsets.all(ZlipSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Total tagihan',
                    style: ZlipTypography.labelSemiBold,
                  ),
                  const SizedBox(height: ZlipSpacing.xs),
                  TextField(
                    controller: _totalController,
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.right,
                    textInputAction: TextInputAction.done,
                    onChanged: (_) {
                      if (_errorText != null) setState(() => _errorText = null);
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
                      errorText: _errorText,
                    ),
                  ),
                  const SizedBox(height: ZlipSpacing.md),
                  const Text(
                    'Nominal akhir yang dibayar sesuai struk. Biaya dan diskon tetap dibagi proporsional ke total ini.',
                    style: ZlipTypography.small,
                  ),
                ],
              ),
            ),
            _SimpleSheetFooter(label: 'Simpan perubahan', onPressed: _submit),
          ],
        ),
      ),
    );
  }
}

class _SimpleSheetHeader extends StatelessWidget {
  const _SimpleSheetHeader({required this.title});

  final String title;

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
    );
  }
}

class _SimpleSheetFooter extends StatelessWidget {
  const _SimpleSheetFooter({required this.label, required this.onPressed});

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
