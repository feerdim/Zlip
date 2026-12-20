import 'dart:math';

import 'package:zlip/data/models/bill.dart';
import 'package:zlip/data/models/parsed_receipt.dart';
import 'package:zlip/features/ocr/receipt_parser.dart';

class ReceiptDeduplicator {
  const ReceiptDeduplicator._();

  static const double similarityThreshold = 0.85;

  static String normalizeName(String raw) => raw
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  static double nameSimilarity(String a, String b) {
    final na = normalizeName(a);
    final nb = normalizeName(b);
    if (na == nb) return 1.0;
    if (na.isEmpty || nb.isEmpty) return 0.0;

    final maxLen = max(na.length, nb.length);
    return 1.0 - _levenshtein(na, nb) / maxLen;
  }

  static int _levenshtein(String a, String b) {
    var prev = List<int>.generate(b.length + 1, (i) => i);
    var curr = List<int>.filled(b.length + 1, 0);

    for (var i = 1; i <= a.length; i++) {
      curr[0] = i;
      for (var j = 1; j <= b.length; j++) {
        final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        curr[j] = min(
          min(curr[j - 1] + 1, prev[j] + 1),
          prev[j - 1] + cost,
        );
      }
      final tmp = prev;
      prev = curr;
      curr = tmp;
    }
    return prev[b.length];
  }

  static bool itemsMatch(ParsedItem a, ParsedItem b) {
    if (a.quantity != b.quantity || a.totalPrice != b.totalPrice) return false;
    if (nameSimilarity(a.name, b.name) < similarityThreshold) return false;
    // Prevent merging identical items owned by two different people.
    if (a.participantName != null &&
        b.participantName != null &&
        normalizeName(a.participantName!) != normalizeName(b.participantName!)) {
      return false;
    }
    return true;
  }

  static int suffixPrefixOverlap(List<ParsedItem> prev, List<ParsedItem> next) {
    final maxK = min(prev.length, next.length);
    for (var k = maxK; k >= 1; k--) {
      var allMatch = true;
      for (var j = 0; j < k; j++) {
        if (!itemsMatch(prev[prev.length - k + j], next[j])) {
          allMatch = false;
          break;
        }
      }
      if (allMatch) return k;
    }
    return 0;
  }

  static List<ParsedPage> orderPages(List<ParsedPage> pages) {
    if (pages.length <= 1) return List<ParsedPage>.of(pages);

    int? firstIndex;
    for (var i = 0; i < pages.length; i++) {
      if (pages[i].merchantName != null || pages[i].hasOrderHeader) {
        firstIndex = i;
        break;
      }
    }

    int? lastIndex;
    for (var i = 0; i < pages.length; i++) {
      if (i == firstIndex || pages[i].finalTotal == null) continue;
      if (lastIndex == null ||
          pages[i].adjustments.length > pages[lastIndex].adjustments.length) {
        lastIndex = i;
      }
    }

    final middle = <int>[
      for (var i = 0; i < pages.length; i++)
        if (i != firstIndex && i != lastIndex) i,
    ];

    final ordered = <ParsedPage>[];
    if (firstIndex != null) {
      ordered.add(pages[firstIndex]);
    } else if (middle.isNotEmpty) {
      var startPos = 0;
      var minIncoming = 1 << 30;
      for (var pos = 0; pos < middle.length; pos++) {
        final target = pages[middle[pos]];
        var incoming = 0;
        for (var other = 0; other < middle.length; other++) {
          if (other == pos) continue;
          incoming += suffixPrefixOverlap(pages[middle[other]].items, target.items);
        }
        if (incoming < minIncoming) {
          minIncoming = incoming;
          startPos = pos;
        }
      }
      ordered.add(pages[middle.removeAt(startPos)]);
    }

    while (middle.isNotEmpty) {
      final currentItems = ordered.isNotEmpty ? ordered.last.items : const <ParsedItem>[];
      var bestPos = 0;
      var bestOverlap = -1;
      var bestLastOverlap = middle.length == 1 ? -1 : 1 << 30;

      for (var pos = 0; pos < middle.length; pos++) {
        final candidate = pages[middle[pos]];
        final overlap = currentItems.isEmpty
            ? 0
            : suffixPrefixOverlap(currentItems, candidate.items);
        final lastOverlap = lastIndex != null
            ? suffixPrefixOverlap(candidate.items, pages[lastIndex].items)
            : 0;

        final isBetter = overlap > bestOverlap ||
            (overlap == bestOverlap &&
                lastIndex != null &&
                (middle.length == 1
                    ? lastOverlap > bestLastOverlap
                    : lastOverlap < bestLastOverlap));
        if (isBetter) {
          bestOverlap = overlap;
          bestLastOverlap = lastOverlap;
          bestPos = pos;
        }
      }
      ordered.add(pages[middle.removeAt(bestPos)]);
    }

    if (lastIndex != null) {
      ordered.add(pages[lastIndex]);
    }

    return ordered;
  }

