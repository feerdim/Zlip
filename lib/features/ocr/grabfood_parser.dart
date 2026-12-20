import 'package:zlip/core/utils/formatters.dart';
import 'package:zlip/data/models/bill.dart';
import 'package:zlip/data/models/parsed_receipt.dart';
import 'package:zlip/features/ocr/receipt_deduplicator.dart';
import 'package:zlip/features/ocr/receipt_parser.dart';

class GrabFoodParser implements ReceiptParser {
  const GrabFoodParser();

  static final _dateRegex = RegExp(r'\b(\d{1,2})\s+([A-Za-z]+)\s+(\d{4})\b');
  static final _priceRegex = RegExp(
    r'^[+\-−–]?\s*(?:Rp\.?\s*)?[+\-−–]?\s*\d+(?:[.,]\d{3})*$',
    caseSensitive: false,
  );
  static final _participantRegex = RegExp(
    r'^(.+?)\s*:\s*\d+\s*(?:hidangan|items?|menu)\b',
    caseSensitive: false,
  );
  static final _roleSuffixRegex = RegExp(
    r'\s*\((?:ketua\s+grup|group\s+leader|host)\)\s*',
    caseSensitive: false,
  );
  static final _trailingTruncatedTokenRegex = RegExp(
    r'\s+([^\s.…])[^\s]*(?:\.{2,}|…)$',
  );
  static final _trailingEllipsisRegex = RegExp(r'\s*(?:\.{2,}|…)$');
  static final _itemRegex = RegExp(r'^(\d+)\s*[xX×]\s+(.+)$');
  static final _fusedItemRegex = RegExp(
    r'^(\d+)\s*[xX×]\s+(.+?)\s+((?:Rp\.?\s*)?\d{1,3}(?:[.,]\d{3})+)$',
    caseSensitive: false,
  );
  static final _orderBadgeRegex = RegExp(r'\bGF-\d+\b', caseSensitive: false);
  static final _markerRegex = RegExp(
    r'(?:gf-\d+|hubungi\s+grab|ringkasan\s+pesanan|pesanan\s+bareng|no\.\s*order|ketua\s+grup|group\s+leader|grabfood|jenis\s+pemisahan\s+tagihan)',
    caseSensitive: false,
  );
  static final _totalLabelRegex = RegExp(
    r'^(?:total\s+harga|total\s+pembayaran|total\s+bayar|total)$',
    caseSensitive: false,
  );
  static final _subtotalLabelRegex = RegExp(r'^subtotal\b', caseSensitive: false);
  static final _infoIconRegex = RegExp(r'\s*(?:\(i\)|ⓘ|ℹ)\s*$');

  static const _monthMap = <String, int>{
    'jan': 1,
    'januari': 1,
    'january': 1,
    'feb': 2,
    'februari': 2,
    'february': 2,
    'mar': 3,
    'maret': 3,
    'march': 3,
    'apr': 4,
    'april': 4,
    'mei': 5,
    'may': 5,
    'jun': 6,
    'juni': 6,
    'june': 6,
    'jul': 7,
    'juli': 7,
    'july': 7,
    'agu': 8,
    'ags': 8,
    'aug': 8,
    'agustus': 8,
    'august': 8,
    'sep': 9,
    'sept': 9,
    'september': 9,
    'okt': 10,
    'oct': 10,
    'oktober': 10,
    'october': 10,
    'nov': 11,
    'november': 11,
    'des': 12,
    'dec': 12,
    'desember': 12,
    'december': 12,
  };

  static const _boundaryKeywords = <String>[
    'kurangi detail',
    'lihat detail',
    'tampilkan detail',
    'less details',
    'more details',
    'subtotal',
    'total harga',
    'total pembayaran',
    'total bayar',
    'ringkasan pesanan',
    'order summary',
    'sudah ambil makananmu',
    'kasih tahu ketua grup',
    'simpan grup',
    'catatan untuk pengemudi',
    'hubungi grab',
    'profil',
    'jenis pemisahan',
    'nggak minta alat makan',
    'terima kasih',
    'no. order',
  ];

  @override
  PlatformSource get platform => PlatformSource.grabfood;

