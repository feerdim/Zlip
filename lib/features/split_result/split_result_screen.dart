import 'package:flutter/rendering.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zlip/core/math/split_engine.dart';
import 'package:zlip/core/theme/zlip_theme.dart';
import 'package:zlip/core/utils/formatters.dart';
import 'package:zlip/data/db/zlip_database.dart';
import 'package:zlip/data/models/bill.dart';
import 'package:zlip/features/review/review_screen.dart';
import 'package:zlip/features/split_result/share_card_widget.dart';
import 'package:zlip/features/split_result/share_service.dart';

class SplitResultScreen extends StatefulWidget {
  const SplitResultScreen({
    super.key,
    required this.database,
    required this.bill,
    this.shareService = const ShareService(),
  });

  final ZlipDatabase database;
  final Bill bill;
  final ShareService shareService;

  @override
  State<SplitResultScreen> createState() => _SplitResultScreenState();
}

class _SplitResultScreenState extends State<SplitResultScreen> {
  static const _menuDelete = 'delete';

  late Bill _bill = widget.bill;
  late SplitResult _splitResult = _computeSplit(_bill);
  bool _isSharingImage = false;

  SplitResult _computeSplit(Bill bill) => SplitEngine.calculate(
        participants: bill.participants,
        items: bill.items,
        finalTotal: bill.finalTotal,
      );

  int _itemCountFor(String participantId) =>
      _bill.items.where((item) => item.participantId == participantId).length;

