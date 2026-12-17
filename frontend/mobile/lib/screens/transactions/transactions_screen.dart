import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mobile/common/services/db.dart';
import 'package:mobile/model/transaction_model.dart';
import 'package:mobile/screens/graphs/components/graphs_data.dart';
import 'package:mobile/screens/transactions/components/date_scroll_transactions_widget.dart';
import 'package:mobile/screens/transactions/components/scrollable_title.dart';
import 'package:mobile/screens/transactions/components/search_bar_widget.dart';
import 'package:mobile/screens/transactions/components/transactions_generator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Transazioni raggruppate per giorno ("dd/MM/yyyy"), con il totale del
/// giorno. I giorni restano nell'ordine delle transazioni.
Map<String, Map<String, dynamic>> groupTransactions(
    List<TransactionModel> transactions) {
  final grouped = <String, Map<String, dynamic>>{};
  for (final transaction in transactions) {
    final day = DateFormat("dd/MM/yyyy").format(transaction.date);
    final group = grouped.putIfAbsent(
        day, () => {"transactions": <TransactionModel>[], "totalAmount": 0.0});
    group["transactions"].add(transaction);
    group["totalAmount"] += transaction.signedAmount;
  }
  return grouped;
}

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

/// I mesi delle transazioni, senza ripetizioni e nello stesso ordine.
List<DateTime> monthsOf(List<TransactionModel> transactions) => {
      for (final t in transactions) DateTime(t.date.year, t.date.month)
    }.toList();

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

  // Il testo della ricerca sta qui e non nella barra: scorrendo molto in
  // basso la lista può smontare la barra, e il filtro deve restare.
  final searchController = TextEditingController();

  // Chiave del primo giorno di ogni mese nella lista: la barra dei mesi la
  // usa per saltarci. Restano le stesse a ogni aggiornamento dei dati.
  final monthKeys = <DateTime, GlobalKey>{};

  @override
  void dispose() {
    scrollController.dispose();
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder(
        stream: widget.transactionsStream,
        builder: (context, transactionsSnapshot) => StreamBuilder(
          stream: categoriesStream,
          builder: (context, categoriesSnapshot) {
            final loading =
                !transactionsSnapshot.hasData || !categoriesSnapshot.hasData;
            final transactions = loading
                ? <TransactionModel>[]
                : filterTransactions(
                    joinTransactionsWithCategories(
                        transactionsSnapshot.data!, categoriesSnapshot.data!),
                    searchController.text);
            final months = monthsOf(transactions);
            for (final month in months) {
              monthKeys.putIfAbsent(month, GlobalKey.new);
            }

            return Stack(fit: StackFit.passthrough, children: [
              CustomScrollView(
                scrollBehavior: const CupertinoScrollBehavior(),
                controller: scrollController,
                slivers: [
                  ScrollableTitle(
                      text: widget.title, scrollController: scrollController),
                  SliverList(
                    delegate: SliverChildListDelegate([
                      SearchBarWidget(
                        controller: searchController,
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 30),
                      if (loading)
                        const SizedBox()
                      else if (transactions.isEmpty)
                        Center(
                            child: Text(searchController.text.trim().isEmpty
                                ? "Nessuna transazione presente."
                                : "Nessuna transazione trovata."))
                      else
                        TransactionsGenerator(
                          transactionsStream: widget.transactionsStream,
                          transactions: groupTransactions(transactions),
                          monthKeys: monthKeys,
                        ),
                    ]),
                  ),
                ],
              ),
              DateScrollTransactionsWidget(
                months: months,
                monthKeys: monthKeys,
                scrollController: scrollController,
              ),
            ]);
          },
        ),
      ),
    );
  }
}
