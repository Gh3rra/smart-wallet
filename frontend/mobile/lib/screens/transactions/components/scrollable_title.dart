import 'package:flutter/material.dart';

class ScrollableTitle extends StatelessWidget {
  const ScrollableTitle(
      {super.key, required this.scrollController, required this.text});
  final ScrollController scrollController;
  final String text;

  @override
  Widget build(BuildContext context) {
    return SliverAppBar(
      scrolledUnderElevation: 0,
      expandedHeight: 120,
      backgroundColor: Theme.of(context).colorScheme.surface,
      snap: false,
      floating: false,
      pinned: true,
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
      // Chiudendo la barra il titolo si sposta a destra, per non finire sotto
      // la freccia. Lo spazio si ricalcola a ogni scorrimento: uno
      // scorrimento veloce salta i primi 50 punti in pochi fotogrammi.
      flexibleSpace: ListenableBuilder(
        listenable: scrollController,
        builder: (context, _) => FlexibleSpaceBar(
          collapseMode: CollapseMode.none,
          expandedTitleScale: 1.3,
          titlePadding: EdgeInsets.only(
              bottom: 16, left: 20 + scrollController.offset.clamp(0, 50)),
          title: Text(
            text,
            style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface,
                fontSize: 20,
                fontWeight: FontWeight.w500),
          ),
        ),
      ),
    );
  }
}