  @override
  bool canParse(List<OcrPage> pages) {
    if (pages.isEmpty) return false;
    var hasItemWithPrice = false;
    var hasReceiptStructure = false;

    for (final page in pages) {
      for (final row in page.toVisualRows()) {
        final full = row.fullText;
        if (full.isEmpty) continue;
        if (_markerRegex.hasMatch(full)) return true;

        final lower = row.leftText.toLowerCase();
        if (_participantRegex.hasMatch(row.leftText) ||
            _subtotalLabelRegex.hasMatch(lower) ||
            _totalLabelRegex.hasMatch(lower)) {
          hasReceiptStructure = true;
        }
        if (_matchItem(row) != null) {
          hasItemWithPrice = true;
        }
      }
    }
    return hasItemWithPrice && hasReceiptStructure;
  }

  @override
  ParsedReceipt parse(List<OcrPage> pages, {String? selfAliasName}) {
    final parsedPages = pages
        .map((page) => parsePage(page, selfAliasName: selfAliasName))
        .toList();
    return ReceiptDeduplicator.merge(parsedPages, platform: platform);
  }

  ParsedPage parsePage(OcrPage page, {String? selfAliasName}) {
    final rows = page.toVisualRows();
    final orderDate = _extractOrderDate(rows);
    final merchantName = _extractMerchantName(rows);
    final hasOrderHeader = merchantName != null ||
        rows.any((r) {
          final lower = r.fullText.toLowerCase();
          return lower.contains('no. order') ||
              _orderBadgeRegex.hasMatch(r.fullText) ||
              lower.contains('ringkasan pesanan');
        });

    final items = <ParsedItem>[];
    final adjustments = <ParsedAdjustment>[];
    int? receiptSubtotal;
    int? finalTotal;

    String? currentOwner;
    var seenAnyParticipantHeader = false;
    var inFinancialSection = false;
    var reachedTotal = false;

    int? pendingQty;
    String? pendingName;
    int? pendingPrice;
    String? pendingOwner;
    var pendingOrphanHead = false;
    final pendingNotes = <String>[];

    void flushPendingItem() {
      if (pendingName == null || pendingQty == null || pendingPrice == null) {
        return;
      }
      items.add(
        ParsedItem(
          name: pendingName!,
          notes: pendingNotes.isEmpty ? null : pendingNotes.join(', '),
          quantity: pendingQty!,
          totalPrice: pendingPrice!,
          participantName: pendingOwner,
          isOrphanHead: pendingOrphanHead,
        ),
      );
      pendingQty = null;
      pendingName = null;
      pendingPrice = null;
      pendingOwner = null;
      pendingOrphanHead = false;
      pendingNotes.clear();
    }

    for (final row in rows) {
      if (reachedTotal) break;

      final left = row.leftText;
      final lowerLeft = left.toLowerCase();
      final price = _extractPrice(row);

      if (_totalLabelRegex.hasMatch(left) && price != null) {
        flushPendingItem();
        finalTotal = price.amount.abs();
        inFinancialSection = false;
        reachedTotal = true;
        continue;
      }

      if (_subtotalLabelRegex.hasMatch(lowerLeft) && price != null) {
        flushPendingItem();
        receiptSubtotal = price.amount.abs();
        inFinancialSection = true;
        continue;
      }

      if (inFinancialSection) {
        if (left.isNotEmpty && price != null && price.amount.abs() > 0) {
          final cleanedLabel = left.replaceAll(_infoIconRegex, '').trim();
          adjustments.add(
            ParsedAdjustment(
              label: cleanedLabel,
              type: price.isNegative
                  ? AdjustmentType.discount
                  : AdjustmentType.fee,
              amount: price.amount.abs(),
            ),
          );
        }
        continue;
      }

      if (price == null) {
        final participantMatch = _participantRegex.firstMatch(left);
        if (participantMatch != null) {
          flushPendingItem();
          currentOwner = _cleanParticipantName(
            participantMatch.group(1)!,
            selfAliasName: selfAliasName,
          );
          seenAnyParticipantHeader = true;
          continue;
        }
      }

      final itemMatch = _matchItem(row);
      if (itemMatch != null) {
        flushPendingItem();
        pendingQty = itemMatch.quantity;
        pendingName = itemMatch.name;
        pendingPrice = itemMatch.price;
        pendingOwner = currentOwner;
        pendingOrphanHead = !seenAnyParticipantHeader;
        continue;
      }

      if (pendingName != null) {
        if (price != null || _isBoundaryRow(row)) {
          flushPendingItem();
        } else if (left.isNotEmpty &&
            !_dateRegex.hasMatch(left) &&
            !_orderBadgeRegex.hasMatch(left)) {
          pendingNotes.add(left);
        }
      }
    }

    flushPendingItem();

    return ParsedPage(
      platform: platform,
      hasOrderHeader: hasOrderHeader,
      merchantName: merchantName,
      orderDate: orderDate,
      isGroupOrder: seenAnyParticipantHeader,
      items: items,
      adjustments: adjustments,
      receiptSubtotal: receiptSubtotal,
      finalTotal: finalTotal,
    );
  }

