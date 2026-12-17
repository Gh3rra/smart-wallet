import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/common/utils/utils.dart';
import 'package:mobile/screens/graphs/category_transactions_screen.dart';
import 'package:mobile/screens/graphs/graphs_screen.dart';
import 'package:mobile/theme/theme_constants.dart';

import 'graphs_data_test.dart' show cat, tx;

void main() {
  final tech = cat(1, "TECNOLOGIA", Type.uscita);
  final health = cat(2, "SALUTE", Type.uscita);
  final food = cat(3, "SPESA", Type.uscita);
  final salary = cat(10, "STIPENDIO", Type.entrata);

  final transactions = [
    tx(1, 500, DateTime(2026, 12, 3), tech),
    tx(2, 200, DateTime(2026, 12, 10), tech),
    tx(3, 100, DateTime(2026, 12, 9), health),
    tx(4, 300, DateTime(2026, 11, 20), food),
    tx(5, 50, DateTime(2026, 5, 13), health),
    tx(6, 1500, DateTime(2026, 12, 1), salary),
  ];

  late List<Object> tappedCategory;

  Future<void> pump(WidgetTester tester, {ThemeData? theme}) async {
    await tester.binding.setSurfaceSize(const Size(420, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tappedCategory = [];
    await tester.pumpWidget(MaterialApp(
      theme: theme ?? darkTheme,
      home: Scaffold(
        body: GraphsView(
          transactions: transactions,
          now: DateTime(2026, 12, 17),
          onCategoryTap: (category, type, from, to, label) =>
              tappedCategory = [category.name, type, from, to, label],
        ),
      ),
    ));
  }

  Finder header(String text) => find.text(text, findRichText: true);
  String total(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const ValueKey("graphs-total"))).data!;

  testWidgets("all'apertura: spese del mese corrente", (tester) async {
    await pump(tester);
    expect(header("Hai speso · Dicembre 2026"), findsOneWidget);
    expect(total(tester), "800 €");
    expect(find.text("TECNOLOGIA"), findsOneWidget);
    expect(find.text("2 transazioni"), findsOneWidget);
    expect(find.text("-700 €"), findsOneWidget);
    expect(find.text("88%"), findsOneWidget);
    expect(find.text("1 transazione"), findsOneWidget);
  });

  testWidgets("tap su una barra seleziona, secondo tap deseleziona",
      (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey("bar-1"))); // 8-14
    await tester.pumpAndSettle();
    expect(header("Hai speso · 8-14"), findsOneWidget);
    expect(total(tester), "300 €");
    expect(find.text("-200 €"), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey("bar-1")));
    await tester.pumpAndSettle();
    expect(header("Hai speso · Dicembre 2026"), findsOneWidget);
    expect(total(tester), "800 €");
  });

  testWidgets("tap su una barra vuota non seleziona nulla", (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey("bar-3"))); // 22-28
    await tester.pumpAndSettle();
    expect(header("Hai speso · Dicembre 2026"), findsOneWidget);
  });

  testWidgets("entrate e vista annuale", (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey("type-entrata")));
    await tester.pumpAndSettle();
    expect(header("Hai guadagnato · Dicembre 2026"), findsOneWidget);
    expect(total(tester), "1.500 €");
    expect(find.text("+1.500 €"), findsOneWidget);
    // asse Y con il punto delle migliaia
    expect(find.text("1.500"), findsOneWidget);
    expect(find.text("750"), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey("type-uscita")));
    await tester.tap(find.byKey(const ValueKey("period-year")));
    await tester.pumpAndSettle();
    expect(header("Hai speso · 2026"), findsOneWidget);
    expect(total(tester), "1.150 €");

    await tester.tap(find.byKey(const ValueKey("bar-4"))); // maggio
    await tester.pumpAndSettle();
    expect(header("Hai speso · Maggio"), findsOneWidget);
    expect(total(tester), "50 €");
  });

  testWidgets("tema chiaro: barre grigie visibili e testo bianco su 1 m",
      (tester) async {
    await pump(tester, theme: lightTheme);
    final colors = lightTheme.colorScheme;
    Color barColor(int i) {
      final bar = tester.widget<AnimatedContainer>(find.descendant(
          of: find.byKey(ValueKey("bar-$i")),
          matching: find.byType(AnimatedContainer)));
      return (bar.decoration! as BoxDecoration).color!;
    }

    await tester.tap(find.byKey(const ValueKey("bar-1")));
    await tester.pumpAndSettle();
    expect(barColor(1), colors.onSecondary);
    expect(barColor(0), colors.onSurface.withValues(alpha: 0.2));

    final selected = tester.widget<Text>(find.descendant(
        of: find.byKey(const ValueKey("period-month")),
        matching: find.byType(Text)));
    expect(selected.style!.color, Colors.white);
  });

  testWidgets("swipe verso destra mostra il mese precedente", (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey("bar-1")));
    await tester.pumpAndSettle();

    await tester.drag(
        find.byKey(const ValueKey("graphs-carousel")), const Offset(350, 0));
    await tester.pumpAndSettle();
    expect(header("Hai speso · Novembre 2026"), findsOneWidget);
    expect(total(tester), "300 €");
    expect(find.text("SPESA"), findsOneWidget);
  });

  testWidgets("il dettaglio riceve solo il periodo della barra selezionata",
      (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey("bar-1")));
    await tester.pumpAndSettle();
    await tester.tap(find.text("TECNOLOGIA"));
    expect(tappedCategory, [
      "TECNOLOGIA",
      Type.uscita,
      DateTime(2026, 12, 8),
      DateTime(2026, 12, 15),
      "8-14 Dicembre 2026",
    ]);
  });

  testWidgets("il menu di ordinamento segna la voce attiva (O3)",
      (tester) async {
    var sort = SortMode.date;
    await tester.pumpWidget(MaterialApp(
      theme: darkTheme,
      home: Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) => SortButton(
            value: sort,
            onSelected: (mode) => setState(() => sort = mode),
          ),
        ),
      ),
    ));
    Finder item(String label) =>
        find.widgetWithText(CheckedPopupMenuItem<SortMode>, label);
    Finder check(String label) =>
        find.descendant(of: item(label), matching: find.byIcon(Icons.done));

    await tester.tap(find.byIcon(Icons.sort_rounded));
    await tester.pumpAndSettle();
    expect(check("Per data"), findsOneWidget);
    expect(check("Per importo"), findsNothing);

    await tester.tap(item("Per importo"));
    await tester.pumpAndSettle();
    expect(sort, SortMode.amount);

    await tester.tap(find.byIcon(Icons.sort_rounded));
    await tester.pumpAndSettle();
    expect(check("Per data"), findsNothing);
    expect(check("Per importo"), findsOneWidget);
  });
}
