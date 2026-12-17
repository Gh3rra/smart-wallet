import 'package:intl/intl.dart';

enum Type { entrata, uscita }

/// Categorie della sezione crediti: CREDITO è un'uscita, DEBITO un'entrata.
const creditCategoryNames = ["CREDITO", "DEBITO"];

/// Categorie che non si possono eliminare: ALTRO serve all'import,
/// CREDITO e DEBITO alla sezione crediti.
const protectedCategoryNames = ["ALTRO", ...creditCategoryNames];

String formatDoubleToString(double num) {
  return NumberFormat("#,###.##", "it_IT").format(num);
}

double formatDoubleFromString(String num) {
  double n = NumberFormat("#,###.##", "it_IT")
      .parse(num.replaceAll(".", ","))
      .toDouble();
  return n;
}

double formatDouble(double num) {
  return formatDoubleFromString(NumberFormat("###.##").format(num));
}