  ({int amount, bool isNegative})? _extractPrice(VisualRow row) {
    for (final line in row.rightLines.reversed) {
      final candidate = line.text.trim();
      if (!_priceRegex.hasMatch(candidate)) continue;
      final normalized = candidate
          .replaceAll('−', '-')
          .replaceAll('–', '-');
      final value = parseRupiah(normalized);
      if (value == null) continue;
      return (amount: value, isNegative: normalized.contains('-'));
    }
    return null;
  }

  ({int quantity, String name, int price})? _matchItem(VisualRow row) {
    final price = _extractPrice(row);
    if (price != null && price.amount > 0 && !price.isNegative) {
      final match = _itemRegex.firstMatch(row.leftText);
      if (match != null) {
        final qty = int.tryParse(match.group(1)!);
        final name = match.group(2)!.trim();
        if (qty != null && qty > 0 && name.isNotEmpty) {
          return (quantity: qty, name: name, price: price.amount);
        }
      }
    }

    if (row.rightLines.isEmpty) {
      final fused = _fusedItemRegex.firstMatch(row.leftText);
      if (fused != null) {
        final qty = int.tryParse(fused.group(1)!);
        final name = fused.group(2)!.trim();
        final amount = parseRupiah(fused.group(3)!);
        if (qty != null && qty > 0 && name.isNotEmpty && amount != null && amount > 0) {
          return (quantity: qty, name: name, price: amount);
        }
      }
    }

    return null;
  }

  String _cleanParticipantName(String raw, {String? selfAliasName}) {
    var cleaned = raw.replaceAll(_roleSuffixRegex, ' ').trim();
    final truncatedMatch = _trailingTruncatedTokenRegex.firstMatch(cleaned);
    if (truncatedMatch != null) {
      final initial = truncatedMatch.group(1)!.toUpperCase();
      cleaned = '${cleaned.substring(0, truncatedMatch.start)} $initial.';
    } else if (_trailingEllipsisRegex.hasMatch(cleaned)) {
      cleaned = cleaned.replaceFirst(_trailingEllipsisRegex, '').trim();
    }
    final lower = cleaned.toLowerCase();
    final alias = selfAliasName?.trim();
    if ((lower == 'kamu' || lower == 'you') && alias != null && alias.isNotEmpty) {
      return alias;
    }
    return cleaned;
  }

  String? _extractOrderDate(List<VisualRow> rows) {
    for (final row in rows) {
      final match = _dateRegex.firstMatch(row.fullText);
      if (match == null) continue;
      final day = int.tryParse(match.group(1)!);
      final month = _monthMap[match.group(2)!.toLowerCase()];
      final year = int.tryParse(match.group(3)!);
      if (day != null && month != null && year != null && day >= 1 && day <= 31) {
        return toIsoDate(DateTime(year, month, day));
      }
    }
    return null;
  }

  String? _extractMerchantName(List<VisualRow> rows) {
    for (var i = 0; i < rows.length; i++) {
      if (!_orderBadgeRegex.hasMatch(rows[i].fullText)) continue;
      for (var j = i - 1; j >= 0; j--) {
        final candidate = rows[j].leftText.isNotEmpty
            ? rows[j].leftText
            : rows[j].fullText;
        if (candidate.isEmpty) continue;
        final lower = candidate.toLowerCase();
        if (lower.contains('no. order') || _dateRegex.hasMatch(candidate)) {
          continue;
        }
        return candidate;
      }
    }

    for (var i = 0; i < rows.length; i++) {
      final lower = rows[i].fullText.toLowerCase();
      if (!lower.contains('no. order') && !lower.contains('order id')) continue;
      for (var j = i + 1; j < rows.length; j++) {
        final candidate = rows[j].leftText.isNotEmpty
            ? rows[j].leftText
            : rows[j].fullText;
        if (candidate.isEmpty) continue;
        if (_dateRegex.hasMatch(candidate) ||
            candidate.toLowerCase().startsWith('jl.')) {
          continue;
        }
        return candidate;
      }
    }

    return null;
  }

  bool _isBoundaryRow(VisualRow row) {
    final lower = row.fullText.toLowerCase();
    if (_totalLabelRegex.hasMatch(row.leftText.trim())) return true;
    for (final keyword in _boundaryKeywords) {
      if (lower.contains(keyword)) return true;
    }
    return false;
  }
}
