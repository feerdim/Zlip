import 'package:material_ui/material_ui.dart';
import 'package:zlip/core/math/reconciliation_engine.dart';
import 'package:zlip/core/theme/zlip_theme.dart';
import 'package:zlip/core/utils/formatters.dart';
import 'package:zlip/data/db/zlip_database.dart';
import 'package:zlip/data/models/bill.dart';
import 'package:zlip/data/models/parsed_receipt.dart';
import 'package:zlip/features/review/review_controller.dart';
import 'package:zlip/features/review/sheets/adjustment_sheet.dart';
import 'package:zlip/features/review/sheets/bill_info_sheet.dart';
import 'package:zlip/features/review/sheets/item_sheet.dart';
import 'package:zlip/features/review/sheets/owner_sheet.dart';
import 'package:zlip/features/split_result/split_result_screen.dart';

class ReviewScreen extends StatefulWidget {
  const ReviewScreen({
    super.key,
    required this.database,
    this.parsedReceipt,
    this.existingBill,
  });

  final ZlipDatabase database;
  final ParsedReceipt? parsedReceipt;
  final Bill? existingBill;

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  late final ReviewController _controller;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingBill;
    final parsed = widget.parsedReceipt;
    if (existing != null) {
      _controller = ReviewController.fromExistingBill(existing);
    } else if (parsed != null) {
      _controller = ReviewController.fromParsedReceipt(parsed);
    } else {
      _controller = ReviewController.manual();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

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

  Future<void> _openAddOwner() async {
    final result = await showOwnerSheet(
      context,
      currentOwnerNames: _controller.participants.map((p) => p.name).toList(),
    );
    if (!mounted || result == null || result.deleted || result.name == null) {
      return;
    }
    _controller.addParticipant(result.name!);
  }

  Future<void> _openEditOwner(Participant participant) async {
    final result = await showOwnerSheet(context, existing: participant);
    if (!mounted || result == null) return;
    if (result.deleted) {
      _controller.deleteParticipant(participant.id);
    } else if (result.name != null) {
      _controller.renameParticipant(participant.id, result.name!);
    }
  }

  Future<void> _openAddItem() async {
    final activeFilter = _controller.activeFilter;
    final initialOwnerId = (activeFilter != ReviewController.filterAll &&
            activeFilter != ReviewController.filterUnassigned)
        ? activeFilter
        : null;

    final result = await showItemSheet(
      context,
      participants: _controller.participants,
      onAddParticipant: _controller.addParticipant,
      initialParticipantId: initialOwnerId,
    );
    if (!mounted || result == null || result.deleted || result.name == null) {
      return;
    }
    _controller.addItem(
      name: result.name!,
      notes: result.notes,
      quantity: result.quantity,
      totalPrice: result.totalPrice,
      participantId: result.participantId,
    );
    _showToast('Item ditambahkan');
  }

  Future<void> _openEditItem(BillItem item) async {
    final result = await showItemSheet(
      context,
      existing: item,
      participants: _controller.participants,
      onAddParticipant: _controller.addParticipant,
    );
    if (!mounted || result == null) return;
    if (result.deleted) {
      _controller.deleteItem(item.id);
    } else if (result.name != null) {
      _controller.updateItem(
        id: item.id,
        name: result.name!,
        notes: result.notes,
        quantity: result.quantity,
        totalPrice: result.totalPrice,
        participantId: result.participantId,
      );
      _showToast('Item diperbarui');
    }
  }

  Future<void> _openAddAdjustment() async {
    final result = await showAdjustmentSheet(context);
    if (!mounted || result == null || result.deleted || result.label == null) {
      return;
    }
    _controller.addAdjustment(
      label: result.label!,
      type: result.type,
      amount: result.amount,
    );
  }

  Future<void> _openEditAdjustment(BillAdjustment adj) async {
    final result = await showAdjustmentSheet(context, existing: adj);
    if (!mounted || result == null) return;
    if (result.deleted) {
      _controller.deleteAdjustment(adj.id);
    } else if (result.label != null) {
      _controller.updateAdjustment(
        id: adj.id,
        label: result.label!,
        type: result.type,
        amount: result.amount,
      );
    }
  }

  Future<void> _openEditBillInfo() async {
    final result = await showBillInfoSheet(
      context,
      merchantName: _controller.merchantName,
      orderDate: _controller.orderDate,
    );
    if (!mounted || result == null) return;
    _controller.updateBillInfo(
      merchantName: result.merchantName,
      orderDate: result.orderDate,
    );
  }

  Future<void> _openEditFinalTotal() async {
    final updated = await showFinalTotalSheet(
      context,
      currentTotal: _controller.finalTotal,
    );
    if (!mounted || updated == null) return;
    _controller.updateFinalTotal(updated);
  }

  Future<void> _calculateSplit() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      final savedBill = await _controller.saveAndBuildBill(widget.database);
      if (!mounted || savedBill == null) return;
      if (widget.existingBill != null) {
        Navigator.of(context).pop(savedBill);
        return;
      }
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SplitResultScreen(
            database: widget.database,
            bill: savedBill,
          ),
        ),
      );
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final recon = _controller.reconciliation;
        final unassigned = _controller.unassignedItems;
        final showBanner =
            _controller.items.isNotEmpty || _controller.finalTotal > 0;

        return Scaffold(
          backgroundColor: ZlipColors.surface,
          appBar: AppBar(
            leading: IconButton(
              tooltip: 'Kembali',
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.arrow_back, size: 22),
              constraints: const BoxConstraints.tightFor(width: 40, height: 40),
            ),
            title: const Text('Review struk'),
            titleSpacing: ZlipSpacing.sm,
            bottom: const PreferredSize(
              preferredSize: Size.fromHeight(1),
              child: Divider(),
            ),
          ),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (showBanner) _ReconciliationBanner(result: recon),
              _OwnerFilterBar(
                participants: _controller.participants,
                unassignedCount: unassigned.length,
                activeFilter: _controller.activeFilter,
                onSelectFilter: _controller.setFilter,
                onAddOwner: _openAddOwner,
              ),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _MerchantHeaderRow(
                        merchantName: _controller.merchantName,
                        orderDate: _controller.orderDate,
                        onEdit: _openEditBillInfo,
                      ),
                      for (final participant in _controller.visibleParticipants)
                        _ParticipantGroup(
                          participant: participant,
                          items: _controller.itemsForParticipant(participant.id),
                          subtotal:
                              _controller.subtotalForParticipant(participant.id),
                          onEditOwner: () => _openEditOwner(participant),
                          onEditItem: _openEditItem,
                        ),
                      if (_controller.showUnassignedGroup)
                        _UnassignedGroup(
                          items: unassigned,
                          subtotal: _controller.unassignedSubtotal,
                          onSelectItem: _openEditItem,
                        ),
                      DecoratedBox(
                        decoration: const BoxDecoration(
                          border: Border(
                            top: BorderSide(color: ZlipColors.hairline),
                          ),
                        ),
                        child: InkWell(
                          onTap: _openAddItem,
                          hoverColor: ZlipColors.canvas,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: ZlipSpacing.lg,
                              vertical: ZlipSpacing.md,
                            ),
                            child: Text(
                              '+ Tambah item',
                              style: ZlipTypography.bodyMedium.copyWith(
                                color: ZlipColors.primary,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: ZlipSpacing.lg,
                        ),
                        child: _DashedDivider(),
                      ),
                      _FinancialSummary(
                        itemsSubtotal: recon.itemsSubtotal,
                        adjustments: _controller.adjustments,
                        onEditAdjustment: _openEditAdjustment,
                        onAddAdjustment: _openAddAdjustment,
                      ),
                      const Divider(),
                      InkWell(
                        onTap: _openEditFinalTotal,
                        hoverColor: ZlipColors.canvas,
                        child: Padding(
                          padding: const EdgeInsets.all(ZlipSpacing.lg),
                          child: Row(
                            children: [
                              const Expanded(
                                child: Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        'Total tagihan',
                                        style: ZlipTypography.headingBold,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    SizedBox(width: ZlipSpacing.xs),
                                    Tooltip(
                                      message: 'Edit total tagihan',
                                      child: Icon(
                                        Icons.edit_outlined,
                                        size: 16,
                                        color: ZlipColors.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: ZlipSpacing.md),
                              Text(
                                formatRupiah(_controller.finalTotal),
                                style: ZlipTypography.tabular(
                                  ZlipTypography.headingBold,
                                ),
                                textAlign: TextAlign.right,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              _StickyBottomBar(
                reconciliation: recon,
                isSaving: _isSaving,
                onCalculate: _calculateSplit,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ReconciliationBanner extends StatelessWidget {
  const _ReconciliationBanner({required this.result});

  final ReconciliationResult result;

  @override
  Widget build(BuildContext context) {
    final isBalanced = result.isBalanced;
    final bg = isBalanced ? ZlipColors.statusOkBg : ZlipColors.statusWarnBg;
    final strip = isBalanced ? ZlipColors.statusOk : ZlipColors.statusWarn;
    final titleColor =
        isBalanced ? ZlipColors.statusOkInk : ZlipColors.statusWarnInk;
    final subtitleColor =
        isBalanced ? ZlipColors.statusOkInk : ZlipColors.textMuted;

    final title = isBalanced
        ? 'Total struk cocok'
        : 'Selisih ${formatRupiah(result.dominantDiff.abs())} dari total struk';
    final subtitle = isBalanced
        ? 'Jumlah item, biaya, dan diskon sesuai dengan total tagihan.'
        : 'Periksa item atau biaya yang mungkin terlewat.';

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: bg,
        border: Border(
          left: BorderSide(color: strip, width: 4),
          bottom: const BorderSide(color: ZlipColors.hairline),
        ),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: ZlipSpacing.lg,
        vertical: ZlipSpacing.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isBalanced
                ? Icons.check_circle_outline
                : Icons.warning_amber_rounded,
            size: 20,
            color: titleColor,
          ),
          const SizedBox(width: ZlipSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: ZlipTypography.tabular(
                    ZlipTypography.labelSemiBold.copyWith(color: titleColor),
                  ),
                ),
                const SizedBox(height: ZlipSpacing.xs),
                Text(
                  subtitle,
                  style: ZlipTypography.small.copyWith(color: subtitleColor),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OwnerFilterBar extends StatelessWidget {
  const _OwnerFilterBar({
    required this.participants,
    required this.unassignedCount,
    required this.activeFilter,
    required this.onSelectFilter,
    required this.onAddOwner,
  });

  final List<Participant> participants;
  final int unassignedCount;
  final String activeFilter;
  final ValueChanged<String> onSelectFilter;
  final VoidCallback onAddOwner;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: ZlipColors.surface,
        border: Border(bottom: BorderSide(color: ZlipColors.hairline)),
      ),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(
                ZlipSpacing.lg,
                ZlipSpacing.md,
                ZlipSpacing.md,
                ZlipSpacing.md,
              ),
              child: Row(
                children: [
                  _FilterPill(
                    label: 'Semua',
                    selected: activeFilter == ReviewController.filterAll,
                    onTap: () => onSelectFilter(ReviewController.filterAll),
                  ),
                  for (final p in participants) ...[
                    const SizedBox(width: ZlipSpacing.sm),
                    _FilterPill(
                      label: p.name,
                      selected: activeFilter == p.id,
                      onTap: () => onSelectFilter(p.id),
                    ),
                  ],
                  if (unassignedCount > 0) ...[
                    const SizedBox(width: ZlipSpacing.sm),
                    _FilterPill(
                      label: 'Belum diatur ($unassignedCount)',
                      selected:
                          activeFilter == ReviewController.filterUnassigned,
                      isError: true,
                      onTap: () =>
                          onSelectFilter(ReviewController.filterUnassigned),
                    ),
                  ],
                ],
              ),
            ),
          ),
          DecoratedBox(
            decoration: const BoxDecoration(
              color: ZlipColors.surface,
              border: Border(left: BorderSide(color: ZlipColors.hairline)),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                ZlipSpacing.md,
                ZlipSpacing.md,
                ZlipSpacing.lg,
                ZlipSpacing.md,
              ),
              child: InkWell(
                onTap: onAddOwner,
                borderRadius: BorderRadius.circular(ZlipRadius.pill),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: ZlipSpacing.md,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: ZlipColors.accentSoft,
                    border: Border.all(color: ZlipColors.accentSoft),
                    borderRadius: BorderRadius.circular(ZlipRadius.pill),
                  ),
                  child: Text(
                    '+ Pemilik',
                    style: ZlipTypography.labelSemiBold.copyWith(
                      color: ZlipColors.statusOkInk,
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

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.isError = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final bg = isError
        ? ZlipColors.statusErrorBg
        : (selected ? ZlipColors.primaryContainer : ZlipColors.canvas);
    final border = isError
        ? ZlipColors.statusErrorBorder
        : (selected ? ZlipColors.primary : Colors.transparent);
    final textColor = isError
        ? ZlipColors.statusErrorInk
        : (selected ? ZlipColors.primary : ZlipColors.textPrimary);
    final baseStyle = (isError || selected)
        ? ZlipTypography.labelSemiBold
        : ZlipTypography.label;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(ZlipRadius.pill),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: ZlipSpacing.md,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          color: bg,
          border: Border.all(
            color: border,
            width: isError && selected ? 1.5 : 1,
          ),
          borderRadius: BorderRadius.circular(ZlipRadius.pill),
        ),
        child: Text(
          label,
          style: ZlipTypography.tabular(baseStyle.copyWith(color: textColor)),
        ),
      ),
    );
  }
}

class _MerchantHeaderRow extends StatelessWidget {
  const _MerchantHeaderRow({
    required this.merchantName,
    required this.orderDate,
    required this.onEdit,
  });

  final String merchantName;
  final String orderDate;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: ZlipColors.hairline)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: ZlipSpacing.lg,
          vertical: ZlipSpacing.md,
        ),
        child: Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      merchantName,
                      style: ZlipTypography.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: ZlipSpacing.xs),
                  IconButton(
                    tooltip: 'Edit info struk',
                    onPressed: onEdit,
                    icon: const Icon(
                      Icons.edit_outlined,
                      size: 16,
                      color: ZlipColors.primary,
                    ),
                    constraints: const BoxConstraints.tightFor(
                      width: 28,
                      height: 28,
                    ),
                    padding: EdgeInsets.zero,
                  ),
                ],
              ),
            ),
            const SizedBox(width: ZlipSpacing.md),
            Text(
              formatIsoDateId(orderDate),
              style: ZlipTypography.tabular(ZlipTypography.small),
            ),
          ],
        ),
      ),
    );
  }
}

