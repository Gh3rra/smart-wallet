// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mobile/common/services/db.dart';
import 'package:mobile/common/utils/colors.dart';
import 'package:mobile/common/utils/utils.dart';
import 'package:mobile/common/widgets/category_icon.dart';
import 'package:mobile/common/widgets/my_button.dart';
import 'package:mobile/model/recurring_model.dart';
import 'package:mobile/model/transaction_model.dart';
import 'package:mobile/screens/recurring/recurring_screen.dart';
import 'package:mobile/screens/transactions/components/transaction_edit_widget.dart';
import 'package:mobile/theme/theme_manager.dart';
import 'package:provider/provider.dart';

class TransactionDetailScreen extends StatefulWidget {
  const TransactionDetailScreen({
    super.key,
    required this.transaction,
    this.fetchTransactions,
    required this.transactionStream,
  });
  final Stream<Map<String, dynamic>> transactionStream;

  final TransactionModel transaction;
  final Function()? fetchTransactions;

  @override
  State<TransactionDetailScreen> createState() =>
      _TransactionDetailScreenState();
}

class _TransactionDetailScreenState extends State<TransactionDetailScreen> {
  bool isLoadingDelete = false;
  delete({required TransactionModel transaction}) async {
    setState(() {
      isLoadingDelete = true;
    });
    await showDialog(
        barrierDismissible: !isLoadingDelete,
        context: context,
        builder: (dialogContext) => AlertDialog(
              backgroundColor: Theme.of(context).colorScheme.tertiary,
              title: const Text("Eliminare la transazione?"),
              actions: [
                TextButton(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    child: Text("No",
                        style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w500,
                            color: Theme.of(context).colorScheme.onSurface))),
                TextButton(
                    onPressed: () async {
                      Navigator.pop(dialogContext);
                      Navigator.pop(context);

                      await Db().deleteTransaction(
                        id: transaction.id,
                      );
                    },
                    child: Text("Si",
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          fontSize: 20,
                          color: Theme.of(context).colorScheme.onSurface,
                        ))),
              ],
            ));

    setState(() {
      isLoadingDelete = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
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
                  color: Theme.of(context).colorScheme.onSurface),
            )),
        backgroundColor: Theme.of(context).colorScheme.surface,
      ),
      body: StreamBuilder(
          stream: widget.transactionStream,
          builder: (context, transactionSnapshot) {
            if (transactionSnapshot.hasData) {
              return StreamBuilder(
                  stream: Db().getCategoriesStream(),
                  builder: (context, categoriesSnapshot) {
                    if (categoriesSnapshot.hasData) {
                      final categoriesList = categoriesSnapshot.data!;
                      final transactionMap = transactionSnapshot.data!;
                      final transactionTrue = TransactionModel.fromMap({
                        ...transactionMap,
                        "category": categoriesList.firstWhere(
                          (element) =>
                              element["id"] == transactionMap["category_id"],
                        )
                      });

                      return Container(
                        alignment: Alignment.topCenter,
                        width: double.maxFinite,
                        height: double.maxFinite,
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              //TITLE
                              Container(
                                padding: const EdgeInsets.only(left: 30),
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  "Dettagli",
                                  textAlign: TextAlign.start,
                                  style: TextStyle(
                                    color:
                                        Theme.of(context).colorScheme.onSurface,
                                    fontSize: 25,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              const SizedBox(
                                height: 50,
                              ),
                              //DETAILS CONTAINER
                              Container(
                                  margin: const EdgeInsets.symmetric(
                                      horizontal: 20, vertical: 20),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 15, vertical: 25),
                                  decoration: BoxDecoration(
                                    color:
                                        Theme.of(context).colorScheme.secondary,
                                    boxShadow: [
                                      BoxShadow(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .shadow,
                                          blurRadius: 30,
                                          spreadRadius: -8),
                                    ],
                                    borderRadius: BorderRadius.circular(40),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 15),
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            //NAME, AMOUNT AND DATE
                                            Flexible(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  transactionTrue.type ==
                                                          Type.entrata
                                                      ? Text(
                                                          "+${formatDoubleToString(transactionTrue.amount)} €",
                                                          style: TextStyle(
                                                              fontSize: 20,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w500,
                                                              color: Theme.of(
                                                                      context)
                                                                  .colorScheme
                                                                  .onPrimary),
                                                        )
                                                      : Text(
                                                          "-${formatDoubleToString(transactionTrue.amount)} €",
                                                          style: TextStyle(
                                                              fontSize: 20,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w500,
                                                              color: Theme.of(
                                                                      context)
                                                                  .colorScheme
                                                                  .onSecondary),
                                                        ),
                                                  const SizedBox(
                                                    height: 10,
                                                  ),
                                                  Text(
                                                    Provider.of<ThemeManager>(
                                                                    context)
                                                                .capsLock ==
                                                            true
                                                        ? transactionTrue.title
                                                            .toUpperCase()
                                                        : transactionTrue.title,
                                                    style: TextStyle(
                                                        fontSize: 16,
                                                        fontWeight:
                                                            FontWeight.w500,
                                                        color: Theme.of(context)
                                                            .colorScheme
                                                            .onSurface),
                                                  ),
                                                  const SizedBox(
                                                    height: 10,
                                                  ),
                                                  Text(
                                                    DateFormat("dd/MM/yyyy")
                                                        .format(transactionTrue
                                                            .date),
                                                    style: TextStyle(
                                                        fontSize: 16,
                                                        fontWeight:
                                                            FontWeight.w500,
                                                        color: Theme.of(context)
                                                            .colorScheme
                                                            .onTertiary),
                                                  )
                                                ],
                                              ),
                                            ),
                                            const SizedBox(
                                              width: 15,
                                            ),
                                            //ICON
                                            CategoryIcon(
                                                category:
                                                    transactionTrue.category,
                                                size: 40,
                                                type: transactionTrue.type)
                                          ],
                                        ),
                                      ),
                                      const SizedBox(
                                        height: 50,
                                      ),
                                      //CATEGORY
                                      Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 20, vertical: 15),
                                          decoration: BoxDecoration(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .tertiary,
                                              borderRadius:
                                                  const BorderRadius.all(
                                                      Radius.circular(15))),
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                "Categoria:",
                                                style: TextStyle(
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.w500,
                                                    color: Theme.of(context)
                                                        .colorScheme
                                                        .onSurface),
                                              ),
                                              Text(
                                                  transactionTrue.category.name,
                                                  style: TextStyle(
                                                      fontSize: 15,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: Theme.of(context)
                                                          .colorScheme
                                                          .onSurface))
                                            ],
                                          )),
                                      if (transactionTrue.recurringId != null)
                                        _RecurringRow(
                                            recurringId:
                                                transactionTrue.recurringId!),
                                      const SizedBox(
                                        height: 40,
                                      ),
                                      //BUTTON
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Flexible(
                                            child: MyButton(
                                                onPressed: () async {
                                                  await showDialog(
                                                      context: context,
                                                      builder: (context) =>
                                                          TransactionEditWidget(
                                                            transaction: transactionTrue,
                                                            fetchTransactions:
                                                                widget
                                                                    .fetchTransactions,
                                                          ));
                                                },
                                                color: Colors.white,
                                                fontSize: 15,
                                                fontWeight: FontWeight.w500,
                                                text: "Modifica",
                                                backgroundColor: onSecondary,
                                                height: 40,
                                                radius: 20),
                                          ),
                                          const SizedBox(
                                            width: 10,
                                          ),
                                          Expanded(
                                            child: MyButton(
                                                onPressed: () {
                                                  isLoadingDelete == false
                                                      ? delete(
                                                          transaction: transactionTrue)
                                                      : null;
                                                },
                                                fontSize: 15,
                                                fontWeight: FontWeight.w500,
                                                text: "Elimina",
                                                backgroundColor:
                                                    transactionTrue.type ==
                                                            Type.entrata
                                                        ? Theme.of(context)
                                                            .colorScheme
                                                            .onPrimary
                                                        : Theme.of(context)
                                                            .colorScheme
                                                            .onSecondary,
                                                color: Colors.white,
                                                height: 40,
                                                radius: 20),
                                          )
                                        ],
                                      ),
                                      const SizedBox(
                                        height: 10,
                                      ),
                                    ],
                                  )),
                            ],
                          ),
                        ),
                      );
                    }
                    return const SizedBox();
                  });
            }
            return const SizedBox();
          }),
    );
  }
}

