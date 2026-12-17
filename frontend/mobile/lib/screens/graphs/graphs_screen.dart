import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mobile/common/services/db.dart';
import 'package:mobile/common/utils/utils.dart';
import 'package:mobile/model/category_model.dart';
import 'package:mobile/model/transaction_model.dart';
import 'package:mobile/screens/graphs/category_transactions_screen.dart';
import 'package:mobile/screens/graphs/components/categories_amount_list.dart';
import 'package:mobile/screens/graphs/components/graphs.dart';
import 'package:mobile/screens/graphs/components/graphs_carousel.dart';
import 'package:mobile/screens/graphs/components/graphs_data.dart';

/// Pagina "Grafici" (tab centrale). Specifica: docs/SPEC_GRAFICI.md
///
/// Apre gli stream di Supabase una sola volta e passa le transazioni a
/// [GraphsView], che gestisce tutto lo stato della pagina.
class GraphsScreen extends StatefulWidget {
  const GraphsScreen({super.key});

  @override
  State<GraphsScreen> createState() => _GraphsScreenState();
}

class _GraphsScreenState extends State<GraphsScreen> {
  // Creati una volta sola: ricrearli nel build riaprirebbe le sottoscrizioni
  // realtime a ogni setState.
  final Stream<List<Map<String, dynamic>>> _transactionsStream =
      Db().getTransactions();
  final Stream<List<Map<String, dynamic>>> _categoriesStream =
      Db().getCategoriesStream();

  void _openCategory(CategoryModel category, Type type, DateTime from,
      DateTime to, String periodLabel) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CategoryTransactionsScreen(
          category: category,
          type: type,
          from: from,
          to: to,
          periodLabel: periodLabel,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        toolbarHeight: 100,
        backgroundColor: colors.surface,
        scrolledUnderElevation: 0,
        title: Padding(
          padding: const EdgeInsets.only(left: 20),
          child: Text(
            "Grafici",
            style: TextStyle(
                color: colors.onSurface,
                fontSize: 28,
                fontWeight: FontWeight.w500),
          ),
        ),
      ),
      body: StreamBuilder(
        stream: _transactionsStream,
        builder: (context, transactionsSnapshot) {
          return StreamBuilder(
            stream: _categoriesStream,
            builder: (context, categoriesSnapshot) {
              if (transactionsSnapshot.hasError ||
                  categoriesSnapshot.hasError) {
                return Center(
                  child: Text("Errore nel caricamento",
                      style: TextStyle(color: colors.onSurface)),
                );
              }
              if (!transactionsSnapshot.hasData ||
                  !categoriesSnapshot.hasData) {
                return Center(
                  child: CircularProgressIndicator(color: colors.onSurface),
                );
              }
              return GraphsView(
                transactions: joinTransactionsWithCategories(
                    transactionsSnapshot.data!, categoriesSnapshot.data!),
                onCategoryTap: _openCategory,
              );
            },
          );
        },
      ),
    );
  }
}

typedef CategoryTapCallback = void Function(CategoryModel category, Type type,
    DateTime from, DateTime to, String periodLabel);

/// Contenuto della pagina Grafici, senza dipendenze da Supabase.
class GraphsView extends StatefulWidget {
  const GraphsView({
    super.key,
    required this.transactions,
    this.now,
    this.onCategoryTap,
  });

  final List<TransactionModel> transactions;

  /// Data di riferimento per il periodo corrente (iniettabile nei test).
  final DateTime? now;
  final CategoryTapCallback? onCategoryTap;

  @override
  State<GraphsView> createState() => _GraphsViewState();
}

class _GraphsViewState extends State<GraphsView> {
  Type _type = Type.uscita;
  GraphPeriod _period = GraphPeriod.month;
  int _periodsAgo = 0;
  int? _selected;
  PageController _pageController = PageController(keepPage: false);

  DateTime get _now => widget.now ?? DateTime.now();

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _selectType(Type type) {
    if (type == _type) return;
    setState(() {
      _type = type;
      _selected = null;
    });
  }

  void _selectPeriod(GraphPeriod period) {
    if (period == _period) return;
    final oldController = _pageController;
    setState(() {
      _period = period;
      _periodsAgo = 0;
      _selected = null;
      _pageController = PageController(keepPage: false);
    });
    // il vecchio carosello si stacca dal controller in questo frame
    WidgetsBinding.instance
        .addPostFrameCallback((_) => oldController.dispose());
  }

  void _onPageChanged(int periodsAgo) {
    setState(() {
      _periodsAgo = periodsAgo;
      _selected = null;
    });
  }

