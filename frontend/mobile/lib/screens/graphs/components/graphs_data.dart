// Calcoli della pagina Grafici, separati dalla UI per poterli testare.
// Specifica: docs/SPEC_GRAFICI.md

import 'dart:math' as math;

import 'package:intl/intl.dart';
import 'package:mobile/common/utils/utils.dart';
import 'package:mobile/model/category_model.dart';
import 'package:mobile/model/transaction_model.dart';

/// Ampiezza di una pagina del grafico: `1 m` oppure `1 a`.
enum GraphPeriod { month, year }

const List<String> monthNames = [
  "Gennaio",
  "Febbraio",
  "Marzo",
  "Aprile",
  "Maggio",
  "Giugno",
  "Luglio",
  "Agosto",
  "Settembre",
  "Ottobre",
  "Novembre",
  "Dicembre",
];

const List<String> monthInitials = [
  "G",
  "F",
  "M",
  "A",
  "M",
  "G",
  "L",
  "A",
  "S",
  "O",
  "N",
  "D",
];

/// La data senza ora, presa dai campi così come sono scritti
/// (la stessa data che l'utente vede nelle liste).
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Un gruppo del grafico (una barra): intervallo [start, end) con il suo importo.
class AmountModel {
  const AmountModel({
    required this.label,
    required this.start,
    required this.end,
    required this.amount,
  });

  final String label;
  final DateTime start;
  final DateTime end;
  final double amount;

  bool contains(DateTime date) {
    final d = dateOnly(date);
    return !d.isBefore(start) && d.isBefore(end);
  }
}

/// Una pagina del carosello: un mese diviso in blocchi di 7 giorni,
/// oppure un anno diviso in 12 mesi.
class GraphPage {
  const GraphPage({
    required this.period,
    required this.start,
    required this.end,
    required this.buckets,
  });

  final GraphPeriod period;
  final DateTime start;
  final DateTime end;
  final List<AmountModel> buckets;

  double get total => buckets.fold(0.0, (sum, b) => sum + b.amount);

  double get maxAmount =>
      buckets.fold(0.0, (maxValue, b) => math.max(maxValue, b.amount));

  /// "Dicembre 2026" oppure "2026".
  String get label => period == GraphPeriod.month
      ? "${monthNames[start.month - 1]} ${start.year}"
      : "${start.year}";

  /// Periodo mostrato nell'intestazione: "Dicembre 2026", "8-14", "Maggio".
  String headerLabel(int? selected) {
    if (selected == null) return label;
    return period == GraphPeriod.month
        ? buckets[selected].label
        : monthNames[selected];
  }

  /// Periodo mostrato nel dettaglio della categoria:
  /// "Dicembre 2026", "8-14 Dicembre 2026", "Maggio 2026".
  String detailLabel(int? selected) {
    if (selected == null) return label;
    return period == GraphPeriod.month
        ? "${buckets[selected].label} $label"
        : "${monthNames[selected]} ${start.year}";
  }
}

/// Totale di una categoria in un intervallo.
class CategoryAmountModel {
  const CategoryAmountModel({
    required this.category,
    required this.amount,
    required this.count,
    required this.percentage,
  });

  final CategoryModel category;
  final double amount;
  final int count;
  final double percentage;
}

/// Primo giorno del mese o dell'anno visualizzato, [periodsAgo] periodi fa.
DateTime periodStart(GraphPeriod period, DateTime now, int periodsAgo) =>
    period == GraphPeriod.month
        ? DateTime(now.year, now.month - periodsAgo)
        : DateTime(now.year - periodsAgo);

/// Costruisce la pagina [periodsAgo] periodi prima di [now] (0 = periodo corrente)
/// con gli importi delle transazioni di tipo [type].
GraphPage buildPage({
  required List<TransactionModel> transactions,
  required Type type,
  required GraphPeriod period,
  required DateTime now,
  int periodsAgo = 0,
}) {
  final start = periodStart(period, now, periodsAgo);
  final ranges = <(String, DateTime, DateTime)>[];

  if (period == GraphPeriod.month) {
    final lastDay = DateTime(start.year, start.month + 1, 0).day;
    for (var from = 1; from <= lastDay; from += 7) {
      final to = math.min(from + 6, lastDay);
      ranges.add((
        "$from-$to",
        DateTime(start.year, start.month, from),
        DateTime(start.year, start.month, to + 1),
      ));
    }
  } else {
    for (var m = 1; m <= 12; m++) {
      ranges.add((
        monthInitials[m - 1],
        DateTime(start.year, m),
        DateTime(start.year, m + 1),
      ));
    }
  }

  final ofType = transactions.where((t) => t.type == type).toList();
  final buckets = ranges.map((r) {
    final (label, from, to) = r;
    final bucket = AmountModel(label: label, start: from, end: to, amount: 0);
    final amount = ofType
        .where((t) => bucket.contains(t.date))
        .fold(0.0, (sum, t) => sum + t.amount);
    return AmountModel(label: label, start: from, end: to, amount: amount);
  }).toList();

  return GraphPage(
    period: period,
    start: start,
    end: period == GraphPeriod.month
        ? DateTime(start.year, start.month + 1)
        : DateTime(start.year + 1),
    buckets: buckets,
  );
}

