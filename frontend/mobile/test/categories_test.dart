import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/common/utils/utils.dart';
import 'package:mobile/common/widgets/category_widget.dart';
import 'package:mobile/theme/theme_constants.dart';

import 'graphs_data_test.dart' show cat;

void main() {
  for (final (name, type, canDelete) in [
    ("CASA", Type.uscita, true),
    ("ALTRO", Type.uscita, false),
    ("CREDITO", Type.uscita, false),
    ("DEBITO", Type.entrata, false),
  ]) {
    testWidgets("$name ${canDelete ? "si può" : "non si può"} eliminare (B4)",
        (tester) async {
      await tester.pumpWidget(MaterialApp(
          theme: darkTheme,
          home: Scaffold(body: CategoryWidget(category: cat(1, name, type)))));
      expect(find.byIcon(Icons.delete_rounded),
          canDelete ? findsOneWidget : findsNothing);
    });
  }
}
