import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zlip/core/math/split_engine.dart';
import 'package:zlip/core/theme/zlip_theme.dart';
import 'package:zlip/core/utils/formatters.dart';
import 'package:zlip/data/models/bill.dart';

class ShareCardWidget extends StatelessWidget {
  const ShareCardWidget({
    super.key,
    required this.bill,
    required this.splitResult,
  });

  static const double logicalWidth = 390;

  final Bill bill;
  final SplitResult splitResult;

  @override
  Widget build(BuildContext context) {
    final splits = splitResult.splits;

    return SizedBox(
      width: logicalWidth,
      child: ColoredBox(
        color: ZlipColors.canvas,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: ZlipSpacing.lg,
            vertical: ZlipSpacing.xxl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: ZlipColors.surface,
                  borderRadius: BorderRadius.circular(ZlipRadius.card),
                  border: Border.all(color: ZlipColors.hairline),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(
                      height: 6,
                      width: double.infinity,
                      child: CustomPaint(
                        painter: _DiagonalAccentStripPainter(),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        ZlipSpacing.xl,
                        ZlipSpacing.xl,
                        ZlipSpacing.xl,
                        ZlipSpacing.lg,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            bill.merchantName,
                            style: const TextStyle(
                              fontFamily: ZlipTypography.fontDisplay,
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              height: 26 / 20,
                              letterSpacing: -0.4,
                              color: ZlipColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: ZlipSpacing.xs),
                          Text(
                            formatIsoDateId(bill.orderDate),
                            style: ZlipTypography.tabular(ZlipTypography.small),
                          ),
                        ],
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: ZlipSpacing.xl,
                      ),
                      child: Divider(),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        ZlipSpacing.xl,
                        ZlipSpacing.lg,
                        ZlipSpacing.xl,
                        ZlipSpacing.xl,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var i = 0; i < splits.length; i++) ...[
                            if (i > 0) const SizedBox(height: ZlipSpacing.md),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Expanded(
                                  child: Text(
                                    splits[i].participant.name,
                                    style: ZlipTypography.bodySemiBold,
                                  ),
                                ),
                                const SizedBox(width: ZlipSpacing.md),
                                Text(
                                  formatRupiah(splits[i].finalShare),
                                  style: ZlipTypography.tabular(
                                    ZlipTypography.bodySemiBold,
                                  ),
                                  textAlign: TextAlign.right,
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: ZlipSpacing.lg),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  SvgPicture.asset(
                    'assets/branding/zlip-app-icon.svg',
                    width: 16,
                    height: 16,
                  ),
                  const SizedBox(width: ZlipSpacing.xs),
                  const Text('Zlip', style: ZlipTypography.smallMedium),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DiagonalAccentStripPainter extends CustomPainter {
  const _DiagonalAccentStripPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = ZlipColors.accent,
    );

    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width * 282 / 358, 0)
      ..lineTo(size.width * 274 / 358, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(path, Paint()..color = ZlipColors.primary);
  }

  @override
  bool shouldRepaint(covariant _DiagonalAccentStripPainter oldDelegate) =>
      false;
}
