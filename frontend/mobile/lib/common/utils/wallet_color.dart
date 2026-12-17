import 'dart:math';

import 'package:flutter/material.dart';

List<Color> walletColors = [
  const Color(0xff6197FF),
  const Color(0xffFF6161),
  Colors.yellowAccent,
  Colors.deepOrange,
  Colors.purple,
];

/// Colore proposto per un nuovo portafoglio: uno qualsiasi della lista.
Color randomWalletColor() =>
    walletColors[Random().nextInt(walletColors.length)];
