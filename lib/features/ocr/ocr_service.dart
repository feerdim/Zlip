import 'dart:io';
import 'dart:ui' as ui;

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:zlip/features/ocr/receipt_parser.dart';

export 'receipt_parser.dart'
    show OcrLine, OcrPage, VisualRow, groupLinesIntoVisualRows;

class OcrService {
  OcrService({TextRecognizer? recognizer})
      : _recognizer =
            recognizer ?? TextRecognizer(script: TextRecognitionScript.latin);

  static const int maxImages = 10;

  final TextRecognizer _recognizer;

  Future<List<OcrPage>> extractPages(List<String> imagePaths) async {
    final pages = <OcrPage>[];
    for (final path in imagePaths.take(maxImages)) {
      final recognized =
          await _recognizer.processImage(InputImage.fromFilePath(path));

      final lines = <OcrLine>[];
      var maxRight = 0.0;
      var maxBottom = 0.0;
      for (final block in recognized.blocks) {
        for (final line in block.lines) {
          final text = line.text.trim();
          if (text.isEmpty) continue;
          final rect = line.boundingBox;
          if (rect.right > maxRight) maxRight = rect.right;
          if (rect.bottom > maxBottom) maxBottom = rect.bottom;
          lines.add(
            OcrLine(
              text: text,
              left: rect.left,
              top: rect.top,
              right: rect.right,
              bottom: rect.bottom,
            ),
          );
        }
      }

      final size = await _readImageSize(path, maxRight, maxBottom);
      pages.add(OcrPage(width: size.width, height: size.height, lines: lines));
    }
    return pages;
  }

  Future<({double width, double height})> _readImageSize(
    String path,
    double fallbackWidth,
    double fallbackHeight,
  ) async {
    ui.Codec? codec;
    ui.Image? image;
    try {
      final bytes = await File(path).readAsBytes();
      codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      image = frame.image;
      return (width: image.width.toDouble(), height: image.height.toDouble());
    } catch (_) {
      return (width: fallbackWidth, height: fallbackHeight);
    } finally {
      image?.dispose();
      codec?.dispose();
    }
  }

  Future<void> dispose() => _recognizer.close();
}
