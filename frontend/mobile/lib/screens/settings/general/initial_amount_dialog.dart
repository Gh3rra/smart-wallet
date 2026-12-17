import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mobile/common/services/db.dart';
import 'package:mobile/common/utils/utils.dart';
import 'package:mobile/common/widgets/custom_snack_bar.dart';

/// Modifica l'importo iniziale, che può anche essere negativo.
class InitialAmountDialog extends StatefulWidget {
  const InitialAmountDialog({super.key, required this.initialAmount});
  final double initialAmount;

  @override
  State<InitialAmountDialog> createState() => _InitialAmountDialogState();
}

class _InitialAmountDialogState extends State<InitialAmountDialog> {
  final formKey = GlobalKey<FormState>();
  // Senza il punto delle migliaia, che formatDoubleFromString
  // leggerebbe come virgola.
  late final controller = TextEditingController(
      text: NumberFormat("0.##", "it_IT").format(widget.initialAmount));
  bool isLoading = false;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!formKey.currentState!.validate()) return;
    setState(() => isLoading = true);
    try {
      await Db()
          .editInitialAmount(amount: formatDoubleFromString(controller.text));
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoading = false);
      showCustomSnackBar(
          context, "Non è stato possibile salvare l'importo iniziale");
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AlertDialog(
      backgroundColor: colors.secondary,
      title: Text("Importo iniziale",
          style: TextStyle(fontSize: 17, color: colors.onSurface)),
      content: Form(
        key: formKey,
        child: TextFormField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(
              signed: true, decimal: true),
          validator: (value) =>
              RegExp(r'^-?\d+([,.]\d{1,2})?$').hasMatch(value!)
                  ? null
                  : "Inserisci un importo",
          style: TextStyle(fontSize: 16, color: colors.onSurface),
          decoration: InputDecoration(
            prefixText: "€ ",
            prefixStyle: TextStyle(fontSize: 16, color: colors.onSurface),
            enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: colors.onTertiary)),
            focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(width: 2, color: colors.onSurface)),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: isLoading ? null : submit,
          child: isLoading
              ? CircularProgressIndicator(color: colors.onSurface)
              : Text("CONFERMA",
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: colors.onSurface)),
        ),
      ],
    );
  }
}
