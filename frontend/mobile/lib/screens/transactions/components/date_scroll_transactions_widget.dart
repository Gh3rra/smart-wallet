import 'package:flutter/material.dart';
import 'package:mobile/screens/graphs/components/graphs_data.dart';

/// Barra dei mesi: compare quando si scorre la lista e, al tocco di un mese,
/// salta al suo primo giorno. Con un solo mese non compare.
class DateScrollTransactionsWidget extends StatefulWidget {
  const DateScrollTransactionsWidget({
    super.key,
    required this.months,
    required this.monthKeys,
    required this.scrollController,
  });
  final ScrollController scrollController;

  /// Dal più recente, come nella lista.
  final List<DateTime> months;

  /// Chiave del primo giorno di ogni mese nella lista.
  final Map<DateTime, GlobalKey> monthKeys;

  @override
  State<DateScrollTransactionsWidget> createState() =>
      _DateScrollTransactionsWidgetState();
}

class _DateScrollTransactionsWidgetState
    extends State<DateScrollTransactionsWidget> {
  static const barHeight = 40.0;
  bool isVisible = false;

  /// Subito sotto la barra del titolo, che resta fissa in alto.
  double get barTop => MediaQuery.paddingOf(context).top + kToolbarHeight;

  @override
  void initState() {
    super.initState();
    widget.scrollController.addListener(updateVisibility);
  }

  @override
  void dispose() {
    widget.scrollController.removeListener(updateVisibility);
    super.dispose();
  }

  void updateVisibility() {
    final visible = widget.scrollController.offset > 100;
    if (visible != isVisible) setState(() => isVisible = visible);
  }

  /// Porta il primo giorno del mese subito sotto la barra dei mesi.
  /// Misura dove si trova ora sullo schermo e scorre della differenza: i
  /// giorni stanno in una lista interna, quindi la loro posizione nella
  /// lista non è quella nella pagina.
  void scrollTo(DateTime month) {
    final day = widget.monthKeys[month]?.currentContext?.findRenderObject();
    if (day is! RenderBox) return;
    final controller = widget.scrollController;
    final dayTop = day.localToGlobal(Offset.zero).dy;
    controller.animateTo(
      (controller.offset + dayTop - barTop - barHeight)
          .clamp(0.0, controller.position.maxScrollExtent),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
    );
  }

  String label(DateTime month) => month.year == DateTime.now().year
      ? monthNames[month.month - 1]
      : "${monthNames[month.month - 1]} ${month.year}";

  @override
  Widget build(BuildContext context) {
    if (!isVisible || widget.months.length < 2) return const SizedBox();
    return Positioned(
      top: barTop,
      left: 0,
      right: 0,
      height: barHeight,
      child: Container(
        color: Theme.of(context).colorScheme.surface,
        child: ListView(
          reverse: true,
          scrollDirection: Axis.horizontal,
          children: [
            for (final month in widget.months)
              GestureDetector(
                onTap: () => scrollTo(month),
                child: Container(
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(label(month),
                      style: const TextStyle(
                          fontWeight: FontWeight.w500, fontSize: 15)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
