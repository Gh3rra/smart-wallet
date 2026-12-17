import 'package:flutter/material.dart';
import 'package:mobile/common/utils/utils.dart';
import 'package:mobile/model/category_model.dart';
import 'package:mobile/screens/graphs/components/category_amount_card.dart';
import 'package:mobile/screens/graphs/components/graphs_data.dart';

/// Lista delle categorie del periodo, già ordinata per importo decrescente.
class CategoriesAmountList extends StatelessWidget {
  const CategoriesAmountList({
    super.key,
    required this.items,
    required this.type,
    this.onCategoryTap,
  });

  final List<CategoryAmountModel> items;
  final Type type;
  final ValueChanged<CategoryModel>? onCategoryTap;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 30),
        child: Text(
          "Nessuna transazione in questo periodo.",
          textAlign: TextAlign.center,
          style: TextStyle(
              color: Theme.of(context).colorScheme.onTertiary, fontSize: 15),
        ),
      );
    }
    return Column(
      children: [
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: CategoryAmountCard(
              key: ValueKey("category-${item.category.id}"),
              item: item,
              type: type,
              onTap: onCategoryTap == null
                  ? null
                  : () => onCategoryTap!(item.category),
            ),
          ),
      ],
    );
  }
}
