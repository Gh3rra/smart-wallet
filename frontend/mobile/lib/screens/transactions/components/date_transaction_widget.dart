import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mobile/common/utils/utils.dart';

class DateTransactionWidget extends StatelessWidget {
  const DateTransactionWidget(
      {super.key, required this.date, required this.totalAmount});
  final String date;
  final double totalAmount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            date,
            style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface,
                fontSize: 16,
                fontWeight: FontWeight.w500),
          ),
          Text(
            "${totalAmount > 0 ? "+" : ""}${formatDoubleToString(totalAmount)} €",
            style:  TextStyle(
                color: Theme.of(context)
                                                            .colorScheme
                                                            .onTertiary, fontSize: 16, fontWeight: FontWeight.w500),
          )
        ],
      ),
    );
  }
}
