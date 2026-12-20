import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:zlip/core/math/split_engine.dart';
import 'package:zlip/core/utils/formatters.dart';
import 'package:zlip/data/models/bill.dart';

typedef CopyTextFn = Future<void> Function(String text);
typedef GetTempDirFn = Future<Directory> Function();
typedef ShareFileFn = Future<void> Function(String filePath);
typedef NowFn = DateTime Function();

class ShareService {
  const ShareService({
    this.copyText,
    this.getTempDirectory,
    this.shareFile,
    this.now,
  });

  final CopyTextFn? copyText;
  final GetTempDirFn? getTempDirectory;
  final ShareFileFn? shareFile;
  final NowFn? now;

  static String formatSummaryText({
    required Bill bill,
    required SplitResult splitResult,
  }) {
    final buffer = StringBuffer()
      ..writeln('${bill.merchantName} (${formatIsoDateId(bill.orderDate)})')
      ..writeln();

    for (final entry in splitResult.splits) {
      buffer.writeln(
        '${entry.participant.name}: ${formatRupiah(entry.finalShare)}',
      );
    }

    buffer
      ..writeln()
      ..write('Dihitung pakai Zlip');

    return buffer.toString();
  }

  Future<String> copySummaryText({
    required Bill bill,
    required SplitResult splitResult,
  }) async {
    final text = formatSummaryText(bill: bill, splitResult: splitResult);
    final writer =
        copyText ?? (String value) => Clipboard.setData(ClipboardData(text: value));
    await writer(text);
    return text;
  }

  static Future<Uint8List> captureBoundaryToPng(
    GlobalKey boundaryKey, {
    double pixelRatio = 3.0,
  }) async {
    final renderObject = boundaryKey.currentContext?.findRenderObject();
    if (renderObject is! RenderRepaintBoundary) {
      throw StateError('Kartu share belum siap dirender.');
    }

    final image = await renderObject.toImage(pixelRatio: pixelRatio);
    try {
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        throw StateError('Gagal mengonversi kartu share ke PNG.');
      }
      return byteData.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  Future<String> writeTempPng(Uint8List pngBytes) async {
    final dir = await (getTempDirectory ?? getTemporaryDirectory)();
    final timestamp = (now ?? DateTime.now)().millisecondsSinceEpoch;
    final filePath = p.join(dir.path, 'zlip-split-$timestamp.png');
    await File(filePath).writeAsBytes(pngBytes, flush: true);
    return filePath;
  }

  Future<String> sharePngBytes(Uint8List pngBytes) async {
    final filePath = await writeTempPng(pngBytes);
    final sharer = shareFile ?? _defaultShareFile;
    await sharer(filePath);
    return filePath;
  }

  Future<String> shareBoundaryImage(
    GlobalKey boundaryKey, {
    double pixelRatio = 3.0,
  }) async {
    final bytes = await captureBoundaryToPng(
      boundaryKey,
      pixelRatio: pixelRatio,
    );
    return sharePngBytes(bytes);
  }

  static Future<void> _defaultShareFile(String filePath) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(filePath, mimeType: 'image/png')],
      ),
    );
  }
}
