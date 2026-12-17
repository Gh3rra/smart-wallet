import 'dart:math';

import 'package:intl/intl.dart';
import 'package:mobile/common/utils/utils.dart';

/// Transazione che si ripete ogni mese (tabella recurring_transactions).
/// Le transazioni le aggiunge Supabase: vedi supabase/transazioni_ricorrenti.sql.
class RecurringModel {
  final int id;
  final String title;
  final double amount;
  final Type type;
  final int categoryId;
  final int? walletId;
  final DateTime startDate;

  /// Numero di mesi; null vuol dire senza fine.
  final int? months;

  /// Transazioni già aggiunte.
  final int generated;

  RecurringModel({
    required this.id,
    required this.title,
    required this.amount,
    required this.type,
    required this.categoryId,
    required this.walletId,
    required this.startDate,
    required this.months,
    required this.generated,
  });

  factory RecurringModel.fromMap(Map<String, dynamic> map) {
    return RecurringModel(
      id: map['id'],
      title: map['title'],
      // JSON può restituire un int per gli importi interi (es. 352)
      amount: (map['amount'] as num).toDouble(),
      type: map['type'] == "entrata" ? Type.entrata : Type.uscita,
      categoryId: map['category_id'],
      walletId: map['wallet_id'],
      startDate: DateTime.parse(map['start_date']),
      months: map['months'],
      generated: map['generated'],
    );
  }

  /// Data della transazione numero [n], contando da 0.
  DateTime dateAt(int n) => addMonths(startDate, n);

  bool get isFinished => months != null && generated >= months!;

  DateTime get nextDate => dateAt(generated);

  /// Le notifiche delle prossime transazioni (al massimo 12), alle 9:00:
  /// il job di Supabase le aggiunge la mattina presto.
  List<DateTime> upcomingNotifications(DateTime now) {
    final dates = <DateTime>[];
    for (var n = generated; months == null || n < months!; n++) {
      final date = dateAt(n);
      final at9 = DateTime(date.year, date.month, date.day, 9);
      if (at9.isAfter(now)) dates.add(at9);
      if (dates.length == 12) break;
    }
    return dates;
  }

  /// "Ogni mese · 3 di 12 · prossima 17/01/2027", "Terminata · 12 di 12", …
  String get description {
    if (isFinished) return "Terminata · $generated di $months";
    final count = months == null ? "senza fine" : "$generated di $months";
    return "Ogni mese · $count · prossima ${DateFormat("dd/MM/yyyy").format(nextDate)}";
  }
}

/// Aggiunge [n] mesi come fa Postgres: se nel mese d'arrivo il giorno non
/// c'è, prende l'ultimo (31/01 + 1 mese = 28/02, 31/01 + 2 mesi = 31/03).
DateTime addMonths(DateTime date, int n) {
  final lastDay = DateTime(date.year, date.month + n + 1, 0).day;
  return DateTime(date.year, date.month + n, min(date.day, lastDay));
}

/// Quante transazioni di una ricorrente che parte da [start] cadono entro
/// [today]: alla creazione vengono aggiunte subito.
int countDue(DateTime start, int? months, DateTime today) {
  final day = DateTime(today.year, today.month, today.day);
  var n = 0;
  while ((months == null || n < months) && !addMonths(start, n).isAfter(day)) {
    n++;
  }
  return n;
}

/// Anteprima sotto "Ripeti" nel form, per esempio
/// "12 transazioni, dal 17/10/2026 al 17/09/2027 · 3 aggiunte subito".
/// [months] null vuol dire senza fine.
String repeatPreview(DateTime start, int? months, DateTime today) {
  final format = DateFormat("dd/MM/yyyy");
  final due = countDue(start, months, today);
  final now = due == 0
      ? ""
      : due == 1
          ? " · 1 aggiunta subito"
          : " · $due aggiunte subito";
  if (months == null) return "Dal ${format.format(start)}, senza fine$now";
  if (months == 1) return "1 transazione, il ${format.format(start)}$now";
  final last = addMonths(start, months - 1);
  return "$months transazioni, dal ${format.format(start)} "
      "al ${format.format(last)}$now";
}
