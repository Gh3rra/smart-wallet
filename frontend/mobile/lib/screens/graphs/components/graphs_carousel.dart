import 'package:flutter/material.dart';
import 'package:mobile/screens/graphs/components/graphs.dart';

/// Carosello dei grafici: una pagina per mese o per anno.
///
/// L'indice di pagina è il numero di periodi fa (0 = periodo corrente).
/// Con `reverse: true` i periodi passati stanno a sinistra: uno swipe verso
/// destra mostra il mese/anno precedente, come sfogliare all'indietro.
class GraphsCarousel extends StatelessWidget {
  const GraphsCarousel({
    super.key,
    required this.controller,
    required this.pageCount,
    required this.pageBuilder,
    required this.onPageChanged,
  });

  final PageController controller;
  final int pageCount;
  final Widget Function(BuildContext context, int periodsAgo) pageBuilder;
  final ValueChanged<int> onPageChanged;

  /// Altezza del grafico più le etichette dei gruppi.
  static const double height = GraphsBarChart.chartHeight + 36;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: PageView.builder(
        key: const ValueKey("graphs-carousel"),
        controller: controller,
        reverse: true,
        itemCount: pageCount,
        onPageChanged: onPageChanged,
        itemBuilder: pageBuilder,
      ),
    );
  }
}