  void _showToast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(
            ZlipSpacing.lg,
            0,
            ZlipSpacing.lg,
            92,
          ),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  Future<void> _toggleParticipantPaid(Participant participant) async {
    final nextPaid = !participant.isPaid;
    final previousBill = _bill;
    final updatedParticipants = _bill.participants
        .map(
          (p) => p.id == participant.id ? p.copyWith(isPaid: nextPaid) : p,
        )
        .toList();
    final updatedBill = _bill.copyWith(participants: updatedParticipants);

    setState(() {
      _bill = updatedBill;
      _splitResult = _computeSplit(updatedBill);
    });

    try {
      await widget.database.setParticipantPaid(
        participant.id,
        isPaid: nextPaid,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _bill = previousBill;
        _splitResult = _computeSplit(previousBill);
      });
      _showToast('Gagal menyimpan status pembayaran. Coba lagi.');
    }
  }

  Future<void> _openEdit() async {
    final updated = await Navigator.of(context).push<Bill>(
      MaterialPageRoute<Bill>(
        builder: (_) => ReviewScreen(
          database: widget.database,
          existingBill: _bill,
        ),
      ),
    );
    if (!mounted) return;

    final nextBill = updated ?? await widget.database.getBillById(_bill.id);
    if (!mounted || nextBill == null) return;
    setState(() {
      _bill = nextBill;
      _splitResult = _computeSplit(nextBill);
    });
  }

  Future<void> _confirmAndDeleteBill() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: ZlipColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ZlipRadius.card),
        ),
        title: const Text('Hapus tagihan?', style: ZlipTypography.heading),
        content: Text(
          'Tagihan ${_bill.merchantName} dan seluruh status pembayarannya akan dihapus dari perangkat ini.',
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

    if (confirmed != true || !mounted) return;
    await widget.database.deleteBill(_bill.id);
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Future<void> _copyText() async {
    try {
      await widget.shareService.copySummaryText(
        bill: _bill,
        splitResult: _splitResult,
      );
      if (!mounted) return;
      _showToast('Teks tagihan tersalin');
    } catch (_) {
      if (!mounted) return;
      _showToast('Gagal menyalin teks tagihan. Coba lagi.');
    }
  }

  Future<void> _shareImage() async {
    if (_isSharingImage) return;
    setState(() => _isSharingImage = true);

    OverlayEntry? overlayEntry;
    try {
      try {
        const loader = SvgAssetLoader('assets/branding/zlip-app-icon.svg');
        await svg.cache.putIfAbsent(
          loader.cacheKey(context),
          () => loader.loadBytes(context),
        );
      } catch (_) {
        // Proceed with capture even if SVG pre-warm fails.
      }
      if (!mounted) return;

      final cardKey = GlobalKey();
      overlayEntry = OverlayEntry(
        builder: (_) => Positioned(
          left: -10000,
          top: 0,
          child: IgnorePointer(
            child: Material(
              type: MaterialType.transparency,
              child: RepaintBoundary(
                key: cardKey,
                child: ShareCardWidget(
                  bill: _bill,
                  splitResult: _splitResult,
                ),
              ),
            ),
          ),
        ),
      );

      final overlay = Overlay.of(context);
      overlay.insert(overlayEntry);

      await WidgetsBinding.instance.endOfFrame;
      for (var i = 0; i < 3; i++) {
        final renderObject = cardKey.currentContext?.findRenderObject();
        if (renderObject is RenderRepaintBoundary && !renderObject.debugNeedsPaint) {
          break;
        }
        await WidgetsBinding.instance.endOfFrame;
      }

      await widget.shareService.shareBoundaryImage(cardKey, pixelRatio: 3.0);
    } catch (_) {
      if (!mounted) return;
      _showToast('Gagal membuat gambar ringkasan. Coba lagi atau gunakan Salin teks.');
    } finally {
      overlayEntry?.remove();
      if (mounted) {
        setState(() => _isSharingImage = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final splits = _splitResult.splits;
    final totalCount = splits.length;
    final paidCount = splits.where((s) => s.participant.isPaid).length;
    final progress = totalCount > 0 ? paidCount / totalCount : 0.0;
    final hasRoundingSurplus =
        _splitResult.collectedTotal > _splitResult.finalTotal;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      backgroundColor: ZlipColors.surface,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Kembali',
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back, size: 22),
          constraints: const BoxConstraints.tightFor(width: 40, height: 40),
        ),
        title: const Text('Hasil split'),
        titleSpacing: ZlipSpacing.sm,
        actions: [
          TextButton(
            onPressed: _openEdit,
            style: TextButton.styleFrom(
              foregroundColor: ZlipColors.primary,
              overlayColor: ZlipColors.primaryContainer,
              minimumSize: const Size(44, 36),
              padding: const EdgeInsets.symmetric(horizontal: ZlipSpacing.sm),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(ZlipRadius.pill),
              ),
              textStyle: ZlipTypography.bodyMedium,
            ),
            child: const Text('Edit'),
          ),
          PopupMenuButton<String>(
            tooltip: 'Menu lainnya',
            icon: const Icon(
              Icons.more_vert,
              size: 20,
              color: ZlipColors.textPrimary,
            ),
            style: IconButton.styleFrom(
              fixedSize: const Size(40, 40),
              padding: EdgeInsets.zero,
            ),
            offset: const Offset(0, 48),
            color: ZlipColors.surface,
            surfaceTintColor: Colors.transparent,
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(ZlipRadius.cta),
              side: const BorderSide(color: ZlipColors.hairline),
            ),
            onSelected: (value) {
              if (value == _menuDelete) {
                _confirmAndDeleteBill();
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem<String>(
                value: _menuDelete,
                child: Text(
                  'Hapus tagihan',
                  style: ZlipTypography.bodyMedium.copyWith(
                    color: ZlipColors.statusErrorInk,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: ZlipSpacing.xs),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DecoratedBox(
            decoration: const BoxDecoration(
              color: ZlipColors.surface,
              border: Border(bottom: BorderSide(color: ZlipColors.hairline)),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: ZlipSpacing.lg,
                vertical: ZlipSpacing.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Expanded(
                        child: Text(
                          _bill.merchantName,
                          style: ZlipTypography.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: ZlipSpacing.md),
                      Text(
                        formatIsoDateId(_bill.orderDate),
                        style: ZlipTypography.tabular(ZlipTypography.small),
                      ),
                    ],
                  ),
                  const SizedBox(height: ZlipSpacing.sm),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            formatRupiah(_bill.finalTotal),
                            style: ZlipTypography.total,
                          ),
                        ),
                      ),
                      const SizedBox(width: ZlipSpacing.md),
                      Text(
                        '$paidCount/$totalCount lunas',
                        style: ZlipTypography.tabular(
                          ZlipTypography.labelSemiBold.copyWith(
                            color: ZlipColors.paymentProgressLabelColor(
                              progress,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: ZlipSpacing.sm),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: SizedBox(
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
                                gradient: ZlipColors.paymentProgressGradient(
                                  progress,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (hasRoundingSurplus) ...[
                    const SizedBox(height: ZlipSpacing.sm),
                    Text(
                      'Total terkumpul ${formatRupiah(_splitResult.collectedTotal)} (pembulatan Rp1 ke atas).',
                      style: ZlipTypography.tabular(ZlipTypography.small),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: EdgeInsets.zero,
              itemCount: splits.length,
              separatorBuilder: (_, _) => const Divider(),
              itemBuilder: (context, index) {
                final entry = splits[index];
                final isLast = index == splits.length - 1;
                return DecoratedBox(
                  decoration: BoxDecoration(
                    border: isLast
                        ? const Border(
                            bottom: BorderSide(color: ZlipColors.hairline),
                          )
                        : null,
                  ),
                  child: _ParticipantChecklistRow(
                    split: entry,
                    itemCount: _itemCountFor(entry.participant.id),
                    disableAnimations: disableAnimations,
                    onTap: () => _toggleParticipantPaid(entry.participant),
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
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _copyText,
                        child: const Text('Salin teks'),
                      ),
                    ),
                    const SizedBox(width: ZlipSpacing.md),
                    Expanded(
                      child: FilledButton(
                        onPressed: _isSharingImage ? null : _shareImage,
                        child: _isSharingImage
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
                                  SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      'Menyiapkan...',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              )
                            : const Text(
                                'Bagikan gambar',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                      ),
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

class _ParticipantChecklistRow extends StatelessWidget {
  const _ParticipantChecklistRow({
    required this.split,
    required this.itemCount,
    required this.disableAnimations,
    required this.onTap,
  });

  final ParticipantSplit split;
  final int itemCount;
  final bool disableAnimations;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isPaid = split.participant.isPaid;
    final nameStyle = isPaid
        ? ZlipTypography.bodyMedium.copyWith(color: ZlipColors.textMuted)
        : ZlipTypography.bodySemiBold;
    final amountStyle = ZlipTypography.tabular(
      isPaid
          ? ZlipTypography.bodyMedium.copyWith(color: ZlipColors.textMuted)
          : ZlipTypography.bodySemiBold,
    );
    final statusStyle = isPaid
        ? ZlipTypography.smallMedium.copyWith(color: ZlipColors.statusOkInk)
        : ZlipTypography.small;

    return Semantics(
      button: true,
      checked: isPaid,
      child: InkWell(
        onTap: onTap,
        hoverColor: ZlipColors.canvas,
        splashColor: ZlipColors.primaryContainer,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: ZlipSpacing.lg,
              vertical: ZlipSpacing.md,
            ),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: disableAnimations
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
                  curve: const Cubic(0.22, 1, 0.36, 1),
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: isPaid ? ZlipColors.statusOk : ZlipColors.surface,
                    border: Border.all(
                      color: isPaid ? ZlipColors.statusOk : ZlipColors.hairline,
                      width: isPaid ? 1 : 1.5,
                    ),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: isPaid
                      ? const Icon(
                          Icons.check,
                          size: 15,
                          color: ZlipColors.surface,
                        )
                      : null,
                ),
                const SizedBox(width: ZlipSpacing.md),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Flexible(
                        child: Text(
                          split.participant.name,
                          style: nameStyle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: ZlipSpacing.sm),
                      Text(
                        '$itemCount item',
                        style: ZlipTypography.tabular(ZlipTypography.small),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: ZlipSpacing.md),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      formatRupiah(split.finalShare),
                      style: amountStyle,
                      textAlign: TextAlign.right,
                    ),
                    Text(
                      isPaid ? 'Lunas' : 'Belum bayar',
                      style: statusStyle,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
