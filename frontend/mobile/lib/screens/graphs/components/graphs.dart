import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mobile/screens/graphs/components/graphs_data.dart';

/// Grafico a barre di una pagina (un mese o un anno).
///
/// - asse Y solo a destra con 0, metà e massimo;
/// - linee tratteggiate al massimo e a metà;
/// - tap su tutta la colonna di una barra → [onBucketTap] (solo se l'importo è > 0);
/// - con [selectedIndex] la barra scelta resta colorata e le altre diventano grigie.
class GraphsBarChart extends StatelessWidget {
  const GraphsBarChart({
    super.key,
    required this.page,
    required this.color,
    this.selectedIndex,
    this.onBucketTap,
  });

  final GraphPage page;
  final Color color;
  final int? selectedIndex;
  final ValueChanged<int>? onBucketTap;

  static const double chartHeight = 210;
  static const double axisWidth = 64;
  static const double _inset = 10; // spazio sopra e sotto per le etichette dell'asse

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final maxAmount = page.maxAmount;
    final labelStyle = TextStyle(
      color: colors.onSurface,
      fontSize: 14,
      height: 1.3,
    );

    return Column(
      children: [
        SizedBox(
          height: chartHeight,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // BARRE E LINEE
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: _inset),
                  child: LayoutBuilder(builder: (context, constraints) {
                    final barsHeight = constraints.maxHeight;
                    final columnWidth =
                        constraints.maxWidth / page.buckets.length;
                    final barWidth = math.min(
                        columnWidth *
                            (page.period == GraphPeriod.month ? 0.72 : 0.8),
                        44.0);
                    final radius = Radius.circular(
                        (barWidth * 0.18).clamp(4.0, 10.0).toDouble());

                    return Stack(
                      children: [
                        if (maxAmount > 0)
                          Positioned.fill(
                            child: CustomPaint(
                              painter: _DashedLinesPainter(
                                color: colors.onSurface.withValues(alpha: 0.7),
                                ys: [0, barsHeight / 2],
                              ),
                            ),
                          ),
                        Row(
                          children: [
                            for (var i = 0; i < page.buckets.length; i++)
                              Expanded(
                                child: GestureDetector(
                                  key: ValueKey("bar-$i"),
                                  behavior: HitTestBehavior.opaque,
                                  onTap: page.buckets[i].amount > 0 &&
                                          onBucketTap != null
                                      ? () => onBucketTap!(i)
                                      : null,
                                  child: Align(
                                    alignment: Alignment.bottomCenter,
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 250),
                                      curve: Curves.easeOut,
                                      width: barWidth,
                                      height: _barHeight(
                                          page.buckets[i].amount,
                                          maxAmount,
                                          barsHeight),
                                      decoration: BoxDecoration(
                                        // Grigio leggibile in tutti e due i temi:
                                        // tertiary nel tema chiaro quasi sparisce.
                                        color: selectedIndex == null ||
                                                selectedIndex == i
                                            ? color
                                            : colors.onSurface
                                                .withValues(alpha: 0.2),
                                        borderRadius:
                                            BorderRadius.vertical(top: radius),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    );
                  }),
                ),
              ),
              // ASSE Y A DESTRA
              SizedBox(
                width: axisWidth,
                child: LayoutBuilder(builder: (context, constraints) {
                  final barsHeight = constraints.maxHeight - 2 * _inset;
                  const labelHalf = 9.0;
                  Widget label(String text, double y) => Positioned(
                        left: 12,
                        right: 0,
                        top: y - labelHalf,
                        child: Text(text, style: labelStyle, maxLines: 1),
                      );
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      if (maxAmount > 0) ...[
                        label(formatIntegerAmount(maxAmount), _inset),
                        label(formatIntegerAmount(maxAmount / 2),
                            _inset + barsHeight / 2),
                      ],
                      label("0", _inset + barsHeight),
                    ],
                  );
                }),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        // ETICHETTE DEI GRUPPI
        Row(
          children: [
            for (final bucket in page.buckets)
              Expanded(
                child: Text(
                  bucket.label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.visible,
                  style: labelStyle.copyWith(
                      fontSize: page.period == GraphPeriod.month ? 15 : 14),
                ),
              ),
            const SizedBox(width: axisWidth),
          ],
        ),
      ],
    );
  }

  static double _barHeight(double amount, double maxAmount, double maxHeight) {
    if (amount <= 0 || maxAmount <= 0) return 0;
    // un valore piccolo resta comunque visibile come un segmento
    return math.max(4, amount / maxAmount * maxHeight);
  }
}

/// Linee orizzontali tratteggiate alle altezze [ys].
class _DashedLinesPainter extends CustomPainter {
  _DashedLinesPainter({required this.color, required this.ys});

  final Color color;
  final List<double> ys;

  static const double _dash = 7;
  static const double _gap = 6;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.2;
    for (final y in ys) {
      for (double x = 0; x < size.width; x += _dash + _gap) {
        canvas.drawLine(
            Offset(x, y), Offset(math.min(x + _dash, size.width), y), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedLinesPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.ys.join() != ys.join();
}
