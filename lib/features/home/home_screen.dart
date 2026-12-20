import 'package:flutter_svg/flutter_svg.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zlip/core/theme/zlip_theme.dart';
import 'package:zlip/core/utils/formatters.dart';
import 'package:zlip/data/db/zlip_database.dart';
import 'package:zlip/data/models/bill.dart';
import 'package:zlip/features/ocr/grabfood_parser.dart';
import 'package:zlip/features/ocr/ocr_service.dart';
import 'package:zlip/features/ocr/receipt_parser.dart';
import 'package:zlip/features/review/review_screen.dart';
import 'package:zlip/features/settings/settings_screen.dart';
import 'package:zlip/features/split_result/split_result_screen.dart';

typedef PickReceiptImages = Future<List<String>> Function();
typedef ExtractOcrPages = Future<List<OcrPage>> Function(
  List<String> imagePaths,
);

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.database,
    this.pickImages,
    this.extractPages,
    this.parser = const GrabFoodParser(),
  });

  final ZlipDatabase database;
  final PickReceiptImages? pickImages;
  final ExtractOcrPages? extractPages;
  final ReceiptParser parser;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Bill> _bills = const [];
  bool _isLoading = true;
  bool _isScanning = false;

  @override
  void initState() {
    super.initState();
    _loadBills();
  }

  Future<void> _loadBills() async {
    final bills = await widget.database.getAllBills();
    if (!mounted) return;
    setState(() {
      _bills = bills;
      _isLoading = false;
    });
  }

  Future<List<String>> _defaultPickImages() async {
    final files = await ImagePicker().pickMultiImage(
      limit: OcrService.maxImages,
    );
    return files.map((file) => file.path).toList();
  }

  Future<List<OcrPage>> _defaultExtractPages(List<String> paths) async {
    final ocr = OcrService();
    try {
      return await ocr.extractPages(paths);
    } finally {
      await ocr.dispose();
    }
  }

  Future<void> _scanGrabFood() async {
    if (_isScanning) return;

    List<String> paths;
    try {
      paths = await (widget.pickImages ?? _defaultPickImages)();
    } catch (_) {
      if (!mounted) return;
      await _showScanRecoverySheet(
        title: 'Gagal membuka galeri',
        message:
            'Periksa izin foto perangkat lalu pilih ulang screenshot atau buat tagihan manual.',
      );
      return;
    }

    if (!mounted || paths.isEmpty) return;

    if (paths.length > OcrService.maxImages) {
      paths = paths.take(OcrService.maxImages).toList();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Maksimal 10 screenshot. 10 gambar pertama akan dipindai.',
            ),
          ),
        );
    }

    setState(() => _isScanning = true);
    try {
      final pages = await (widget.extractPages ?? _defaultExtractPages)(paths);
      if (!mounted) return;

      if (pages.isEmpty || !widget.parser.canParse(pages)) {
        setState(() => _isScanning = false);
        await _showScanRecoverySheet(
          title: 'Struk GrabFood tidak terbaca',
          message:
              'Pastikan gambar yang dipilih adalah screenshot struk pesanan GrabFood yang jelas.',
        );
        return;
      }

      final alias = await widget.database.getAliasSelfName();
      final receipt = widget.parser.parse(pages, selfAliasName: alias);
      if (!mounted) return;

      setState(() => _isScanning = false);
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ReviewScreen(
            database: widget.database,
            parsedReceipt: receipt,
          ),
        ),
      );
      await _loadBills();
    } catch (_) {
      if (!mounted) return;
      setState(() => _isScanning = false);
      await _showScanRecoverySheet(
        title: 'Gagal memindai screenshot',
        message:
            'Terjadi kendala saat membaca gambar. Pilih ulang screenshot atau buat tagihan manual.',
      );
    }
  }

  Future<void> _showScanRecoverySheet({
    required String title,
    required String message,
  }) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            ZlipSpacing.lg,
            ZlipSpacing.xl,
            ZlipSpacing.lg,
            ZlipSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: ZlipTypography.heading),
              const SizedBox(height: ZlipSpacing.sm),
              Text(
                message,
                style: ZlipTypography.body.copyWith(
                  color: ZlipColors.textMuted,
                ),
              ),
              const SizedBox(height: ZlipSpacing.xl),
              FilledButton(
                onPressed: () => Navigator.of(sheetContext).pop('retry'),
                child: const Text('Pilih ulang screenshot'),
              ),
              const SizedBox(height: ZlipSpacing.sm),
              OutlinedButton(
                onPressed: () => Navigator.of(sheetContext).pop('manual'),
                child: const Text('Buat tagihan manual'),
              ),
            ],
          ),
        ),
      ),
    );

    if (!mounted) return;
    if (action == 'retry') {
      await _scanGrabFood();
    } else if (action == 'manual') {
      await _openManualReview();
    }
  }

  Future<void> _openManualReview() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReviewScreen(database: widget.database),
      ),
    );
    await _loadBills();
  }

  Future<void> _openBill(Bill bill) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SplitResultScreen(
          database: widget.database,
          bill: bill,
        ),
      ),
    );
    await _loadBills();
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SettingsScreen(database: widget.database),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ZlipColors.surface,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DecoratedBox(
            decoration: const BoxDecoration(
              color: ZlipColors.surface,
              border: Border(bottom: BorderSide(color: ZlipColors.hairline)),
            ),
            child: SafeArea(
              bottom: false,
              child: SizedBox(
                height: ZlipSpacing.headerHeight,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: ZlipSpacing.lg,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const _ZlipWordmark(),
                      IconButton(
                        tooltip: 'Pengaturan',
                        onPressed: _openSettings,
                        icon: const Icon(
                          Icons.settings_outlined,
                          size: 22,
                          color: ZlipColors.textPrimary,
                        ),
                        constraints: const BoxConstraints.tightFor(
                          width: 40,
                          height: 40,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              color: ZlipColors.surface,
              border: Border(bottom: BorderSide(color: ZlipColors.hairline)),
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                ZlipSpacing.lg,
                ZlipSpacing.lg,
                ZlipSpacing.lg,
                ZlipSpacing.md,
              ),
              child: Text('Riwayat tagihan', style: ZlipTypography.heading),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: ZlipColors.primary),
                  )
                : _bills.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: ZlipSpacing.lg,
                          vertical: ZlipSpacing.xxl,
                        ),
                        child: Text(
                          'Belum ada tagihan. Pilih screenshot struk GrabFood untuk mulai bagi tagihan.',
                          style: ZlipTypography.body.copyWith(
                            color: ZlipColors.textMuted,
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: EdgeInsets.zero,
                        itemCount: _bills.length,
                        separatorBuilder: (_, _) => const Divider(),
                        itemBuilder: (context, index) {
                          final bill = _bills[index];
                          final isLast = index == _bills.length - 1;
                          return DecoratedBox(
                            decoration: BoxDecoration(
                              border: isLast
                                  ? const Border(
                                      bottom: BorderSide(
                                        color: ZlipColors.hairline,
                                      ),
                                    )
                                  : null,
                            ),
                            child: _BillHistoryRow(
                              bill: bill,
                              onTap: () => _openBill(bill),
                            ),
                          );
                        },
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
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton(
                      onPressed: _isScanning ? null : _scanGrabFood,
                      child: _isScanning
                          ? const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: ZlipColors.textMuted,
                                  ),
                                ),
                                SizedBox(width: 10),
                                Text('Memindai struk...'),
                              ],
                            )
                          : const Text('Scan struk GrabFood'),
                    ),
                    const SizedBox(height: ZlipSpacing.sm),
                    TextButton(
                      onPressed: _isScanning ? null : _openManualReview,
                      style: TextButton.styleFrom(
                        foregroundColor: ZlipColors.primary,
                        overlayColor: ZlipColors.primaryContainer,
                        minimumSize: const Size.fromHeight(40),
                        textStyle: ZlipTypography.bodyMedium,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(ZlipRadius.pill),
                        ),
                      ),
                      child: const Text('Buat tagihan manual'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ZlipWordmark extends StatelessWidget {
  const _ZlipWordmark();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Zlip',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SvgPicture.asset(
            'assets/branding/zlip-app-icon.svg',
            width: 26,
            height: 26,
          ),
          const SizedBox(width: 7),
          const Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'Zlip',
                style: TextStyle(
                  fontFamily: ZlipTypography.fontDisplay,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  height: 1,
                  letterSpacing: -0.6,
                  color: ZlipColors.textPrimary,
                ),
              ),
              SizedBox(width: 2),
              Padding(
                padding: EdgeInsets.only(bottom: 1.5),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: ZlipColors.accent,
                    shape: BoxShape.circle,
                  ),
                  child: SizedBox(width: 4.5, height: 4.5),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BillHistoryRow extends StatelessWidget {
  const _BillHistoryRow({
    required this.bill,
    required this.onTap,
  });

  final Bill bill;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final totalCount = bill.participants.length;
    final paidCount = bill.participants.where((p) => p.isPaid).length;
    final progress = totalCount > 0 ? paidCount / totalCount : 0.0;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return InkWell(
      onTap: onTap,
      hoverColor: ZlipColors.canvas,
      splashColor: ZlipColors.primaryContainer,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: ZlipSpacing.lg,
              vertical: ZlipSpacing.md,
            ),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Expanded(
                      child: Text(
                        bill.merchantName,
                        style: ZlipTypography.bodySemiBold,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: ZlipSpacing.md),
                    Text(
                      formatRupiah(bill.finalTotal),
                      style: ZlipTypography.tabular(ZlipTypography.bodySemiBold),
                      textAlign: TextAlign.right,
                    ),
                  ],
                ),
                const SizedBox(height: ZlipSpacing.xs),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      formatIsoDateId(bill.orderDate),
                      style: ZlipTypography.tabular(ZlipTypography.small),
                    ),
                    const Spacer(),
                    Text(
                      '$paidCount/$totalCount lunas',
                      style: ZlipTypography.tabular(
                        ZlipTypography.smallMedium.copyWith(
                          color:
                              ZlipColors.paymentProgressLabelColor(progress),
                        ),
                      ),
                      textAlign: TextAlign.right,
                    ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(
            height: 4,
            width: double.infinity,
            child: ColoredBox(
              color: ZlipColors.hairline,
              child: Align(
                alignment: Alignment.centerLeft,
                child: AnimatedFractionallySizedBox(
                  duration: disableAnimations
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
                  curve: const Cubic(0.22, 1, 0.36, 1),
                  widthFactor: progress,
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: ZlipColors.paymentProgressGradient(progress),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
