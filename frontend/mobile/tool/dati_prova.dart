// Genera tools/app/out/dati_prova.xlsx: transazioni inventate per l'account
// di prova, nel formato letto da Db.importFromExcel (un solo foglio, nessuna
// intestazione, colonne: titolo, importo, data, categoria, tipo).
//
// Uso, da frontend/mobile:  dart run tool/dati_prova.dart
//
// Copre gli ultimi 18 mesi fino a oggi. Contiene di proposito i casi
// particolari della pagina Grafici (docs/SPEC_GRAFICI.md): l'ultimo giorno del
// mese, importi sopra i mille, una categoria sotto l'1%, una categoria con una
// sola transazione, un nome con l'accento e un mese senza transazioni.
import 'dart:io';
import 'dart:math';

import 'package:excel/excel.dart';

const output = "../../tools/app/out/dati_prova.xlsx";

/// Uscite di ogni mese, in un giorno a caso: titolo, categoria, importo minimo e massimo.
const monthlyExpenses = [
  ("Spesa al supermercato", "USCITE", 20, 90),
  ("Spesa al mercato", "USCITE", 10, 40),
  ("Benzina", "VEICOLI", 40, 70),
  ("Palestra", "SPORT", 35, 35),
  ("Farmacia", "SALUTE", 5, 40),
  ("Bollette", "CASA", 60, 140),
  ("Abbonamento streaming", "ABBONAMENTI", 13, 13),
];

void main() {
  final random = Random(42);
  final today = DateTime.now();
  final excel = Excel.createExcel();
  final sheet = excel[excel.getDefaultSheet()!];

  void add(String title, num amount, DateTime date, String category,
      String type) {
    if (date.isAfter(today)) return;
    sheet.appendRow([
      TextCellValue(title),
      DoubleCellValue(amount.toDouble()),
      DateCellValue.fromDateTime(date),
      TextCellValue(category),
      TextCellValue(type),
    ]);
  }

  for (var monthsAgo = 17; monthsAgo >= 0; monthsAgo--) {
    // Un mese senza transazioni: pagina vuota a metà dello swipe.
    if (monthsAgo == 9) continue;

    final month = DateTime(today.year, today.month - monthsAgo);
    final lastDay = DateTime(month.year, month.month + 1, 0).day;
    DateTime day(int d) => DateTime(month.year, month.month, d);

    add("Stipendio", 1500, day(27), "STIPENDIO", "entrata");
    add("Affitto", 450, day(1), "CASA", "uscita");
    add("Cena fuori", 45, day(lastDay), "USCITE", "uscita");
    add("Fotocopie", 0.8, day(10), "UNIVERSITÀ", "uscita");

    for (final (title, category, min, max) in monthlyExpenses) {
      final amount = min + random.nextInt(max - min + 1) + random.nextInt(100) / 100;
      add(title, amount, day(1 + random.nextInt(lastDay)), category, "uscita");
    }

    if (monthsAgo % 4 == 0) {
      add("Regalo di compleanno", 50, day(15), "REGALI", "entrata");
    }
    if (monthsAgo % 6 == 2) {
      add("Volo e hotel", 1200, day(12), "VIAGGI", "uscita");
    }
  }

  final file = File(output)..createSync(recursive: true);
  file.writeAsBytesSync(excel.encode()!);
  stdout.writeln("${sheet.maxRows} transazioni in tools/app/out/dati_prova.xlsx");
}
