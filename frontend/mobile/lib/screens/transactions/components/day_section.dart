import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mobile/common/widgets/transaction_card.dart';
import 'package:mobile/screens/graphs/components/graphs_data.dart';
import 'package:mobile/screens/transactions/components/date_transaction_widget.dart';

/// Altezza dell'intestazione di un giorno: una riga di testo come quelle di
/// [DateTransactionWidget], misurata senza costruire il giorno. Il testo
/// eredita dal tema (bodyMedium) l'interlinea, che Flutter arrotonda: per
/// questo si misura invece di calcolarla.
double dayHeaderHeight(BuildContext context) {
  final painter = TextPainter(
    text: TextSpan(
        text: "0",
        style: Theme.of(context)
            .textTheme
            .bodyMedium!
            .copyWith(fontSize: 16, fontWeight: FontWeight.w500)),
    textScaler: MediaQuery.textScalerOf(context),
    textDirection: Directionality.of(context),
  )..layout();
  final height = painter.height;
  painter.dispose();
  return height;
}

/// Altezza di [DaySection]: margini (10 + 10 + 30), intestazione e card
/// da 90. La lista la usa per costruire solo i giorni visibili; se cambia il
/// layout del giorno, va cambiata anche questa.
double dayExtent(DayTransactions day, double headerHeight) =>
    50 + headerHeight + 90.0 * day.transactions.length;

/// Un giorno della lista: la data con il totale e le sue transazioni in
/// un'unica card, arrotondata solo in cima e in fondo.
class DaySection extends StatelessWidget {
  const DaySection(
      {super.key, required this.day, required this.transactionsStream});
  final DayTransactions day;

  /// Lo stream di tutte le transazioni: il dettaglio ne segue una.
  final Stream<List<Map<String, dynamic>>> transactionsStream;

  @override
  Widget build(BuildContext context) {
    final transactions = day.transactions;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        children: [
          SizedBox(
            height: dayHeaderHeight(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 25),
              child: DateTransactionWidget(
                  date: DateFormat("dd/MM/yyyy").format(day.day),
                  totalAmount: day.signedTotal),
            ),
          ),
          Container(
            decoration: BoxDecoration(boxShadow: [
              BoxShadow(
                  color: Theme.of(context).colorScheme.shadow,
                  spreadRadius: -8,
                  blurRadius: 30)
            ], color: Colors.transparent),
            margin: const EdgeInsets.fromLTRB(20, 10, 20, 20),
            child: Column(
              children: [
                for (final (i, transaction) in transactions.indexed)
                  TransactionCard(
                    transactionStream: transactionsStream.map((rows) =>
                        rows.firstWhere((row) => row["id"] == transaction.id)),
                    transaction: transaction,
                    padding: EdgeInsets.only(
                        left: 25,
                        right: 25,
                        top: i == 0 ? 10 : 0,
                        bottom: i == transactions.length - 1 ? 10 : 0),
                    borderRadius: BorderRadius.vertical(
                      top: i == 0 ? const Radius.circular(20) : Radius.zero,
                      bottom: i == transactions.length - 1
                          ? const Radius.circular(20)
                          : Radius.zero,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
