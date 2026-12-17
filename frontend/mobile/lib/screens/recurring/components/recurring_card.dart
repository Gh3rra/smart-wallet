import 'package:flutter/material.dart';
import 'package:mobile/common/services/db.dart';
import 'package:mobile/common/utils/utils.dart';
import 'package:mobile/common/widgets/category_icon.dart';
import 'package:mobile/model/category_model.dart';
import 'package:mobile/model/recurring_model.dart';
import 'package:mobile/theme/theme_manager.dart';
import 'package:provider/provider.dart';

/// Una ricorrente nell'elenco. Il tocco apre Interrompi / Elimina.
class RecurringCard extends StatelessWidget {
  const RecurringCard(
      {super.key, required this.recurring, required this.category});

  final RecurringModel recurring;
  final CategoryModel category;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final income = recurring.type == Type.entrata;
    return Material(
      color: colors.secondary,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => _showActions(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 18),
          child: Row(
            children: [
              CategoryIcon(
                category: category,
                type: recurring.type,
                size: 25,
                margin: const EdgeInsets.only(right: 15),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            Provider.of<ThemeManager>(context).capsLock
                                ? recurring.title.toUpperCase()
                                : recurring.title,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontWeight: FontWeight.w500,
                                fontSize: 15,
                                color: colors.onSurface),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          "${income ? "+" : "-"}${formatDoubleToString(recurring.amount)} €",
                          style: TextStyle(
                              fontWeight: FontWeight.w500,
                              fontSize: 15,
                              color: income
                                  ? colors.onPrimary
                                  : colors.onSecondary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      recurring.description,
                      style: TextStyle(
                          fontWeight: FontWeight.w500,
                          fontSize: 13,
                          color: colors.onTertiary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showActions(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    const deleteText = "Elimina: le transazioni già aggiunte restano, "
        "ma non saranno più collegate alla ricorrente.";
    Widget action(String text, Color color, VoidCallback onPressed) =>
        TextButton(
          onPressed: onPressed,
          child: Text(text,
              style: TextStyle(
                  fontSize: 17, fontWeight: FontWeight.w500, color: color)),
        );

    return showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: colors.tertiary,
        title: Text(recurring.title),
        content: Text(recurring.isFinished
            ? deleteText
            : "Interrompi: non verranno aggiunte altre transazioni, quelle "
                "già aggiunte restano collegate.\n\n$deleteText"),
        actions: [
          action("Annulla", colors.onSurface,
              () => Navigator.pop(dialogContext)),
          if (!recurring.isFinished)
            action("Interrompi", colors.onSurface, () {
              Navigator.pop(dialogContext);
              Db().stopRecurring(recurring);
            }),
          action("Elimina", colors.onSecondary, () {
            Navigator.pop(dialogContext);
            Db().deleteRecurring(id: recurring.id);
          }),
        ],
      ),
    );
  }
}