class _ParticipantGroup extends StatelessWidget {
  const _ParticipantGroup({
    required this.participant,
    required this.items,
    required this.subtotal,
    required this.onEditOwner,
    required this.onEditItem,
  });

  final Participant participant;
  final List<BillItem> items;
  final int subtotal;
  final VoidCallback onEditOwner;
  final ValueChanged<BillItem> onEditItem;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: const BoxDecoration(
            color: ZlipColors.primaryContainer,
            border: Border(bottom: BorderSide(color: ZlipColors.hairline)),
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: ZlipSpacing.lg,
            vertical: ZlipSpacing.sm,
          ),
          child: Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        participant.name,
                        style: ZlipTypography.labelSemiBold.copyWith(
                          color: ZlipColors.primary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: ZlipSpacing.xs),
                    IconButton(
                      tooltip: 'Edit pemilik ${participant.name}',
                      onPressed: onEditOwner,
                      icon: const Icon(
                        Icons.edit_outlined,
                        size: 16,
                        color: ZlipColors.primary,
                      ),
                      constraints: const BoxConstraints.tightFor(
                        width: 26,
                        height: 26,
                      ),
                      padding: EdgeInsets.zero,
                    ),
                    const SizedBox(width: ZlipSpacing.xs),
                    Text(
                      '${items.length} item',
                      style: ZlipTypography.tabular(ZlipTypography.small),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: ZlipSpacing.md),
              Text(
                formatRupiah(subtotal),
                style: ZlipTypography.tabular(
                  ZlipTypography.smallMedium.copyWith(
                    color: ZlipColors.textPrimary,
                  ),
                ),
                textAlign: TextAlign.right,
              ),
            ],
          ),
        ),
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const Divider(),
          _AssignedItemRow(
            item: items[i],
            onTap: () => onEditItem(items[i]),
          ),
        ],
        const Divider(),
      ],
    );
  }
}

