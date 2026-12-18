import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:excel/excel.dart'
    show DoubleCellValue, IntCellValue, TextCellValue;
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/common/services/db.dart';
import 'package:mobile/common/widgets/loading_import_widget.dart';

/// Canale con cui file_picker apre la finestra "Salva con nome" di Android.
const channel = MethodChannel('miguelruivo.flutter.plugins.filepicker');

/// Tocca un pulsante che salva esempio.xlsx. La finestra di Android è
/// simulata da [answer]; restituisce la chiamata che le è arrivata.
Future<MethodCall?> tapSave(
    WidgetTester tester, Future<Object?> Function() answer) async {
  MethodCall? call;
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (c) {
    call = c;
    return answer();
  });
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: Builder(
        builder: (context) => TextButton(
          onPressed: () => saveAsset(
              context, "assets/download/esempio.xlsx", "esempio.xlsx"),
          child: const Text("salva"),
        ),
      ),
    ),
  ));
  await tester.tap(find.text("salva"));
  // Il caricamento dell'asset legge un file vero: serve il tempo reale.
  await tester
      .runAsync(() => Future.delayed(const Duration(milliseconds: 200)));
  await tester.pump();
  return call;
}

void main() {
  testWidgets("salva l'asset con il nome scelto, non in un percorso fisso (B7)",
      (tester) async {
    final call = await tapSave(tester, () async => "/qualsiasi/esempio.xlsx");

    expect(call?.method, "save");
    expect(call?.arguments["fileName"], "esempio.xlsx");
    expect(call?.arguments["bytes"], isNotEmpty);
    expect(find.text("Salvato sul dispositivo"), findsOneWidget);
  });

  testWidgets("se l'utente annulla non mostra nulla", (tester) async {
    await tapSave(tester, () async => null);

    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets("se il salvataggio fallisce lo dice", (tester) async {
    await tapSave(
        tester, () async => throw PlatformException(code: "nessuna app"));

    expect(find.text("File non salvato"), findsOneWidget);
  });

  test("un importo scritto come testo accetta la virgola", () {
    expect(importAmount(TextCellValue("12,50")), 12.5);
    expect(importAmount(TextCellValue("12.50")), 12.5);
    expect(importAmount(TextCellValue(" 1234 ")), 1234);
    expect(importAmount(const DoubleCellValue(7.25)), 7.25);
    expect(importAmount(const IntCellValue(3)), 3);
  });
}
