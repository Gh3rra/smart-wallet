import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:mobile/common/services/db.dart';
import 'package:mobile/model/transaction_model.dart';
import 'package:mobile/screens/graphs/components/graphs_data.dart';
import 'package:mobile/screens/transactions/components/date_scroll_transactions_widget.dart';
import 'package:mobile/screens/transactions/components/day_section.dart';
import 'package:mobile/screens/transactions/components/scrollable_title.dart';
import 'package:mobile/screens/transactions/components/search_bar_widget.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Le transazioni che hanno [query] nel titolo o nel nome della categoria,
/// senza distinguere maiuscole e minuscole. Con [query] vuota, tutte.
List<TransactionModel> filterTransactions(
    List<TransactionModel> transactions, String query) {
  final text = query.trim().toLowerCase();
  if (text.isEmpty) return transactions;
  return transactions
      .where((t) =>
          t.title.toLowerCase().contains(text) ||
          t.category.name.toLowerCase().contains(text))
      .toList();
}

/// Per ogni mese, nell'ordine della lista, la distanza del suo primo giorno
/// dall'inizio della lista dei giorni. Serve alla barra dei mesi, perché i
/// giorni lontani non sono costruiti e non si possono misurare.
Map<DateTime, double> monthOffsets(
    List<DayTransactions> days, double headerHeight) {
  final offsets = <DateTime, double>{};
  var offset = 0.0;
  for (final day in days) {
    offsets.putIfAbsent(DateTime(day.day.year, day.day.month), () => offset);
    offset += dayExtent(day, headerHeight);
  }
  return offsets;
}

/// Lista delle transazioni per giorno, con la barra dei mesi.
/// La usano "Transazioni" e "Crediti e Debiti".
class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({
    super.key,
    required this.title,
    required this.transactionsStream,
  });
  final String title;

  /// Ordinato per data, dalla più recente.
  final SupabaseStreamBuilder transactionsStream;

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final scrollController = ScrollController();
  final categoriesStream = Db().getCategoriesStream();
  final searchController = TextEditingController();

  /// La lista dei giorni: la barra dei mesi la usa per sapere dove inizia.
  final daysKey = GlobalKey();

  @override
  void dispose() {
    scrollController.dispose();
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final headerHeight = dayHeaderHeight(context);
    return Scaffold(
      body: StreamBuilder(
        stream: widget.transactionsStream,
        builder: (context, transactionsSnapshot) => StreamBuilder(
          stream: categoriesStream,
          builder: (context, categoriesSnapshot) {
            final loading =
                !transactionsSnapshot.hasData || !categoriesSnapshot.hasData;
            final safeArea = MediaQuery.paddingOf(context);
            final days = loading
                ? <DayTransactions>[]
                : groupSortedByDay(filterTransactions(
                    joinTransactionsWithCategories(
                        transactionsSnapshot.data!, categoriesSnapshot.data!),
                    searchController.text));

            return Stack(fit: StackFit.passthrough, children: [
              CustomScrollView(
                scrollBehavior: const CupertinoScrollBehavior(),
                controller: scrollController,
                slivers: [
                  ScrollableTitle(
                      text: widget.title, scrollController: scrollController),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 30),
                      child: SearchBarWidget(
                        controller: searchController,
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ),
                  if (!loading && days.isEmpty)
                    SliverToBoxAdapter(
                      child: Center(
                          child: Text(searchController.text.trim().isEmpty
                              ? "Nessuna transazione presente."
                              : "Nessuna transazione trovata.")),
                    ),
                  // Sopra e sotto lo spazio della safe area, che la vecchia
                  // lista aggiungeva da sola: l'aspetto resta quello di prima.
                  SliverPadding(
                    padding: EdgeInsets.only(
                        top: safeArea.top, bottom: safeArea.bottom),
                    // Costruisce solo i giorni visibili: le altezze sono note
                    // prima, quindi la lunghezza della lista è sempre esatta.
                    sliver: SliverVariedExtentList.builder(
                      key: daysKey,
                      itemCount: days.length,
                      itemExtentBuilder: (index, _) => index < days.length
                          ? dayExtent(days[index], headerHeight)
                          : null,
                      itemBuilder: (context, index) => DaySection(
                        day: days[index],
                        transactionsStream: widget.transactionsStream,
                      ),
                    ),
                  ),
                ],
              ),
              DateScrollTransactionsWidget(
                monthOffsets: monthOffsets(days, headerHeight),
                daysKey: daysKey,
                scrollController: scrollController,
              ),
            ]);
          },
        ),
      ),
    );
  }
}
