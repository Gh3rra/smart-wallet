import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/common/utils/wallet_color.dart';

void main() {
  test("il colore casuale può essere uno qualsiasi della lista (B6)", () {
    // Con 5 colori e 500 estrazioni, la probabilità di non vederne uno
    // è sotto 1e-47: se manca, l'ultimo colore non viene mai scelto.
    final seen = {for (var i = 0; i < 500; i++) randomWalletColor()};
    expect(seen, walletColors.toSet());
  });
}
