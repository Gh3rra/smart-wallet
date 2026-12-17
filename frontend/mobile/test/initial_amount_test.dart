import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/common/utils/utils.dart';
import 'package:mobile/model/user_model.dart';
import 'package:mobile/screens/home/components/home_header.dart';
import 'package:mobile/screens/settings/general/initial_amount_dialog.dart';
import 'package:mobile/theme/theme_constants.dart';

UserModel user({
  required double balance,
  required double wallets,
  double initial = 0,
}) =>
    UserModel.fromMap({
      'id': 'u',
      'total_balance': balance,
      'total_wallet': wallets,
      'initial_amount': initial,
      'created_at': '2026-12-17T10:00:00',
      'updated_at': '2026-12-17T10:00:00',
    });

Future<void> pump(WidgetTester tester, Widget child) => tester
    .pumpWidget(MaterialApp(theme: darkTheme, home: Scaffold(body: child)));

void main() {
  test("gli importi interi di Supabase diventano double", () {
    final u = UserModel.fromMap({
      'total_balance': 1000,
      'total_wallet': 980,
      'created_at': '2026-12-17T10:00:00',
      'updated_at': '2026-12-17T10:00:00',
    });
    expect(u.totalBalance, 1000.0);
    expect(u.totalWallet, 980.0);
    expect(u.initialAmount, 0.0);
  });

  test("importi negativi e con il punto si leggono", () {
    expect(formatDoubleFromString("-50,5"), -50.5);
    expect(formatDoubleFromString("1000.5"), 1000.5);
    expect(formatDoubleFromString("1000"), 1000);
  });

  testWidgets("senza differenza non c'è il pulsante", (tester) async {
    await pump(tester, HomeHeader(user: user(balance: 980, wallets: 980)));
    expect(find.text("Annulla differenza"), findsNothing);
  });

  testWidgets(
      "con una differenza il pulsante chiede conferma col nuovo importo",
      (tester) async {
    await pump(tester,
        HomeHeader(user: user(balance: 1000, wallets: 980, initial: 1000)));
    expect(find.text("La differenza è di 20"), findsOneWidget);

    await tester.tap(find.text("Annulla differenza"));
    await tester.pumpAndSettle();
    expect(
        find.text(
            "L'importo iniziale passerà da €\u00a01.000 a €\u00a0980, così il "
            "bilancio sarà uguale al totale dei portafogli."),
        findsOneWidget);

    await tester.tap(find.text("No"));
    await tester.pumpAndSettle();
    expect(find.text("Annullare la differenza?"), findsNothing);
  });

  testWidgets("portafogli più alti del bilancio: l'importo iniziale sale",
      (tester) async {
    await pump(tester, HomeHeader(user: user(balance: 950, wallets: 980)));
    await tester.tap(find.text("Annulla differenza"));
    await tester.pumpAndSettle();
    expect(find.textContaining("da €\u00a00 a €\u00a030,"), findsOneWidget);
  });

  testWidgets("il dialog mostra l'importo senza migliaia e rifiuta il testo",
      (tester) async {
    await pump(tester, const InitialAmountDialog(initialAmount: 1234.5));
    expect(find.text("1234,5"), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), "abc");
    await tester.tap(find.text("CONFERMA"));
    await tester.pump();
    expect(find.text("Inserisci un importo"), findsOneWidget);
  });
}
