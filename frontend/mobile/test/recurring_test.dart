import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/common/utils/utils.dart';
import 'package:mobile/model/recurring_model.dart';
import 'package:mobile/model/transaction_model.dart';
import 'package:mobile/screens/recurring/components/recurring_card.dart';
import 'package:mobile/theme/theme_constants.dart';
import 'package:mobile/theme/theme_manager.dart';
import 'package:provider/provider.dart';

import 'graphs_data_test.dart' show cat;

/// Come arriva dallo stream di Supabase.
RecurringModel recurring(
        {String start = "2026-10-17", int? months = 12, int generated = 3}) =>
    RecurringModel.fromMap({
      'id': 1,
      'title': "AFFITTO",
      'amount': 10, // un intero, come lo restituisce Supabase
      'type': "uscita",
      'category_id': 5,
      'wallet_id': null,
      'start_date': start,
      'months': months,
      'generated': generated,
    });

void main() {
  group("addMonths, come Postgres", () {
    test("il 31 va all'ultimo giorno del mese e poi torna al 31", () {
      final start = DateTime(2026, 1, 31);
      expect(addMonths(start, 1), DateTime(2026, 2, 28));
      expect(addMonths(start, 2), DateTime(2026, 3, 31));
      expect(addMonths(start, 3), DateTime(2026, 4, 30));
    });

    test("anni bisestili e cambio d'anno", () {
      expect(addMonths(DateTime(2028, 1, 31), 1), DateTime(2028, 2, 29));
      expect(addMonths(DateTime(2026, 11, 30), 2), DateTime(2027, 1, 30));
    });

    test("toglie l'ora", () {
      expect(addMonths(DateTime(2026, 12, 17, 15, 30), 0), DateTime(2026, 12, 17));
    });
  });

  test("fromMap: importo intero, data, mesi", () {
    final r = recurring();
    expect(r.amount, 10.0);
    expect(r.type, Type.uscita);
    expect(r.startDate, DateTime(2026, 10, 17));
    expect(r.nextDate, DateTime(2027, 1, 17));
    expect(r.isFinished, false);
  });

  test("terminata quando generated arriva a months, mai se senza fine", () {
    expect(recurring(months: 3, generated: 3).isFinished, true);
    expect(recurring(months: 0, generated: 0).isFinished, true);
    expect(recurring(months: null, generated: 500).isFinished, false);
  });

  test("description", () {
    expect(recurring().description, "Ogni mese · 3 di 12 · prossima 17/01/2027");
    expect(recurring(months: null).description,
        "Ogni mese · senza fine · prossima 17/01/2027");
    expect(recurring(months: 12, generated: 12).description,
        "Terminata · 12 di 12");
  });

  group("countDue", () {
    final today = DateTime(2026, 12, 17, 10);
    test("da oggi: una", () {
      expect(countDue(DateTime(2026, 12, 17, 15), null, today), 1);
    });
    test("da due mesi fa: tre, ma non più di months", () {
      expect(countDue(DateTime(2026, 10, 17), null, today), 3);
      expect(countDue(DateTime(2026, 10, 17), 2, today), 2);
    });
    test("da domani: nessuna", () {
      expect(countDue(DateTime(2026, 12, 18), null, today), 0);
    });
  });

  group("repeatPreview", () {
    final today = DateTime(2026, 12, 17, 10);
    test("per N mesi, con le date passate", () {
      expect(repeatPreview(DateTime(2026, 10, 17), 12, today),
          "12 transazioni, dal 17/10/2026 al 17/09/2027 · 3 aggiunte subito");
    });
    test("senza fine, da oggi", () {
      expect(repeatPreview(DateTime(2026, 12, 17), null, today),
          "Dal 17/12/2026, senza fine · 1 aggiunta subito");
    });
    test("un mese nel futuro; l'ultima data segue il 31", () {
      expect(repeatPreview(DateTime(2027, 1, 31), 1, today),
          "1 transazione, il 31/01/2027");
      expect(repeatPreview(DateTime(2027, 1, 31), 2, today),
          "2 transazioni, dal 31/01/2027 al 28/02/2027");
    });
  });

  group("upcomingNotifications", () {
    test("alle 9:00, dalla prossima, al massimo 12", () {
      final dates = recurring(months: null)
          .upcomingNotifications(DateTime(2026, 12, 17, 10));
      expect(dates.length, 12);
      expect(dates.first, DateTime(2027, 1, 17, 9));
      expect(dates.last, DateTime(2027, 12, 17, 9));
    });

    test("rispetta il numero di mesi", () {
      final dates = recurring(months: 5, generated: 3)
          .upcomingNotifications(DateTime(2026, 12, 17, 10));
      expect(dates, [DateTime(2027, 1, 17, 9), DateTime(2027, 2, 17, 9)]);
    });

    test("oggi prima delle 9 c'è, dopo le 9 no", () {
      final r = recurring(start: "2026-12-17", months: 2, generated: 0);
      expect(r.upcomingNotifications(DateTime(2026, 12, 17, 8)).first,
          DateTime(2026, 12, 17, 9));
      expect(r.upcomingNotifications(DateTime(2026, 12, 17, 9, 30)),
          [DateTime(2027, 1, 17, 9)]);
    });

    test("terminata: nessuna", () {
      expect(
          recurring(months: 3, generated: 3)
              .upcomingNotifications(DateTime(2026, 12, 17)),
          isEmpty);
    });
  });

  test("TransactionModel legge recurring_id", () {
    final map = {
      'id': 1,
      'title': "AFFITTO",
      'amount': 10,
      'date': "2026-12-17T00:00:00",
      'category_id': 5,
      'category': {
        'id': 5,
        'name': "CASA",
        'type': "uscita",
        'icon': Icons.home.codePoint,
        'created_at': "2025-01-01T00:00:00",
      },
      'type': "uscita",
      'created_at': "2026-12-17T06:00:00",
      'updated_at': "2026-12-17T06:00:00",
    };
    expect(TransactionModel.fromMap(map).recurringId, null);
    expect(TransactionModel.fromMap({...map, 'recurring_id': 7}).recurringId, 7);
  });

  group("RecurringCard", () {
    Future<void> pump(WidgetTester tester, RecurringModel r) =>
        tester.pumpWidget(ChangeNotifierProvider(
          create: (_) =>
              ThemeManager(themeMode: ThemeMode.dark, capsLock: false),
          child: MaterialApp(
            theme: darkTheme,
            home: Scaffold(
                body: RecurringCard(
                    recurring: r, category: cat(5, "CASA", Type.uscita))),
          ),
        ));

    testWidgets("attiva: importo, descrizione, Interrompi ed Elimina",
        (tester) async {
      await pump(tester, recurring());
      expect(find.text("AFFITTO"), findsOneWidget);
      expect(find.text("-10 €"), findsOneWidget);
      expect(find.text("Ogni mese · 3 di 12 · prossima 17/01/2027"),
          findsOneWidget);

      await tester.tap(find.text("AFFITTO"));
      await tester.pumpAndSettle();
      expect(find.text("Interrompi"), findsOneWidget);
      expect(find.text("Elimina"), findsOneWidget);

      await tester.tap(find.text("Annulla"));
      await tester.pumpAndSettle();
      expect(find.text("Interrompi"), findsNothing);
    });

    testWidgets("terminata: solo Elimina", (tester) async {
      await pump(tester, recurring(months: 12, generated: 12));
      expect(find.text("Terminata · 12 di 12"), findsOneWidget);

      await tester.tap(find.text("AFFITTO"));
      await tester.pumpAndSettle();
      expect(find.text("Interrompi"), findsNothing);
      expect(find.text("Elimina"), findsOneWidget);
    });
  });
}
