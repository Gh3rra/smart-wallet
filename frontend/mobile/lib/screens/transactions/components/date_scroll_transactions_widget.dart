import 'package:flutter/material.dart';
import 'package:mobile/screens/graphs/components/graphs_data.dart';

/// Barra dei mesi: compare quando si scorre la lista, evidenzia con una pill
/// il mese che si sta guardando e, al tocco di un mese, salta al suo primo
/// giorno. Con un solo mese non compare.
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

  /// Mese evidenziato dalla pill.
  DateTime? selected;

  /// Durante il salto a un mese toccato la pill resta su quel mese: se il
  /// mese è in fondo alla lista, il suo primo giorno può non arrivare alla barra.
  bool jumping = false;

  /// Chiavi delle pill, per tenere visibile quella evidenziata.
  final pillKeys = <DateTime, GlobalKey>{};

  /// Subito sotto la barra del titolo, che resta fissa in alto.
  double get barTop => MediaQuery.paddingOf(context).top + kToolbarHeight;

  @override
  void initState() {
    super.initState();
    widget.scrollController.addListener(onScroll);
  }

  @override
  void dispose() {
    widget.scrollController.removeListener(onScroll);
    super.dispose();
  }

  void onScroll() {
    final visible = widget.scrollController.offset > 100;
    if (visible != isVisible) setState(() => isVisible = visible);
    // Qui i giorni sono ancora nella posizione del frame precedente: il
    // mese si calcola dopo il layout.
    WidgetsBinding.instance.addPostFrameCallback((_) => updateSelected());
  }

  void updateSelected() {
    if (!mounted || jumping) return;
    final month = visibleMonth();
    if (month == selected) return;
    setState(() => selected = month);
    WidgetsBinding.instance.addPostFrameCallback((_) => showSelectedPill());
  }

  /// L'ultimo mese il cui primo giorno è salito fino alla barra. In fondo
  /// alla lista è l'ultimo mese, che altrimenti, se corto, non lo diventerebbe mai.
  DateTime? visibleMonth() {
    final position = widget.scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 1) {
      return widget.months.lastOrNull;
    }
    DateTime? month = widget.months.firstOrNull;
    for (final m in widget.months) {
      final day = widget.monthKeys[m]?.currentContext?.findRenderObject();
      if (day is! RenderBox ||
          day.localToGlobal(Offset.zero).dy > barTop + barHeight + 1) {
        break;
      }
      month = m;
    }
    return month;
  }

  /// Scorre la barra in orizzontale finché la pill evidenziata è al centro.
  void showSelectedPill() {
    final pill = pillKeys[selected]?.currentContext;
    if (pill == null) return;
    Scrollable.ensureVisible(pill,
        alignment: 0.5,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut);
  }

  /// Porta il primo giorno del mese subito sotto la barra dei mesi.
  /// Misura dove si trova ora sullo schermo e scorre della differenza: i
  /// giorni stanno in una lista interna, quindi la loro posizione nella
  /// lista non è quella nella pagina.
  Future<void> scrollTo(DateTime month) async {
    final day = widget.monthKeys[month]?.currentContext?.findRenderObject();
    if (day is! RenderBox) return;
    setState(() => selected = month);
    jumping = true;
    final controller = widget.scrollController;
    final dayTop = day.localToGlobal(Offset.zero).dy;
    await controller.animateTo(
      (controller.offset + dayTop - barTop - barHeight)
          .clamp(0.0, controller.position.maxScrollExtent),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
    );
    // Se nel frattempo è stato toccato un altro mese, il salto continua.
    if (selected == month) jumping = false;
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
        child: SingleChildScrollView(
          // Il mese più recente a destra, come nella lista che va dal più recente.
          reverse: true,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              for (final month in widget.months.reversed)
                _MonthPill(
                  key: pillKeys.putIfAbsent(month, GlobalKey.new),
                  label: label(month),
                  isSelected: month == selected,
                  onTap: () => scrollTo(month),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MonthPill extends StatelessWidget {
  const _MonthPill({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? colors.surfaceContainer : colors.surface,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
              fontWeight: FontWeight.w500,
              fontSize: 15,
              color: isSelected ? colors.onPrimary : colors.onSurface),
        ),
      ),
    );
  }
}
