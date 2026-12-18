import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/screens/auth/signup_password_screen.dart';

/// Scrive [password] in "Password" e "Conferma password" e tocca "Continua".
Future<void> submit(WidgetTester tester, String password) async {
  await tester.pumpWidget(const MaterialApp(
    home: SignUpPasswordScreen(
        email: "prova@example.com", name: "Mario", surname: "Rossi"),
  ));
  await tester.enterText(find.byType(TextField).at(0), password);
  await tester.enterText(find.byType(TextField).at(1), password);
  await tester.ensureVisible(find.text("Continua"));
  await tester.tap(find.text("Continua"));
  await tester.pump();
}

void main() {
  testWidgets("una password sotto gli 8 caratteri non va avanti",
      (tester) async {
    await submit(tester, "Abc1234");

    // La X rossa compare solo sulla regola non rispettata.
    expect(find.byIcon(Icons.close), findsOneWidget);
  });

  testWidgets("se la registrazione fallisce resta sulla pagina e lo dice",
      (tester) async {
    // Nel test Supabase non è inizializzato: la registrazione fallisce,
    // come succederebbe senza rete.
    await submit(tester, "Abc12345");

    expect(
        find.text(
            "Registrazione non riuscita. Controlla la connessione e riprova."),
        findsOneWidget);
    expect(find.byType(SignUpPasswordScreen), findsOneWidget);
  });
}
