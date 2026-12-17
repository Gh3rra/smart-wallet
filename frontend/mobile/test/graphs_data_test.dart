import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/common/utils/utils.dart';
import 'package:mobile/model/category_model.dart';
import 'package:mobile/model/transaction_model.dart';
import 'package:mobile/screens/graphs/components/graphs_data.dart';

CategoryModel cat(int id, String name, Type type) => CategoryModel(
    id: id,
    name: name,
    type: type,
    icon: Icons.home.codePoint,
    createdAt: DateTime(2025),
    isSynced: 1);

TransactionModel tx(int id, double amount, DateTime date, CategoryModel c) =>
    TransactionModel(
        id: id,
        title: "T$id",
        amount: amount,
        date: date,
        categoryId: c.id,
        category: c,
        type: c.type,
        createdAt: date,
        updatedAt: date,
        isSynced: 1);

void main() {
  final tech = cat(1, "TECNOLOGIA", Type.uscita);
  final health = cat(2, "SALUTE", Type.uscita);
  final food = cat(3, "SPESA", Type.uscita);
  final salary = cat(10, "STIPENDIO", Type.entrata);

  group("buildPage mese", () {
    test("blocchi di 7 giorni dal giorno 1, solo tipo e mese scelti", () {
      final page = buildPage(
        transactions: [
          tx(1, 10, DateTime(2026, 12, 1), tech),
          tx(2, 5, DateTime(2026, 12, 7, 23, 59), tech),
          tx(3, 20, DateTime(2026, 12, 8), health),
          tx(4, 7, DateTime(2026, 12, 31), food),
          tx(5, 100, DateTime(2026, 11, 30), tech), // altro mese
          tx(6, 1000, DateTime(2026, 12, 2), salary), // altro tipo
        ],
        type: Type.uscita,
        period: GraphPeriod.month,
        now: DateTime(2026, 12, 17),
      );
      expect(page.label, "Dicembre 2026");
      expect(page.buckets.map((b) => b.label),
          ["1-7", "8-14", "15-21", "22-28", "29-31"]);
      expect(page.buckets.map((b) => b.amount), [15, 20, 0, 0, 7]);
      expect(page.total, 42);
      expect(page.maxAmount, 20);
    });

    test("febbraio ha 4 blocchi, nel bisestile c'è anche 29-29", () {
      final feb = buildPage(
          transactions: [],
          type: Type.uscita,
          period: GraphPeriod.month,
          now: DateTime(2026, 2, 10));
      expect(feb.buckets.map((b) => b.label),
          ["1-7", "8-14", "15-21", "22-28"]);

      final leap = buildPage(
          transactions: [],
          type: Type.uscita,
          period: GraphPeriod.month,
          now: DateTime(2028, 2, 10));
      expect(leap.buckets.last.label, "29-29");
    });

    test("periodsAgo attraversa l'anno", () {
      final page = buildPage(
          transactions: [],
          type: Type.uscita,
          period: GraphPeriod.month,
          now: DateTime(2026, 1, 15),
          periodsAgo: 1);
      expect(page.label, "Dicembre 2025");
      expect(page.start, DateTime(2025, 12));
      expect(page.end, DateTime(2026, 1));
    });

    test("una data UTC da Supabase finisce nel giorno scritto", () {
      final page = buildPage(
          transactions: [tx(1, 30, DateTime.utc(2026, 12, 8), tech)],
          type: Type.uscita,
          period: GraphPeriod.month,
          now: DateTime(2026, 12, 17));
      expect(page.buckets[1].amount, 30);
    });

    test("etichette con una barra selezionata", () {
      final page = buildPage(
          transactions: [],
          type: Type.uscita,
          period: GraphPeriod.month,
          now: DateTime(2026, 12, 17));
      expect(page.headerLabel(null), "Dicembre 2026");
      expect(page.headerLabel(1), "8-14");
      expect(page.detailLabel(1), "8-14 Dicembre 2026");
    });
  });

  group("buildPage anno", () {
    test("12 mesi con le iniziali e le etichette", () {
      final page = buildPage(
        transactions: [
          tx(1, 50, DateTime(2026, 5, 13), health),
          tx(2, 25, DateTime(2026, 5, 1), tech),
          tx(3, 10, DateTime(2026, 12, 31), tech),
          tx(4, 99, DateTime(2025, 12, 31), tech), // anno precedente
        ],
        type: Type.uscita,
        period: GraphPeriod.year,
        now: DateTime(2026, 12, 17),
      );
      expect(page.label, "2026");
      expect(page.buckets.map((b) => b.label).join(), "GFMAMGLASOND");
      expect(page.buckets[4].amount, 75);
      expect(page.buckets[11].amount, 10);
      expect(page.total, 85);
      expect(page.headerLabel(4), "Maggio");
      expect(page.detailLabel(4), "Maggio 2026");
    });
  });

  group("periodsCount", () {
    final data = [
      tx(1, 1, DateTime(2025, 11, 3), tech),
      tx(2, 1, DateTime(2026, 6, 1), salary),
    ];
    test("dalla transazione più vecchia al periodo corrente", () {
      final now = DateTime(2026, 12, 17);
      expect(
          periodsCount(
              transactions: data, period: GraphPeriod.month, now: now),
          14);
      expect(
          periodsCount(transactions: data, period: GraphPeriod.year, now: now),
          2);
    });
    test("senza transazioni c'è comunque una pagina", () {
      expect(
          periodsCount(
              transactions: [],
              period: GraphPeriod.month,
              now: DateTime(2026, 12, 17)),
          1);
    });
  });

  group("categoryAmounts", () {
    test("una voce per categoria, ordinate per importo, con percentuali", () {
      final result = categoryAmounts(
        transactions: [
          tx(1, 300, DateTime(2026, 12, 3), tech),
          tx(2, 400, DateTime(2026, 12, 10), tech),
          tx(3, 100, DateTime(2026, 12, 9), health),
          tx(4, 100, DateTime(2026, 12, 9), food),
          tx(5, 999, DateTime(2026, 11, 9), food), // fuori periodo
          tx(6, 999, DateTime(2026, 12, 9), salary), // altro tipo
        ],
        type: Type.uscita,
        from: DateTime(2026, 12),
        to: DateTime(2027),
      );
      // nessun duplicato (bug G1 dell'app attuale)
      expect(result.map((c) => c.category.name),
          ["TECNOLOGIA", "SALUTE", "SPESA"]);
      expect(result.first.amount, 700);
      expect(result.first.count, 2);
      expect(result.first.percentage, closeTo(77.78, 0.01));
      expect(result.map((c) => c.percentage).reduce((a, b) => a + b),
          closeTo(100, 0.001));
    });
  });

  group("formati", () {
    test("importi interi con il punto delle migliaia", () {
      expect(formatIntegerAmount(2009.4), "2.009");
      expect(formatIntegerAmount(22756), "22.756");
      expect(formatIntegerAmount(0), "0");
    });
    test("percentuali", () {
      expect(formatPercentage(0.4), "<1%");
      expect(formatPercentage(36.8), "37%");
      expect(formatPercentage(0), "0%");
      expect(formatPercentage(100), "100%");
    });
    test("singolare e plurale (bug G3)", () {
      expect(transactionsCountLabel(1), "1 transazione");
      expect(transactionsCountLabel(5), "5 transazioni");
    });
    test("intestazione per tipo (bug G2)", () {
      expect(headerPrefix(Type.uscita), "Hai speso");
      expect(headerPrefix(Type.entrata), "Hai guadagnato");
    });
    test("giorno del dettaglio", () {
      expect(dayLabel(DateTime(2026, 12, 9)), "09 Dicembre 2026");
    });
  });

  group("dettaglio categoria", () {
    final a = tx(1, 50, DateTime(2026, 12, 9), health);
    final b = tx(2, 300, DateTime(2026, 7, 20), health);
    final c = tx(3, 75, DateTime(2026, 7, 20), health);
    final d = tx(4, 300, DateTime(2026, 1, 30), health);

    test("per data: giorni dal più recente, con il totale del giorno", () {
      final days = groupByDay([d, b, a, c]);
      expect(days.map((g) => dayLabel(g.day)),
          ["09 Dicembre 2026", "20 Luglio 2026", "30 Gennaio 2026"]);
      expect(days[1].transactions.map((t) => t.id), [3, 2]);
      expect(days[1].total, 375);
    });

    test("per importo: dal più alto, a parità il più recente", () {
      expect(sortByAmount([a, d, c, b]).map((t) => t.id), [2, 4, 3, 1]);
    });
  });

  group("joinTransactionsWithCategories", () {
    test("converte gli importi interi e scarta le categorie mancanti", () {
      Map<String, dynamic> row(int id, num amount, int categoryId) => {
            "id": id,
            "title": "T$id",
            "amount": amount,
            "date": "2026-12-09T00:00:00+00:00",
            "category_id": categoryId,
            "type": "uscita",
            "created_at": "2026-12-09T10:00:00+00:00",
            "updated_at": "2026-12-09T10:00:00+00:00",
          };
      final result = joinTransactionsWithCategories(
        [row(1, 352, 2), row(2, 12.5, 99)],
        [
          {
            "id": 2,
            "name": "SALUTE",
            "type": "uscita",
            "icon": Icons.home.codePoint,
            "created_at": "2025-01-01T00:00:00+00:00",
          }
        ],
      );
      expect(result, hasLength(1));
      expect(result.single.amount, 352.0);
      expect(result.single.category.name, "SALUTE");
    });
  });
}
