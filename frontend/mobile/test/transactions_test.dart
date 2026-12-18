import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/common/utils/utils.dart';
import 'package:mobile/screens/graphs/components/graphs_data.dart'
    show groupByDay, groupSortedByDay, monthNames;
import 'package:mobile/screens/transactions/components/date_scroll_transactions_widget.dart';
import 'package:mobile/screens/transactions/components/date_transaction_widget.dart';
import 'package:mobile/screens/transactions/components/day_section.dart';
import 'package:mobile/screens/transactions/components/scrollable_title.dart';
import 'package:mobile/screens/transactions/components/search_bar_widget.dart';
import 'package:mobile/screens/transactions/transactions_screen.dart';
import 'package:mobile/theme/theme_constants.dart';
import 'package:mobile/theme/theme_manager.dart';
import 'package:provider/provider.dart';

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
    final days = groupSortedByDay([
      tx(1, 30, DateTime(2026, 12, 17, 10), home),
      tx(2, 100, DateTime(2026, 12, 17, 9), salary),
      tx(3, 20, DateTime(2026, 12, 2), home),
      tx(4, 5, DateTime(2026, 11, 30), home),
    ]);
    expect(days.map((d) => d.day), [
      DateTime(2026, 12, 17),
      DateTime(2026, 12, 2),
      DateTime(2026, 11, 30)
    ]);
    expect(days[0].signedTotal, 70);
    expect(days[0].transactions, hasLength(2));

    // Con l'intestazione da 24: il 17/12 è alto 50 + 24 + 2 card da 90,
    // il 02/12 50 + 24 + 90.
    final offsets = monthOffsets(days, 24);
    expect(offsets.keys, [DateTime(2026, 12), DateTime(2026, 11)]);
    expect(offsets[DateTime(2026, 12)], 0);
    expect(offsets[DateTime(2026, 11)], 254 + 164);
  });

  test("nello stesso giorno resta l'ordine dello stream, come nella Home", () {
    final home = cat(1, "CASA", Type.uscita);
    final sameTime = DateTime(2026, 12, 17);
    final stream = [tx(5, 10, sameTime, home), tx(9, 20, sameTime, home)];
    final ids = groupSortedByDay(stream).single.transactions.map((t) => t.id);
    expect(ids, [5, 9]);
    // groupByDay invece riordina (a parità di data, id più alto prima).
    expect(groupByDay(stream).single.transactions.map((t) => t.id), [9, 5]);
  });

  group("altezza di un giorno, per la lista lazy", () {
    final home = cat(1, "CASA", Type.uscita);
    final day = groupByDay([
      tx(1, 30, DateTime(2026, 12, 17, 10), home),
      tx(2, 12, DateTime(2026, 12, 17, 9), home),
      tx(3, 5, DateTime(2026, 12, 17, 8), home),
    ]).single;

    for (final scale in [1.0, 1.3]) {
      testWidgets("con il testo a $scale il giorno è alto quanto dayExtent",
          (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpWidget(ChangeNotifierProvider(
          create: (_) =>
              ThemeManager(themeMode: ThemeMode.dark, capsLock: false),
          child: MaterialApp(
              theme: darkTheme,
              home: Scaffold(
                  body: SingleChildScrollView(
                      child: DaySection(
                          day: day,
                          transactionsStream: const Stream.empty())))),
        ));
        final header = dayHeaderHeight(tester.element(find.byType(DaySection)));
        expect(tester.getSize(find.byType(DaySection)).height,
            dayExtent(day, header));
        // L'intestazione è alta quanto la riga della data, come prima della
        // lista lazy: né tagliata né con spazio in più.
        final date = tester.renderObject<RenderParagraph>(find.descendant(
            of: find.byType(DateTransactionWidget),
            matching: find.text("17/12/2026")));
        expect(date.getMaxIntrinsicHeight(double.infinity),
            closeTo(header, 0.01));
      });
    }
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
    /// Sopra i giorni c'è uno spazio alto [top], come titolo e ricerca.
    Future<ScrollController> pumpBar(WidgetTester tester, List<DateTime> months,
        {List<double>? heights, double top = 300}) async {
      double height(int i) => heights?[i] ?? 1500;
      final offsets = <DateTime, double>{};
      var offset = 0.0;
      for (final (i, m) in months.indexed) {
        offsets[m] = offset;
        offset += height(i);
      }
      final daysKey = GlobalKey();
      final controller = ScrollController();
      await tester.pumpWidget(MaterialApp(
          theme: darkTheme,
          home: Scaffold(
              body: Stack(children: [
            // Come TransactionsScreen: sopra la ricerca, poi i giorni in una
            // lista lazy con le altezze note (qui un giorno per mese).
            CustomScrollView(controller: controller, slivers: [
              SliverToBoxAdapter(child: SizedBox(height: top)),
              SliverVariedExtentList.builder(
                key: daysKey,
                itemCount: months.length,
                itemExtentBuilder: (i, _) =>
                    i < months.length ? height(i) : null,
                itemBuilder: (context, i) => Align(
                    alignment: Alignment.topLeft,
                    child:
                        Text("giorno di ${months[i].month}/${months[i].year}")),
              ),
            ]),
            DateScrollTransactionsWidget(
                monthOffsets: offsets,
                daysKey: daysKey,
                scrollController: controller),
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

    testWidgets("toccando il mese più recente la barra non sparisce",
        (tester) async {
      // Il primo giorno è a 150: il salto si ferma a 150 - 96 = 54, sotto la
      // soglia di 100 a cui la barra compare scorrendo.
      final controller = await pumpBar(tester, [january, december], top: 150);
      controller.jumpTo(500);
      await tester.pumpAndSettle();

      await tester.tap(find.text("Gennaio"));
      await tester.pumpAndSettle();
      expect(controller.offset, closeTo(54, 1));
      expect(find.text("Gennaio"), findsOneWidget);
      expect(highlighted(tester, "Gennaio"), isTrue);
    });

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

    final manyMonths = [
      for (var i = 0; i < 14; i++) DateTime(now.year - 1, 12 - i)
    ];
    String label(DateTime m) => "${monthNames[m.month - 1]} ${m.year}";
    String dayText(DateTime m) => "giorno di ${m.month}/${m.year}";

    testWidgets("salta a un mese che la lista non ha ancora costruito",
        (tester) async {
      final controller = await pumpBar(tester, manyMonths);
      controller.jumpTo(200);
      await tester.pumpAndSettle();
      final target = manyMonths[3];
      // Il suo primo giorno è a 300 + 3 * 1500, lontano dallo schermo.
      expect(find.text(dayText(target)), findsNothing);

      // La pill può essere fuori dalla barra: prima la porta in vista.
      await tester.ensureVisible(find.text(label(target)));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label(target)));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text(dayText(target))).dy, closeTo(96, 1));
      expect(highlighted(tester, label(target)), isTrue);
    });

    testWidgets("la pill è giusta anche se i mesi sopra non sono più costruiti",
        (tester) async {
      final controller = await pumpBar(tester, manyMonths);
      // Il primo giorno di manyMonths[7] è appena salito sopra la barra.
      controller.jumpTo(300 + 7 * 1500 - 96 + 10);
      await tester.pumpAndSettle();
      expect(find.text(dayText(manyMonths[0])), findsNothing);
      expect(highlighted(tester, label(manyMonths[7])), isTrue);
      expect(highlighted(tester, label(manyMonths[6])), isFalse);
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

  testWidgets("il titolo va al suo posto anche con uno scorrimento veloce",
      (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(MaterialApp(
        theme: darkTheme,
        home: Scaffold(
            body: CustomScrollView(controller: controller, slivers: [
          ScrollableTitle(scrollController: controller, text: "Transazioni"),
          const SliverToBoxAdapter(child: SizedBox(height: 3000)),
        ]))));
    double titleLeft() => (tester
            .widget<FlexibleSpaceBar>(find.byType(FlexibleSpaceBar))
            .titlePadding as EdgeInsets)
        .left;

    expect(titleLeft(), 20);
    // Un salto solo, come i fotogrammi di un fling che saltano i primi 50.
    controller.jumpTo(300);
    await tester.pump();
    expect(titleLeft(), 70);
    controller.jumpTo(25);
    await tester.pump();
    expect(titleLeft(), 45);
    controller.jumpTo(0);
    await tester.pump();
    expect(titleLeft(), 20);
  });
}