class _AssignedItemRow extends StatelessWidget {
  const _AssignedItemRow({required this.item, required this.onTap});

  final BillItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      hoverColor: ZlipColors.canvas,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: ZlipSpacing.lg,
          vertical: ZlipSpacing.md,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${item.quantity}x ${item.name}',
                    style: ZlipTypography.tabular(ZlipTypography.bodyMedium),
                  ),
                  if (item.notes != null && item.notes!.isNotEmpty) ...[
                    const SizedBox(height: ZlipSpacing.xs),
                    Text(item.notes!, style: ZlipTypography.small),
                  ],
                ],
              ),
            ),
            const SizedBox(width: ZlipSpacing.md),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  formatRupiah(item.totalPrice),
                  style: ZlipTypography.tabular(ZlipTypography.bodyMedium),
                  textAlign: TextAlign.right,
                ),
                const SizedBox(width: ZlipSpacing.xs),
                const Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: ZlipColors.textMuted,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _UnassignedGroup extends StatelessWidget {
  const _UnassignedGroup({
    required this.items,
    required this.subtotal,
    required this.onSelectItem,
  });

  final List<BillItem> items;
  final int subtotal;
  final ValueChanged<BillItem> onSelectItem;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: const BoxDecoration(
            color: ZlipColors.statusErrorBg,
            border: Border(
              left: BorderSide(color: ZlipColors.statusError, width: 4),
              bottom: BorderSide(color: ZlipColors.hairline),
            ),
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: ZlipSpacing.lg,
            vertical: ZlipSpacing.sm,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Belum ada pemilik (${items.length})',
                  style: ZlipTypography.tabular(
                    ZlipTypography.labelSemiBold.copyWith(
                      color: ZlipColors.statusErrorInk,
                    ),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: ZlipSpacing.md),
              Text(
                formatRupiah(subtotal),
                style: ZlipTypography.tabular(
                  ZlipTypography.smallMedium.copyWith(
                    color: ZlipColors.statusErrorInk,
                  ),
                ),
                textAlign: TextAlign.right,
              ),
            ],
          ),
        ),
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const Divider(),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: ZlipSpacing.lg,
              vertical: ZlipSpacing.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${items[i].quantity}x ${items[i].name}',
                            style: ZlipTypography.tabular(
                              ZlipTypography.bodyMedium,
                            ),
                          ),
                          if (items[i].notes != null &&
                              items[i].notes!.isNotEmpty) ...[
                            const SizedBox(height: ZlipSpacing.xs),
                            Text(items[i].notes!, style: ZlipTypography.small),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: ZlipSpacing.md),
                    Text(
                      formatRupiah(items[i].totalPrice),
                      style: ZlipTypography.tabular(ZlipTypography.bodyMedium),
                      textAlign: TextAlign.right,
                    ),
                  ],
                ),
                const SizedBox(height: ZlipSpacing.sm),
                InkWell(
                  onTap: () => onSelectItem(items[i]),
                  borderRadius: BorderRadius.circular(ZlipRadius.pill),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: ZlipSpacing.sm,
                      vertical: ZlipSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: ZlipColors.statusErrorBg,
                      border: Border.all(color: ZlipColors.statusErrorBorder),
                      borderRadius: BorderRadius.circular(ZlipRadius.pill),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Pilih pemilik',
                          style: ZlipTypography.smallMedium.copyWith(
                            color: ZlipColors.statusErrorInk,
                          ),
                        ),
                        const SizedBox(width: ZlipSpacing.xs),
                        const Icon(
                          Icons.keyboard_arrow_down,
                          size: 16,
                          color: ZlipColors.statusErrorInk,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _FinancialSummary extends StatelessWidget {
  const _FinancialSummary({
    required this.itemsSubtotal,
    required this.adjustments,
    required this.onEditAdjustment,
    required this.onAddAdjustment,
  });

  final int itemsSubtotal;
  final List<BillAdjustment> adjustments;
  final ValueChanged<BillAdjustment> onEditAdjustment;
  final VoidCallback onAddAdjustment;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: ZlipSpacing.lg,
        vertical: ZlipSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Subtotal item',
                  style: ZlipTypography.bodySemiBold,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: ZlipSpacing.md),
              Text(
                formatRupiah(itemsSubtotal),
                style: ZlipTypography.tabular(ZlipTypography.bodySemiBold),
                textAlign: TextAlign.right,
              ),
            ],
          ),
          for (final adj in adjustments)
            InkWell(
              onTap: () => onEditAdjustment(adj),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: ZlipSpacing.xs),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        adj.label,
                        style: ZlipTypography.body.copyWith(
                          color: adj.type == AdjustmentType.discount
                              ? ZlipColors.statusOkInk
                              : ZlipColors.textMuted,
                        ),
                      ),
                    ),
                    const SizedBox(width: ZlipSpacing.md),
                    Text(
                      formatRupiah(
                        adj.type == AdjustmentType.discount
                            ? -adj.amount
                            : adj.amount,
                        showSign: true,
                      ),
                      style: ZlipTypography.tabular(
                        ZlipTypography.body.copyWith(
                          color: adj.type == AdjustmentType.discount
                              ? ZlipColors.statusOkInk
                              : ZlipColors.textMuted,
                        ),
                      ),
                      textAlign: TextAlign.right,
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: ZlipSpacing.xs),
          Align(
            alignment: Alignment.centerLeft,
            child: InkWell(
              onTap: onAddAdjustment,
              borderRadius: BorderRadius.circular(ZlipRadius.pill),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: ZlipSpacing.xs),
                child: Text(
                  '+ Tambah biaya atau diskon',
                  style: ZlipTypography.labelSemiBold.copyWith(
                    color: ZlipColors.primary,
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

class _StickyBottomBar extends StatelessWidget {
  const _StickyBottomBar({
    required this.reconciliation,
    required this.isSaving,
    required this.onCalculate,
  });

  final ReconciliationResult reconciliation;
  final bool isSaving;
  final VoidCallback onCalculate;

  @override
  Widget build(BuildContext context) {
    final canCalculate = reconciliation.canCalculate;
    final unassignedCount = reconciliation.unassignedCount;

    String? blockMessage;
    String ctaLabel = 'Hitung split';
    if (!canCalculate) {
      if (unassignedCount > 0) {
        blockMessage = '$unassignedCount item belum memiliki pemilik';
        ctaLabel = 'Tentukan pemilik semua item';
      } else if (reconciliation.itemCount == 0) {
        blockMessage = 'Tambahkan minimal 1 item untuk menghitung split';
      } else {
        blockMessage = 'Total harga item harus lebih dari Rp0';
      }
    }

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: ZlipColors.surface,
        border: Border(top: BorderSide(color: ZlipColors.hairline)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (blockMessage != null)
            Container(
              decoration: const BoxDecoration(
                color: ZlipColors.statusErrorBg,
                border: Border(
                  left: BorderSide(color: ZlipColors.statusError, width: 4),
                ),
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: ZlipSpacing.lg,
                vertical: ZlipSpacing.sm,
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline,
                    size: 18,
                    color: ZlipColors.statusErrorInk,
                  ),
                  const SizedBox(width: ZlipSpacing.sm),
                  Expanded(
                    child: Text(
                      blockMessage,
                      style: ZlipTypography.tabular(
                        ZlipTypography.smallMedium.copyWith(
                          color: ZlipColors.statusErrorInk,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                ZlipSpacing.lg,
                ZlipSpacing.md,
                ZlipSpacing.lg,
                ZlipSpacing.xl,
              ),
              child: FilledButton(
                onPressed: (canCalculate && !isSaving) ? onCalculate : null,
                child: Text(ctaLabel),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashedDivider extends StatelessWidget {
  const _DashedDivider();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 1,
      width: double.infinity,
      child: CustomPaint(painter: _DashedLinePainter()),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  const _DashedLinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = ZlipColors.hairline
      ..strokeWidth = 1;
    const dashWidth = 5.0;
    const dashGap = 4.0;
    var x = 0.0;
    while (x < size.width) {
      final end = (x + dashWidth).clamp(0.0, size.width);
      canvas.drawLine(Offset(x, 0.5), Offset(end, 0.5), paint);
      x += dashWidth + dashGap;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
