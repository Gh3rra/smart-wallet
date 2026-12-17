import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/common/utils/utils.dart';
import 'package:mobile/screens/transactions/components/date_transaction_widget.dart';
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
}
