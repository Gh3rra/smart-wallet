import 'package:flutter/material.dart';
import 'package:mobile/common/services/db.dart';
import 'package:mobile/screens/transactions/transactions_screen.dart';

/// Lista delle transazioni di CREDITO e DEBITO.
class CreditTransactionsScreen extends StatefulWidget {
  const CreditTransactionsScreen({super.key});

  @override
  State<CreditTransactionsScreen> createState() =>
      _CreditTransactionsScreenState();
}

class _CreditTransactionsScreenState extends State<CreditTransactionsScreen> {
  // Lo stream arriva dopo aver letto gli id di CREDITO e DEBITO.
  final streamFuture = Db().getRecentDebitsAndCreditsStream();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: streamFuture,
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Scaffold();
        return TransactionsScreen(
          title: "Crediti e Debiti",
          transactionsStream: snapshot.data!,
        );
      },
    );
  }
}
