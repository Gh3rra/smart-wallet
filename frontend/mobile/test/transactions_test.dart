import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/common/utils/utils.dart';
import 'package:mobile/screens/transactions/components/date_scroll_transactions_widget.dart';
import 'package:mobile/screens/transactions/components/date_transaction_widget.dart';
import 'package:mobile/screens/transactions/transactions_screen.dart';
import 'package:mobile/theme/theme_constants.dart';

import 'graphs_data_test.dart' show cat, tx;

void main() {
  final day = DateTime(2026, 12, 17);

  test("le uscite contano in negativo (B1)", () {
    final income = tx(1, 100, day, cat(1, "STIPENDIO", Type.entrata));
    final expense = tx(2, 30, day, cat(2, "CASA", Type.uscita));
    expect(income.signedAmount, 100);
    expect(expense.signedAmount, -30);
    expect(income.signedAmount + expense.signedAmount, 70);
  });

  for (final (total, text) in [
    (70.0, "+70 €"),
    (-30.5, "-30,5 €"),
    (0.0, "0 €")
  ]) {
    testWidgets("il totale del giorno $total si legge \"$text\"",
        (tester) async {
      await tester.pumpWidget(MaterialApp(
          theme: darkTheme,
          home: Scaffold(
              body: DateTransactionWidget(
                  date: "17/12/2026", totalAmount: total))));
      expect(find.text(text), findsOneWidget);
    });
  }

  test("giorni e mesi nell'ordine della lista, totali con il segno", () {
    final home = cat(1, "CASA", Type.uscita);
    final salary = cat(2, "STIPENDIO", Type.entrata);
    final transactions = [
      tx(1, 30, DateTime(2026, 12, 17, 10), home),
      tx(2, 100, DateTime(2026, 12, 17, 9), salary),
      tx(3, 20, DateTime(2026, 12, 2), home),
      tx(4, 5, DateTime(2026, 11, 30), home),
    ];
    final grouped = groupTransactions(transactions);
    expect(grouped.keys, ["17/12/2026", "02/12/2026", "30/11/2026"]);
    expect(grouped["17/12/2026"]!["totalAmount"], 70);
    expect(grouped["17/12/2026"]!["transactions"], hasLength(2));
    expect(monthsOf(transactions), [DateTime(2026, 12), DateTime(2026, 11)]);
  });

  group("barra dei mesi (B2)", () {
    final now = DateTime.now();
    final previousYear = "Dicembre ${now.year - 1}";

    Future<ScrollController> pumpBar(
        WidgetTester tester, List<DateTime> months) async {
      final keys = {for (final m in months) m: GlobalKey()};
      final controller = ScrollController();
      await tester.pumpWidget(MaterialApp(
          theme: darkTheme,
          home: Scaffold(
              body: Stack(children: [
            CustomScrollView(controller: controller, slivers: [
              SliverList(
                  // Come TransactionsScreen: sopra la ricerca, poi i giorni
                  // in una ListView interna (TransactionsGenerator), costruiti
                  // anche fuori dallo schermo.
                  delegate: SliverChildListDelegate([
                const SizedBox(height: 300),
                ListView(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      for (final m in months)
                        Container(
                            key: keys[m],
                            height: 1500,
                            alignment: Alignment.topLeft,
                            child: Text("giorno di ${m.month}/${m.year}")),
                    ]),
              ])),
            ]),
            DateScrollTransactionsWidget(
                months: months, monthKeys: keys, scrollController: controller),
          ]))));
      return controller;
    }

    testWidgets("compare scorrendo e salta al mese toccato", (tester) async {
      final months = [DateTime(now.year, 1), DateTime(now.year - 1, 12)];
      final controller = await pumpBar(tester, months);
      expect(find.text("Gennaio"), findsNothing);

      controller.jumpTo(200);
      await tester.pump();
      expect(find.text("Gennaio"), findsOneWidget);
      expect(find.text(previousYear), findsOneWidget);

      await tester.tap(find.text(previousYear));
      await tester.pumpAndSettle();
      // Il primo giorno di dicembre si ferma sotto il titolo (56) e la barra (40).
      expect(tester.getTopLeft(find.text("giorno di 12/${now.year - 1}")).dy,
          closeTo(96, 1));

      controller.jumpTo(0);
      await tester.pump();
      expect(find.text("Gennaio"), findsNothing);
    });

    testWidgets("con un solo mese non compare", (tester) async {
      final controller = await pumpBar(tester, [DateTime(now.year, 1)]);
      controller.jumpTo(200);
      await tester.pump();
      expect(find.text("Gennaio"), findsNothing);
    });
  });
}
