import 'package:flutter/material.dart';
import 'package:mobile/common/services/db.dart';
import 'package:mobile/model/category_model.dart';
import 'package:mobile/model/recurring_model.dart';
import 'package:mobile/screens/recurring/components/recurring_card.dart';

/// Impostazioni → Ricorrenti: le transazioni che si ripetono ogni mese.
/// Si creano con l'icona Ripeti nello step Data di Nuova transazione.
class RecurringScreen extends StatefulWidget {
  const RecurringScreen({super.key});

  @override
  State<RecurringScreen> createState() => _RecurringScreenState();
}

class _RecurringScreenState extends State<RecurringScreen> {
  // Creati una volta sola: ricrearli nel build riaprirebbe le sottoscrizioni
  // realtime a ogni setState.
  final Stream<List<Map<String, dynamic>>> _recurringStream =
      Db().getRecurringStream();
  final Stream<List<Map<String, dynamic>>> _categoriesStream =
      Db().getCategoriesStream();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        backgroundColor: colors.surface,
        scrolledUnderElevation: 0,
        toolbarHeight: 80,
        leading: IconButton(
          padding: const EdgeInsets.only(left: 20),
          onPressed: () => Navigator.pop(context),
          icon: Text(
            String.fromCharCode(Icons.arrow_back_rounded.codePoint),
            style: TextStyle(
                fontFamily: Icons.arrow_back_rounded.fontFamily,
                fontSize: 30,
                fontWeight: FontWeight.w800,
                color: colors.onSurface),
          ),
        ),
      ),
      body: StreamBuilder(
        stream: _recurringStream,
        builder: (context, recurringSnapshot) {
          return StreamBuilder(
            stream: _categoriesStream,
            builder: (context, categoriesSnapshot) {
              if (recurringSnapshot.hasError || categoriesSnapshot.hasError) {
                return Center(
                  child: Text("Errore nel caricamento",
                      style: TextStyle(color: colors.onSurface)),
                );
              }
              if (!recurringSnapshot.hasData || !categoriesSnapshot.hasData) {
                return Center(
                  child: CircularProgressIndicator(color: colors.onSurface),
                );
              }
              return _buildList(
                recurringSnapshot.data!.map(RecurringModel.fromMap).toList(),
                categoriesSnapshot.data!.map(CategoryModel.fromMap).toList(),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildList(
      List<RecurringModel> recurring, List<CategoryModel> categories) {
    final colors = Theme.of(context).colorScheme;
    final active = recurring.where((r) => !r.isFinished).toList();
    final finished = recurring.where((r) => r.isFinished).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
      children: [
        Text(
          "Ricorrenti",
          style: TextStyle(
              color: colors.onSurface,
              fontSize: 28,
              fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 20),
        if (recurring.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 30),
            child: Text(
              "Nessuna transazione ricorrente.\nPer crearne una, quando "
              "inserisci una transazione tocca l'icona Ripeti accanto alla data.",
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.onTertiary, fontSize: 15),
            ),
          ),
        ..._section("Attive", active, categories),
        ..._section("Terminate", finished, categories),
      ],
    );
  }

  List<Widget> _section(String title, List<RecurringModel> items,
      List<CategoryModel> categories) {
    if (items.isEmpty) return [];
    final colors = Theme.of(context).colorScheme;
    final cards = <Widget>[];
    for (final r in items) {
      final category =
          categories.where((c) => c.id == r.categoryId).firstOrNull;
      // Il database non lascia eliminare la categoria, ma lo stream delle
      // categorie può arrivare un attimo dopo quello delle ricorrenti.
      if (category == null) continue;
      cards.addAll([
        RecurringCard(recurring: r, category: category),
        const SizedBox(height: 12),
      ]);
    }
    return [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Text(title,
            style: TextStyle(
                color: colors.onSurface,
                fontSize: 16,
                fontWeight: FontWeight.w500)),
      ),
      const SizedBox(height: 12),
      ...cards,
      const SizedBox(height: 16),
    ];
  }
}
