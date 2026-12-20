import 'package:zlip/data/models/bill.dart';
import 'package:zlip/data/models/parsed_receipt.dart';

class OcrLine {
  const OcrLine({
    required this.text,
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  final String text;
  final double left;
  final double top;
  final double right;
  final double bottom;

  double get centerY => (top + bottom) / 2;
  double get height => bottom - top;
}

class OcrPage {
  const OcrPage({
    required this.width,
    required this.height,
    required this.lines,
  });

  final double width;
  final double height;
  final List<OcrLine> lines;

  List<VisualRow> toVisualRows() => groupLinesIntoVisualRows(this);
}

class VisualRow {
  const VisualRow({
    required this.top,
    required this.bottom,
    required this.leftLines,
    required this.rightLines,
  });

  final double top;
  final double bottom;
  final List<OcrLine> leftLines;
  final List<OcrLine> rightLines;

  double get centerY => (top + bottom) / 2;
  String get leftText => leftLines.map((l) => l.text).join(' ').trim();
  String get rightText => rightLines.map((l) => l.text).join(' ').trim();
  String get fullText =>
      [leftText, rightText].where((s) => s.isNotEmpty).join(' ').trim();
}

List<VisualRow> groupLinesIntoVisualRows(OcrPage page) {
  final nonEmpty = page.lines.where((l) => l.text.trim().isNotEmpty).toList();
  if (nonEmpty.isEmpty) return const [];

  var heightSum = 0.0;
  var heightCount = 0;
  for (final line in nonEmpty) {
    if (line.height > 0) {
      heightSum += line.height;
      heightCount++;
    }
  }
  final avgLineHeight = heightCount > 0 ? heightSum / heightCount : 24.0;
  final yTolerance = 0.6 * avgLineHeight;

  nonEmpty.sort((a, b) {
    final yCmp = a.centerY.compareTo(b.centerY);
    return yCmp != 0 ? yCmp : a.left.compareTo(b.left);
  });

  final clusters = <List<OcrLine>>[];
  var clusterCenterSum = 0.0;

  for (final line in nonEmpty) {
    if (clusters.isEmpty) {
      clusters.add([line]);
      clusterCenterSum = line.centerY;
      continue;
    }
    final currentCluster = clusters.last;
    final clusterAvgY = clusterCenterSum / currentCluster.length;
    if ((line.centerY - clusterAvgY).abs() <= yTolerance) {
      currentCluster.add(line);
      clusterCenterSum += line.centerY;
    } else {
      clusters.add([line]);
      clusterCenterSum = line.centerY;
    }
  }

  final rightThreshold = 0.65 * page.width;
  return clusters.map((cluster) {
    cluster.sort((a, b) => a.left.compareTo(b.left));
    final leftLines = <OcrLine>[];
    final rightLines = <OcrLine>[];
    var minTop = cluster.first.top;
    var maxBottom = cluster.first.bottom;

    for (final line in cluster) {
      if (line.top < minTop) minTop = line.top;
      if (line.bottom > maxBottom) maxBottom = line.bottom;
      if (line.left >= rightThreshold) {
        rightLines.add(line);
      } else {
        leftLines.add(line);
      }
    }

    return VisualRow(
      top: minTop,
      bottom: maxBottom,
      leftLines: leftLines,
      rightLines: rightLines,
    );
  }).toList();
}

class ParsedPage {
  const ParsedPage({
    required this.platform,
    this.hasOrderHeader = false,
    this.merchantName,
    this.orderDate,
    this.isGroupOrder = false,
    this.items = const [],
    this.adjustments = const [],
    this.receiptSubtotal,
    this.finalTotal,
  });

  final PlatformSource platform;
  final bool hasOrderHeader;
  final String? merchantName;
  final String? orderDate;
  final bool isGroupOrder;
  final List<ParsedItem> items;
  final List<ParsedAdjustment> adjustments;
  final int? receiptSubtotal;
  final int? finalTotal;
}

abstract class ReceiptParser {
  PlatformSource get platform;
  bool canParse(List<OcrPage> pages);
  ParsedReceipt parse(List<OcrPage> pages, {String? selfAliasName});
}
