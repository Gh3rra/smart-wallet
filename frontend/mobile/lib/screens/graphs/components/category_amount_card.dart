import 'package:flutter/material.dart';
import 'package:mobile/common/utils/utils.dart';
import 'package:mobile/common/widgets/category_icon.dart';
import 'package:mobile/screens/graphs/components/graphs_data.dart';

/// Card di una categoria nella pagina Grafici:
/// icona, nome, numero di transazioni, importo con segno e percentuale.
class CategoryAmountCard extends StatelessWidget {
  const CategoryAmountCard({
    super.key,
    required this.item,
    required this.type,
    this.onTap,
  });

  final CategoryAmountModel item;
  final Type type;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final accent = type == Type.uscita ? colors.onSecondary : colors.onPrimary;

    return Material(
      color: colors.secondary,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
          child: Row(
            children: [
              CategoryIcon(
                category: item.category,
                type: type,
                size: 26,
                margin: const EdgeInsets.only(right: 16),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.category.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: colors.onSurface,
                          fontSize: 16,
                          fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      transactionsCountLabel(item.count),
                      style: TextStyle(color: colors.onTertiary, fontSize: 14),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    "${amountSign(type)}${formatIntegerAmount(item.amount)} €",
                    style: TextStyle(
                        color: accent,
                        fontSize: 16,
                        fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    formatPercentage(item.percentage),
                    style: TextStyle(color: colors.onTertiary, fontSize: 14),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
