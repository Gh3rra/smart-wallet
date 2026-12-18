import 'package:flutter/material.dart';
import 'package:mobile/common/services/db.dart';
import 'package:mobile/common/utils/utils.dart';
import 'package:mobile/common/widgets/transaction_card.dart';
import 'package:mobile/model/category_model.dart';
import 'package:mobile/model/transaction_model.dart';
import 'package:mobile/screens/graphs/components/graphs_data.dart';

enum SortMode { date, amount }

/// Dettaglio di una categoria nel periodo scelto nella pagina Grafici
/// (mese, anno o solo la barra selezionata). Specifica: docs/SPEC_GRAFICI.md §2
class CategoryTransactionsScreen extends StatefulWidget {
  const CategoryTransactionsScreen({
    super.key,
    required this.category,
    required this.type,
    required this.from,
    required this.to,
    required this.periodLabel,
  });

  final CategoryModel category;
  final Type type;

  /// Intervallo [from, to) del periodo.
  final DateTime from;
  final DateTime to;

  /// "2026", "Dicembre 2026", "8-14 Dicembre 2026", …
  final String periodLabel;

  @override
  State<CategoryTransactionsScreen> createState() =>
      _CategoryTransactionsScreenState();
}

class _CategoryTransactionsScreenState
    extends State<CategoryTransactionsScreen> {
  final Stream<List<Map<String, dynamic>>> _transactionsStream =
      Db().getTransactions();
  final Stream<List<Map<String, dynamic>>> _categoriesStream =
      Db().getCategoriesStream();
  SortMode _sort = SortMode.date;

  /// Stream della singola transazione, richiesto da TransactionCard per il dettaglio.
  Stream<Map<String, dynamic>> _streamOf(TransactionModel t) =>
      _transactionsStream
          .map((rows) => rows.firstWhere((row) => row["id"] == t.id));

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        backgroundColor: colors.surface,
        scrolledUnderElevation: 0,
        toolbarHeight: 80,
        leading: IconButton(
          padding: const EdgeInsets.only(left: 20),
          onPressed: () => Navigator.pop(context),
          icon: Text(
            String.fromCharCode(Icons.arrow_back_rounded.codePoint),
            style: TextStyle(
                fontFamily: Icons.arrow_back_rounded.fontFamily,
                fontSize: 30,
                fontWeight: FontWeight.w800,
                color: colors.onSurface),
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
              final range = AmountModel(
                  label: "", start: widget.from, end: widget.to, amount: 0);
              final transactions = joinTransactionsWithCategories(
                      transactionsSnapshot.data!, categoriesSnapshot.data!)
                  .where((t) =>
                      t.category.id == widget.category.id &&
                      range.contains(t.date))
                  .toList();
              return _buildBody(context, transactions);
            },
          );
        },
      ),
    );
  }

  Widget _buildBody(BuildContext context, List<TransactionModel> transactions) {
    final colors = Theme.of(context).colorScheme;
    final total = transactions.fold(0.0, (sum, t) => sum + t.amount);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
      children: [
        // TITOLO
        Text(
          widget.category.name,
          style: TextStyle(
              color: colors.onSurface,
              fontSize: 28,
              fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        // TOTALE · PERIODO + ORDINAMENTO
        Row(
          children: [
            Expanded(
              child: Text.rich(
                TextSpan(children: [
                  TextSpan(text: "${formatDoubleToString(total)} €"),
                  TextSpan(
                    text: " · ${widget.periodLabel}",
                    style: TextStyle(color: colors.onTertiary),
                  ),
                ]),
                style: TextStyle(color: colors.onSurface, fontSize: 17),
              ),
            ),
            SortButton(
              value: _sort,
              onSelected: (mode) => setState(() => _sort = mode),
            ),
          ],
        ),
        const SizedBox(height: 28),
        if (transactions.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 30),
            child: Text(
              "Nessuna transazione in questo periodo.",
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.onTertiary, fontSize: 15),
            ),
          )
        else if (_sort == SortMode.date)
          ..._byDate(context, transactions)
        else
          ..._byAmount(transactions),
      ],
    );
  }

  /// "Per data": un'intestazione per giorno e le transazioni del giorno in un'unica card.
  List<Widget> _byDate(
      BuildContext context, List<TransactionModel> transactions) {
    final colors = Theme.of(context).colorScheme;
    final sign = amountSign(widget.type);
    return [
      for (final day in groupByDay(transactions)) ...[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(dayLabel(day.day),
                  style: TextStyle(
                      color: colors.onSurface,
                      fontSize: 16,
                      fontWeight: FontWeight.w500)),
              Text("$sign${formatDoubleToString(day.total)} €",
                  style: TextStyle(color: colors.onTertiary, fontSize: 16)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < day.transactions.length; i++)
          TransactionCard(
            transaction: day.transactions[i],
            transactionStream: _streamOf(day.transactions[i]),
            padding: _rowPadding(
                isFirst: i == 0, isLast: i == day.transactions.length - 1),
            borderRadius: _rowRadius(
                isFirst: i == 0, isLast: i == day.transactions.length - 1),
          ),
        const SizedBox(height: 28),
      ],
    ];
  }

  /// "Per importo": lista piatta, una card per transazione.
  List<Widget> _byAmount(List<TransactionModel> transactions) {
    return [
      for (final t in sortByAmount(transactions)) ...[
        TransactionCard(
          transaction: t,
          transactionStream: _streamOf(t),
          padding: _rowPadding(isFirst: true, isLast: true),
          borderRadius: _rowRadius(isFirst: true, isLast: true),
        ),
        const SizedBox(height: 16),
      ],
    ];
  }

  // Come DaySection nella lista delle transazioni: le righe di un giorno
  // formano un'unica card arrotondata solo in cima e in fondo.
  static EdgeInsets _rowPadding(
          {required bool isFirst, required bool isLast}) =>
      EdgeInsets.only(
          left: 25, right: 25, top: isFirst ? 10 : 0, bottom: isLast ? 10 : 0);

  static BorderRadius _rowRadius(
          {required bool isFirst, required bool isLast}) =>
      BorderRadius.vertical(
        top: isFirst ? const Radius.circular(22) : Radius.zero,
        bottom: isLast ? const Radius.circular(22) : Radius.zero,
      );
}

/// Pulsante dell'ordinamento: la voce attiva ha la spunta (O3).
class SortButton extends StatelessWidget {
  const SortButton({super.key, required this.value, required this.onSelected});

  final SortMode value;
  final ValueChanged<SortMode> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    CheckedPopupMenuItem<SortMode> item(SortMode mode, String label) =>
        CheckedPopupMenuItem(
          value: mode,
          checked: mode == value,
          child: Text(label,
              style: TextStyle(color: colors.onSurface, fontSize: 16)),
        );
    return PopupMenuButton<SortMode>(
      tooltip: "Ordina",
      color: colors.surfaceContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      onSelected: onSelected,
      itemBuilder: (context) => [
        item(SortMode.date, "Per data"),
        item(SortMode.amount, "Per importo")
      ],
      child: Container(
        width: 48,
        height: 48,
        decoration:
            BoxDecoration(shape: BoxShape.circle, color: colors.tertiary),
        child: Icon(Icons.sort_rounded, color: colors.onSurface),
      ),
    );
  }
}