/// Riga del dettaglio per le transazioni aggiunte da una ricorrente: il tocco
/// apre l'elenco delle ricorrenti.
class _RecurringRow extends StatefulWidget {
  const _RecurringRow({required this.recurringId});

  final int recurringId;

  @override
  State<_RecurringRow> createState() => _RecurringRowState();
}

class _RecurringRowState extends State<_RecurringRow> {
  late final Stream<Map<String, dynamic>?> _stream = Db()
      .getRecurringStream()
      .map((rows) =>
          rows.where((row) => row["id"] == widget.recurringId).firstOrNull);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return StreamBuilder(
      stream: _stream,
      builder: (context, snapshot) {
        // Se la ricorrente è stata eliminata, recurring_id torna NULL e questa
        // riga sparisce da sola.
        if (snapshot.data == null) return const SizedBox();
        final recurring = RecurringModel.fromMap(snapshot.data!);
        return Padding(
          padding: const EdgeInsets.only(top: 15),
          child: Material(
            color: colors.tertiary,
            borderRadius: BorderRadius.circular(15),
            child: InkWell(
              borderRadius: BorderRadius.circular(15),
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) => const RecurringScreen())),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                child: Row(
                  children: [
                    Icon(Icons.repeat_rounded, color: colors.onSurface),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("Transazione ricorrente",
                              style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                  color: colors.onSurface)),
                          Text(recurring.description,
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: colors.onTertiary)),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: colors.onSurface),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
