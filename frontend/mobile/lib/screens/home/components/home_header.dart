// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:flutter/material.dart';
import 'package:mobile/common/services/db.dart';
import 'package:mobile/common/widgets/custom_snack_bar.dart';
import 'package:mobile/model/user_model.dart';
import 'package:mobile/common/utils/utils.dart';
import 'package:mobile/screens/transactions/components/add_transaction_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class HomeHeader extends StatefulWidget {
  const HomeHeader({
    super.key,
    required this.user,
  });
  final UserModel user;

  @override
  State<HomeHeader> createState() => _HomeHeaderState();
}

class _HomeHeaderState extends State<HomeHeader> {
  Future<void> alignInitialAmount(double difference) async {
    final initialAmount = widget.user.initialAmount;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => _AlignDialog(
          from: initialAmount, to: initialAmount - difference),
    );
    if (confirmed != true) return;
    try {
      await Db().alignInitialAmount();
    } catch (e) {
      if (!mounted) return;
      showCustomSnackBar(
          context, "Non è stato possibile annullare la differenza");
    }
  }

  @override
  Widget build(BuildContext context) {
    double difference = widget.user.totalBalance.toDouble() -
        widget.user.totalWallet.toDouble();
    return Container(
      padding: const EdgeInsets.only(top: 60, bottom: 50, left: 40, right: 40),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.secondary,
        boxShadow: [
          BoxShadow(
              color: Theme.of(context).colorScheme.shadow,
              blurRadius: 30,
              spreadRadius: -8),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "€ ${formatDoubleToString(widget.user.totalBalance.toDouble())}",
                style: TextStyle(
                    fontSize: 35,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurface),
              ),
              ElevatedButton(
                  style: ButtonStyle(
                      backgroundColor: WidgetStatePropertyAll(
                          Theme.of(context).colorScheme.surfaceContainer),
                      elevation: const WidgetStatePropertyAll(0),
                      padding: const WidgetStatePropertyAll(
                          EdgeInsets.symmetric(horizontal: 2, vertical: 2)),
                      shape: const WidgetStatePropertyAll(CircleBorder())),
                  onPressed: () async {
                     Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const AddTransactionScreen(),
                        )); 

                  
                  },
                  child: Icon(
                    Icons.add_rounded,
                    size: 45,
                    color: Theme.of(context).colorScheme.onPrimary,
                  ))
            ],
          ),
          Text(
            "Bilancio totale",
            style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w500,
                color: Theme.of(context).colorScheme.onSurface),
          ),
          difference != 0
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(
                      height: 10,
                    ),
                    Text(
                      "Il totale dei portafogli è ${formatDoubleToString(widget.user.totalWallet.toDouble())}",
                      style: TextStyle(
                          fontSize: 13,
                          color: Theme.of(context).colorScheme.onSecondary),
                    ),
                    Text(
                        "La differenza è di ${formatDoubleToString(difference)}",
                        style: TextStyle(
                            fontSize: 13,
                            color: Theme.of(context).colorScheme.onSecondary)),
                    const SizedBox(height: 10),
                    TextButton(
                      style: TextButton.styleFrom(
                        backgroundColor:
                            Theme.of(context).colorScheme.surfaceContainer,
                        foregroundColor:
                            Theme.of(context).colorScheme.onPrimary,
                      ),
                      onPressed: () => alignInitialAmount(difference),
                      child: const Text("Annulla differenza"),
                    ),
                  ],
                )
              : const SizedBox()
        ],
      ),
    );
  }
}

class _AlignDialog extends StatelessWidget {
  const _AlignDialog({required this.from, required this.to});
  final double from;
  final double to;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final buttonStyle = TextStyle(
        fontSize: 18, fontWeight: FontWeight.w500, color: colors.onSurface);
    return AlertDialog(
      backgroundColor: colors.secondary,
      title: const Text("Annullare la differenza?", style: TextStyle(fontSize: 17)),
      content: Text(
        // \u00a0: spazio che non va a capo tra "€" e l'importo.
        "L'importo iniziale passerà da €\u00a0${formatDoubleToString(from)} "
        "a €\u00a0${formatDoubleToString(to)}, così il bilancio sarà uguale "
        "al totale dei portafogli.",
        style: TextStyle(fontSize: 15, color: colors.onSurface),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text("No", style: buttonStyle),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text("Sì", style: buttonStyle),
        ),
      ],
    );
  }
}