  void _onBucketTap(int index) {
    // un secondo tap sulla barra selezionata la deseleziona
    setState(() => _selected = _selected == index ? null : index);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final now = _now;
    final accent = _type == Type.uscita ? colors.onSecondary : colors.onPrimary;

    final pageCount = periodsCount(
        transactions: widget.transactions, period: _period, now: now);
    final periodsAgo = math.min(_periodsAgo, pageCount - 1);
    GraphPage pageAt(int i) => buildPage(
          transactions: widget.transactions,
          type: _type,
          period: _period,
          now: now,
          periodsAgo: i,
        );
    final page = pageAt(periodsAgo);

    // la selezione decade se il gruppo non esiste più o è rimasto vuoto
    final selected = _selected != null &&
            _selected! < page.buckets.length &&
            page.buckets[_selected!].amount > 0
        ? _selected
        : null;
    final from = selected == null ? page.start : page.buckets[selected].start;
    final to = selected == null ? page.end : page.buckets[selected].end;
    final total = selected == null ? page.total : page.buckets[selected].amount;
    final categories = categoryAmounts(
        transactions: widget.transactions, type: _type, from: from, to: to);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // SPESE / ENTRATE
          Row(
            children: [
              _PillTab(
                key: const ValueKey("type-uscita"),
                label: "Spese",
                selected: _type == Type.uscita,
                onTap: () => _selectType(Type.uscita),
              ),
              const SizedBox(width: 8),
              _PillTab(
                key: const ValueKey("type-entrata"),
                label: "Entrate",
                selected: _type == Type.entrata,
                onTap: () => _selectType(Type.entrata),
              ),
            ],
          ),
          const SizedBox(height: 32),

          // INTESTAZIONE
          Text.rich(
            key: const ValueKey("graphs-header"),
            TextSpan(children: [
              TextSpan(text: headerPrefix(_type)),
              TextSpan(
                text: " · ${page.headerLabel(selected)}",
                style: TextStyle(color: colors.onTertiary),
              ),
            ]),
            style: TextStyle(color: colors.onSurface, fontSize: 17),
          ),
          const SizedBox(height: 2),
          Text(
            "${formatIntegerAmount(total)} €",
            key: const ValueKey("graphs-total"),
            style: TextStyle(
                color: colors.onSurface,
                fontSize: 32,
                fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 16),

          // GRAFICO (swipe tra i periodi)
          GraphsCarousel(
            key: ValueKey(_period),
            controller: _pageController,
            pageCount: pageCount,
            onPageChanged: _onPageChanged,
            pageBuilder: (context, i) => GraphsBarChart(
              page: i == periodsAgo ? page : pageAt(i),
              color: accent,
              selectedIndex: i == periodsAgo ? selected : null,
              onBucketTap: _onBucketTap,
            ),
          ),
          const SizedBox(height: 28),

          // 1 m / 1 a
          _PeriodToggle(period: _period, onChanged: _selectPeriod),
          const SizedBox(height: 28),

          // CATEGORIE
          CategoriesAmountList(
            items: categories,
            type: _type,
            onCategoryTap: widget.onCategoryTap == null
                ? null
                : (category) => widget.onCategoryTap!(
                    category, _type, from, to, page.detailLabel(selected)),
          ),
        ],
      ),
    );
  }
}

/// Pillola "Spese" / "Entrate".
class _PillTab extends StatelessWidget {
  const _PillTab({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(30),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? colors.surfaceContainer : Colors.transparent,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Text(
          label,
          style: TextStyle(
              color: colors.onSurface,
              fontSize: 16,
              fontWeight: FontWeight.w500),
        ),
      ),
    );
  }
}

/// Controllo segmentato "1 m" / "1 a".
class _PeriodToggle extends StatelessWidget {
  const _PeriodToggle({required this.period, required this.onChanged});

  final GraphPeriod period;
  final ValueChanged<GraphPeriod> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    Widget segment(String label, GraphPeriod value) {
      final selected = value == period;
      return Expanded(
        child: GestureDetector(
          key: ValueKey("period-${value.name}"),
          behavior: HitTestBehavior.opaque,
          onTap: () => onChanged(value),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? colors.onTertiaryFixed : Colors.transparent,
              borderRadius: BorderRadius.circular(30),
            ),
            child: Text(
              label,
              style: TextStyle(
                  // Lo sfondo del segmento scelto è lo stesso grigio in tutti e
                  // due i temi, quindi il testo è bianco in tutti e due.
                  color: selected ? Colors.white : colors.onSurface,
                  fontSize: 16,
                  fontWeight: FontWeight.w500),
            ),
          ),
        ),
      );
    }

    return Container(
      height: 50,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: colors.secondary,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: colors.tertiary),
      ),
      child: Row(
        children: [
          segment("1 m", GraphPeriod.month),
          segment("1 a", GraphPeriod.year),
        ],
      ),
    );
  }
}
