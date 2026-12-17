import 'package:flutter/material.dart';

/// Campo "Cerca" sopra la lista delle transazioni. Il testo lo tiene chi lo
/// usa, nel [controller], e il filtro lo fa la schermata.
class SearchBarWidget extends StatelessWidget {
  const SearchBarWidget(
      {super.key, required this.controller, required this.onChanged});
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
        borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none);
    return Container(
      height: 35,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: TextFormField(
        controller: controller,
        onChanged: onChanged,
        // Chiudere la tastiera con Indietro lascia il campo attivo, e tornando
        // dal dettaglio di una transazione la tastiera si riaprirebbe.
        onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
        textInputAction: TextInputAction.search,
        style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
        decoration: InputDecoration(
            contentPadding: const EdgeInsets.all(0),
            hintText: "Cerca",
            fillColor: Theme.of(context).colorScheme.tertiary,
            filled: true,
            hintStyle:
                TextStyle(color: Theme.of(context).colorScheme.onTertiary),
            border: border,
            // Il tema chiaro ha un bordo sottolineato per il focus.
            focusedBorder: border,
            prefixIcon: Icon(
              Icons.search_rounded,
              color: Theme.of(context).colorScheme.onTertiary,
            )),
      ),
    );
  }
}