  static ParsedReceipt merge(
    List<ParsedPage> pages, {
    PlatformSource platform = PlatformSource.grabfood,
  }) {
    if (pages.isEmpty) return ParsedReceipt(platform: platform);

    final ordered = orderPages(pages);
    final merged = List<ParsedItem>.of(ordered.first.items);

    for (var i = 1; i < ordered.length; i++) {
      final nextItems = ordered[i].items;
      final k = suffixPrefixOverlap(merged, nextItems);

      for (var j = 0; j < k; j++) {
        final prevIndex = merged.length - k + j;
        merged[prevIndex] = _mergeItem(merged[prevIndex], nextItems[j]);
      }
      merged.addAll(nextItems.sublist(k));
    }

    final isGroupOrder = ordered.any((p) => p.isGroupOrder);
    final normalizedItems = isGroupOrder
        ? merged
        : merged
            .map(
              (item) => ParsedItem(
                name: item.name,
                notes: item.notes,
                quantity: item.quantity,
                totalPrice: item.totalPrice,
                participantName: null,
                isOrphanHead: false,
              ),
            )
            .toList();

    String? merchantName;
    String? orderDate;
    for (final page in ordered) {
      merchantName ??= page.merchantName;
      orderDate ??= page.orderDate;
    }

    ParsedPage? financialPage;
    for (final page in ordered.reversed) {
      if (page.finalTotal != null) {
        financialPage = page;
        break;
      }
    }
    if (financialPage == null) {
      for (final page in ordered.reversed) {
        if (page.receiptSubtotal != null || page.adjustments.isNotEmpty) {
          financialPage = page;
          break;
        }
      }
    }

    int? receiptSubtotal = financialPage?.receiptSubtotal;
    if (receiptSubtotal == null) {
      for (final page in ordered.reversed) {
        if (page.receiptSubtotal != null) {
          receiptSubtotal = page.receiptSubtotal;
          break;
        }
      }
    }

    final participantNames = <String>[];
    final seenParticipants = <String>{};
    for (final item in normalizedItems) {
      final owner = item.participantName;
      if (owner != null && seenParticipants.add(owner)) {
        participantNames.add(owner);
      }
    }

    return ParsedReceipt(
      platform: platform,
      merchantName: merchantName,
      orderDate: orderDate,
      isGroupOrder: isGroupOrder,
      participantNames: participantNames,
      items: normalizedItems,
      adjustments: financialPage?.adjustments ?? const [],
      receiptSubtotal: receiptSubtotal,
      finalTotal: financialPage?.finalTotal,
    );
  }

  static ParsedItem _mergeItem(ParsedItem prev, ParsedItem next) {
    final owner = prev.participantName ?? next.participantName;
    final prevNotes = prev.notes?.trim() ?? '';
    final nextNotes = next.notes?.trim() ?? '';
    final chosenNotes = prevNotes.length >= nextNotes.length ? prevNotes : nextNotes;
    final prevName = prev.name.trim();
    final nextName = next.name.trim();
    final chosenName = prevName.length >= nextName.length ? prevName : nextName;

    return ParsedItem(
      name: chosenName,
      notes: chosenNotes.isEmpty ? null : chosenNotes,
      quantity: prev.quantity,
      totalPrice: prev.totalPrice,
      participantName: owner,
      isOrphanHead: owner != null ? false : (prev.isOrphanHead && next.isOrphanHead),
    );
  }
}
