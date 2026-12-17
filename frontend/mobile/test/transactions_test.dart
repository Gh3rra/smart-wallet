import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/common/utils/utils.dart';
import 'package:mobile/screens/graphs/components/graphs_data.dart'
    show monthNames;
import 'package:mobile/screens/transactions/components/date_scroll_transactions_widget.dart';
import 'package:mobile/screens/transactions/components/date_transaction_widget.dart';
import 'package:mobile/screens/transactions/components/search_bar_widget.dart';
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

  group("ricerca", () {
    final home = cat(1, "CASA", Type.uscita);
    final salary = cat(2, "STIPENDIO", Type.entrata);
    final transactions = [
      tx(1, 500, day, home).copyWith(title: "Affitto dicembre"),
      tx(2, 1800, day, salary).copyWith(title: "Stipendio"),
      tx(3, 40, day, home).copyWith(title: "Bolletta luce"),
    ];
    List<int> ids(String query) =>
        filterTransactions(transactions, query).map((t) => t.id).toList();

    test("vuota o solo spazi: tutte", () {
      expect(ids(""), [1, 2, 3]);
      expect(ids("   "), [1, 2, 3]);
    });
    test("nel titolo, senza distinguere maiuscole e minuscole", () {
      expect(ids("AFFITTO"), [1]);
      expect(ids(" luce "), [3]);
    });
    test("nel nome della categoria", () {
      expect(ids("casa"), [1, 3]);
      expect(ids("stip"), [2]);
    });
    test("nessuna corrispondenza: lista vuota", () {
      expect(ids("vacanze"), isEmpty);
    });

    testWidgets("la barra passa il testo scritto", (tester) async {
      final controller = TextEditingController();
      final typed = <String>[];
      await tester.pumpWidget(MaterialApp(
          theme: darkTheme,
          home: Scaffold(
              body: SearchBarWidget(
                  controller: controller, onChanged: typed.add))));
      await tester.enterText(find.byType(TextFormField), "casa");
      expect(typed, ["casa"]);
      expect(controller.text, "casa");
    });

    testWidgets("toccando fuori il campo non è più attivo", (tester) async {
      await tester.pumpWidget(MaterialApp(
          theme: darkTheme,
          home: Scaffold(
              body: Column(children: [
            SearchBarWidget(
                controller: TextEditingController(), onChanged: (_) {}),
            const SizedBox(height: 300, child: Text("lista")),
          ]))));
      bool hasFocus() => tester
          .widget<EditableText>(find.byType(EditableText))
          .focusNode
          .hasFocus;

      await tester.tap(find.byType(TextFormField));
      await tester.pump();
      expect(hasFocus(), isTrue);

      await tester.tap(find.text("lista"));
      await tester.pump();
      expect(hasFocus(), isFalse);
    });

    testWidgets("nel tema chiaro resta arrotondato anche con il focus",
        (tester) async {
      await tester.pumpWidget(MaterialApp(
          theme: lightTheme,
          home: Scaffold(
              body: SearchBarWidget(
                  controller: TextEditingController(), onChanged: (_) {}))));
      final decoration =
          tester.widget<TextField>(find.byType(TextField)).decoration!;
      expect(decoration.focusedBorder, isA<OutlineInputBorder>());
      expect(decoration.focusedBorder, decoration.border);
    });
  });

  group("barra dei mesi (B2)", () {
    final now = DateTime.now();
    final previousYear = "Dicembre ${now.year - 1}";

    /// Ogni mese è alto [heights] (1500 se non indicato).
    Future<ScrollController> pumpBar(WidgetTester tester, List<DateTime> months,
        {List<double>? heights}) async {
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
                      for (final (i, m) in months.indexed)
                        Container(
                            key: keys[m],
                            height: heights?[i] ?? 1500,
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

    /// Il mese ha la pill se il suo testo ha il colore delle pill evidenziate.
    bool highlighted(WidgetTester tester, String label) =>
        tester.widget<Text>(find.text(label)).style?.color ==
        darkTheme.colorScheme.onPrimary;

    final january = DateTime(now.year, 1);
    final december = DateTime(now.year - 1, 12);
    final november = DateTime(now.year - 1, 11);
    final previousNovember = "Novembre ${now.year - 1}";

    testWidgets("la pill segue il mese che si sta guardando", (tester) async {
      final controller = await pumpBar(tester, [january, december, november]);

      controller.jumpTo(200);
      await tester.pumpAndSettle();
      expect(highlighted(tester, "Gennaio"), isTrue);
      expect(highlighted(tester, previousYear), isFalse);

      // Il primo giorno di dicembre (a 300 + 1500) sale fino alla barra (96).
      controller.jumpTo(1800 - 96);
      await tester.pumpAndSettle();
      expect(highlighted(tester, "Gennaio"), isFalse);
      expect(highlighted(tester, previousYear), isTrue);

      controller.jumpTo(1600);
      await tester.pumpAndSettle();
      expect(highlighted(tester, "Gennaio"), isTrue);
    });

    testWidgets("in fondo alla lista la pill va sull'ultimo mese, anche corto",
        (tester) async {
      // Il primo giorno di novembre non arriva mai alla barra.
      final controller = await pumpBar(tester, [january, december, november],
          heights: [1500, 1500, 200]);
      controller.jumpTo(controller.position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(highlighted(tester, previousNovember), isTrue);
    });

    testWidgets("toccando un mese corto la pill resta su quel mese",
        (tester) async {
      // Dicembre e novembre sono corti: toccando dicembre la lista si ferma
      // in fondo, dove la pill andrebbe su novembre.
      final controller = await pumpBar(tester, [january, december, november],
          heights: [1500, 200, 200]);
      controller.jumpTo(200);
      await tester.pumpAndSettle();

      await tester.tap(find.text(previousYear));
      await tester.pumpAndSettle();
      expect(controller.offset, controller.position.maxScrollExtent);
      expect(highlighted(tester, previousYear), isTrue);
      expect(highlighted(tester, previousNovember), isFalse);

      // Appena si scorre a mano, la pill torna a seguire la lista.
      controller.jumpTo(1000);
      await tester.pumpAndSettle();
      expect(highlighted(tester, "Gennaio"), isTrue);
    });

    testWidgets("con tanti mesi la barra porta in vista la pill",
        (tester) async {
      final months = [
        for (var i = 0; i < 14; i++) DateTime(now.year - 1, 12 - i)
      ];
      final controller = await pumpBar(tester, months);
      controller.jumpTo(controller.position.maxScrollExtent);
      await tester.pumpAndSettle();

      final oldest = "${monthNames[months.last.month - 1]} ${months.last.year}";
      expect(highlighted(tester, oldest), isTrue);
      final x = tester.getCenter(find.text(oldest)).dx;
      expect(x, inInclusiveRange(0, 800));
    });
  });
}
