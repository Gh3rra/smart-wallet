import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:excel/excel.dart'
    show
        CellValue,
        Data,
        DateCellValue,
        DoubleCellValue,
        Excel,
        IntCellValue,
        TextCellValue;
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/common/services/db.dart';
import 'package:mobile/common/utils/utils.dart';
import 'package:mobile/common/widgets/loading_import_widget.dart';
import 'package:mobile/model/category_model.dart';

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

  test("una data scritta come testo si legge come GG/MM/AAAA", () {
    expect(importDate(TextCellValue("29/11/2024")), DateTime.utc(2024, 11, 29));
    expect(importDate(TextCellValue(" 01/03/2025 ")), DateTime.utc(2025, 3, 1));
    expect(importDate(const DateCellValue(year: 2024, month: 11, day: 29)),
        DateTime.utc(2024, 11, 29));
  });

  test("una data illeggibile è un errore, non la data di oggi", () {
    for (final cell in [
      TextCellValue("31/02/2025"),
      TextCellValue("2024-11-29"),
      TextCellValue("domani"),
      null,
    ]) {
      expect(() => importDate(cell), throwsFormatException, reason: "$cell");
    }
  });

  group("righe dell'import", () {
    final categories = [
      for (final (id, name) in [(1, "CASA"), (2, "ALTRO")])
        CategoryModel(
            id: id,
            name: name,
            type: Type.uscita,
            icon: 0,
            createdAt: DateTime(2024),
            isSynced: 1),
    ];

    /// Le righe come le legge l'app da un file Excel.
    List<List<Data?>> sheet(List<List<CellValue>> rows) {
      final excel = Excel.createExcel();
      for (final row in rows) {
        excel["Sheet1"].appendRow(row);
      }
      return excel["Sheet1"].rows;
    }

    List<CellValue> row(String date, String category) => [
          TextCellValue("Spesa"),
          TextCellValue("12,50"),
          TextCellValue(date),
          TextCellValue(category),
          TextCellValue("USCITA"),
        ];

    test("legge data e importo scritti come testo", () {
      final transactions = importTransactions(
          sheet([row("29/11/2024", "casa")]), categories, "u");

      expect(transactions.single, {
        "title": "Spesa",
        "amount": 12.5,
        "date": "2024-11-29T00:00:00.000Z",
        "type": "uscita",
        "category_id": 1,
        "user_id": "u",
      });
    });

    test("una categoria sconosciuta diventa ALTRO", () {
      final transactions = importTransactions(
          sheet([row("29/11/2024", "BOH")]), categories, "u");

      expect(transactions.single["category_id"], 2);
    });

    test("una data illeggibile ferma l'import e dice la riga", () {
      final rows =
          sheet([row("29/11/2024", "CASA"), row("2024-11-30", "CASA")]);

      expect(
          () => importTransactions(rows, categories, "u"),
          throwsA(isA<FormatException>()
              .having((e) => e.message, "message", startsWith("Riga 2 "))));
    });
  });
}
