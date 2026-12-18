import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:mobile/screens/graphs/components/graphs_data.dart';

/// Barra dei mesi: compare quando si scorre la lista, evidenzia con una pill
/// il mese che si sta guardando e, al tocco di un mese, salta al suo primo
/// giorno. Con un solo mese non compare.
class DateScrollTransactionsWidget extends StatefulWidget {
  const DateScrollTransactionsWidget({
    super.key,
    required this.monthOffsets,
    required this.daysKey,
    required this.scrollController,
  });
  final ScrollController scrollController;

  /// Per ogni mese, dal più recente come nella lista, la distanza del suo
  /// primo giorno dall'inizio della lista dei giorni.
  final Map<DateTime, double> monthOffsets;

  /// La lista dei giorni, per sapere dove inizia nella pagina.
  final GlobalKey daysKey;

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

  List<DateTime> get months => widget.monthOffsets.keys.toList();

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
    // Durante un salto la barra resta, anche se il mese toccato è vicino
    // all'inizio della lista.
    final visible = jumping || widget.scrollController.offset > 100;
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

  /// Lo scorrimento a cui il primo giorno di [month] arriva subito sotto la
  /// barra. Si calcola invece di misurare il giorno: la lista costruisce solo
  /// i giorni visibili, quindi quelli lontani non hanno una posizione.
  double? scrollOffsetOf(DateTime month) {
    final days = widget.daysKey.currentContext?.findRenderObject();
    final offset = widget.monthOffsets[month];
    if (days is! RenderSliver || offset == null) return null;
    final viewport = RenderAbstractViewport.of(days) as RenderBox;
    final viewportTop = viewport.localToGlobal(Offset.zero).dy;
    return days.constraints.precedingScrollExtent +
        offset +
        viewportTop -
        barTop -
        barHeight;
  }

  /// L'ultimo mese il cui primo giorno è salito fino alla barra. In fondo
  /// alla lista è l'ultimo mese, che altrimenti, se corto, non lo diventerebbe mai.
  DateTime? visibleMonth() {
    final position = widget.scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 1) {
      return months.lastOrNull;
    }
    DateTime? month = months.firstOrNull;
    for (final m in months) {
      final target = scrollOffsetOf(m);
      if (target == null || target > position.pixels + 1) break;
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

  /// Porta il primo giorno del mese subito sotto la barra dei mesi, anche
  /// se quel giorno non è ancora stato costruito.
  Future<void> scrollTo(DateTime month) async {
    final target = scrollOffsetOf(month);
    if (target == null) return;
    setState(() => selected = month);
    jumping = true;
    final controller = widget.scrollController;
    await controller.animateTo(
      target.clamp(0.0, controller.position.maxScrollExtent),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
    );
    // Se nel frattempo è stato toccato un altro mese, il salto continua.
    // Si sblocca dopo il frame: l'ultimo passo dell'animazione ha già chiesto
    // di aggiornare la pill, e la sposterebbe dal mese toccato.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (selected == month) jumping = false;
    });
  }

  String label(DateTime month) => month.year == DateTime.now().year
      ? monthNames[month.month - 1]
      : "${monthNames[month.month - 1]} ${month.year}";

  @override
  Widget build(BuildContext context) {
    if (!isVisible || months.length < 2) return const SizedBox();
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
              for (final month in months.reversed)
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