/// Numero di pagine del carosello: dal periodo della transazione più vecchia
/// (di qualsiasi tipo) fino a quello corrente. Almeno 1.
int periodsCount({
  required List<TransactionModel> transactions,
  required GraphPeriod period,
  required DateTime now,
}) {
  if (transactions.isEmpty) return 1;
  final oldest = transactions
      .map((t) => t.date)
      .reduce((a, b) => a.isBefore(b) ? a : b);
  final count = period == GraphPeriod.month
      ? (now.year - oldest.year) * 12 + now.month - oldest.month + 1
      : now.year - oldest.year + 1;
  return math.max(1, count);
}

/// Totali per categoria delle transazioni di tipo [type] in [from, to),
/// in ordine di importo decrescente. Una sola voce per categoria.
List<CategoryAmountModel> categoryAmounts({
  required List<TransactionModel> transactions,
  required Type type,
  required DateTime from,
  required DateTime to,
}) {
  final range = AmountModel(label: "", start: from, end: to, amount: 0);
  final byCategory = <int, ({CategoryModel category, double amount, int count})>{};
  for (final t in transactions) {
    if (t.type != type || !range.contains(t.date)) continue;
    final current = byCategory[t.category.id];
    byCategory[t.category.id] = (
      category: current?.category ?? t.category,
      amount: (current?.amount ?? 0) + t.amount,
      count: (current?.count ?? 0) + 1,
    );
  }

  final total = byCategory.values.fold(0.0, (sum, c) => sum + c.amount);
  final result = byCategory.values
      .map((c) => CategoryAmountModel(
            category: c.category,
            amount: c.amount,
            count: c.count,
            percentage: total == 0 ? 0 : c.amount / total * 100,
          ))
      .toList()
    ..sort((a, b) {
      final byAmount = b.amount.compareTo(a.amount);
      return byAmount != 0 ? byAmount : a.category.name.compareTo(b.category.name);
    });
  return result;
}

/// Transazioni di uno stesso giorno, per la vista "Per data" del dettaglio.
class DayTransactions {
  const DayTransactions({required this.day, required this.transactions});

  final DateTime day;
  final List<TransactionModel> transactions;

  double get total => transactions.fold(0.0, (sum, t) => sum + t.amount);

  /// Entrate meno uscite, per la lista delle transazioni (B1).
  double get signedTotal =>
      transactions.fold(0.0, (sum, t) => sum + t.signedAmount);
}

/// Dalla più recente alla più vecchia; a parità di data, l'ultima inserita prima.
List<TransactionModel> sortByDate(List<TransactionModel> transactions) =>
    [...transactions]..sort((a, b) {
        final byDate = b.date.compareTo(a.date);
        return byDate != 0 ? byDate : b.id.compareTo(a.id);
      });

/// "Per data": raggruppate per giorno, dal giorno più recente.
List<DayTransactions> groupByDay(List<TransactionModel> transactions) =>
    groupSortedByDay(sortByDate(transactions));

/// Raggruppa per giorno transazioni già ordinate per data, senza cambiarne
/// l'ordine: la lista delle transazioni tiene quello dello stream, come la Home.
List<DayTransactions> groupSortedByDay(List<TransactionModel> transactions) {
  final groups = <DayTransactions>[];
  for (final t in transactions) {
    final day = dateOnly(t.date);
    if (groups.isEmpty || groups.last.day != day) {
      groups.add(DayTransactions(day: day, transactions: []));
    }
    groups.last.transactions.add(t);
  }
  return groups;
}

/// "Per importo": dalla più alta alla più bassa; a parità, la più recente prima.
List<TransactionModel> sortByAmount(List<TransactionModel> transactions) =>
    [...transactions]..sort((a, b) {
        final byAmount = b.amount.compareTo(a.amount);
        return byAmount != 0 ? byAmount : b.date.compareTo(a.date);
      });

/// Unisce le righe di `transactions` con quelle di `categories` (stream di Supabase).
/// Le transazioni senza categoria corrispondente vengono scartate.
List<TransactionModel> joinTransactionsWithCategories(
  List<Map<String, dynamic>> transactionRows,
  List<Map<String, dynamic>> categoryRows,
) {
  final categoriesById = {for (final c in categoryRows) c["id"]: c};
  final result = <TransactionModel>[];
  for (final row in transactionRows) {
    final category = categoriesById[row["category_id"]];
    if (category == null) continue;
    result.add(TransactionModel.fromMap({...row, "category": category}));
  }
  return result;
}

// ---------------------------------------------------------------------------
// Formati
// ---------------------------------------------------------------------------

/// "Hai speso" per le uscite, "Hai guadagnato" per le entrate.
String headerPrefix(Type type) =>
    type == Type.uscita ? "Hai speso" : "Hai guadagnato";

/// Importo intero con il punto delle migliaia: 2009.4 → "2.009".
String formatIntegerAmount(double amount) =>
    NumberFormat("#,##0", "it_IT").format(amount.round());

/// "37%", oppure "<1%" per le quote maggiori di 0 ma sotto l'1%.
String formatPercentage(double percentage) =>
    percentage > 0 && percentage < 1 ? "<1%" : "${percentage.round()}%";

/// "1 transazione", "5 transazioni".
String transactionsCountLabel(int count) =>
    count == 1 ? "1 transazione" : "$count transazioni";

/// "-" per le uscite, "+" per le entrate.
String amountSign(Type type) => type == Type.uscita ? "-" : "+";

/// Intestazione di un giorno nel dettaglio: "09 Dicembre 2026".
String dayLabel(DateTime date) =>
    "${date.day.toString().padLeft(2, "0")} ${monthNames[date.month - 1]} ${date.year}";
