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
    return Container(
      height: 35,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: TextFormField(
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
        decoration: InputDecoration(
            contentPadding: const EdgeInsets.all(0),
            hintText: "Cerca",
            fillColor: Theme.of(context).colorScheme.tertiary,
            filled: true,
            hintStyle:
                TextStyle(color: Theme.of(context).colorScheme.onTertiary),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(20),
                borderSide: BorderSide.none),
            prefixIcon: Icon(
              Icons.search_rounded,
              color: Theme.of(context).colorScheme.onTertiary,
            )),
      ),
    );
  }
}
