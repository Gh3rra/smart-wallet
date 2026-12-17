# Specifica: pagina Grafici e dettaglio categoria

Ricostruita dagli screenshot dell'app attuale (17/12/2026, tema scuro) e dai file trovati nell'APK ([ANALISI_APK.md](ANALISI_APK.md)). Sostituisce per intero i vecchi grafici a linee di questo repository (`date_graphs.dart`).

Gli screenshot non sono nel repository perché contengono dati personali. Gli importi qui sotto sono **esempi inventati**.

## 1. Pagina "Grafici" (tab centrale della bottom bar)

### Struttura dall'alto in basso

```
Grafici                                   ← titolo della pagina
[ Spese ]  Entrate                        ← scelta del tipo (pill)
Hai speso · Dicembre 2026                 ← etichetta · periodo
1.234 €                                   ← totale del periodo
┌──────────────────────────────── 900    ← linea tratteggiata = massimo
│      ██                                 
│ ██   ██                                 
├──────────────────────────────── 450    ← linea tratteggiata = metà
│ ██   ██   ▁                             
└──────────────────────────────── 0      
  1-7  8-14 15-21 22-28 29-31             ← etichette dei gruppi
(    1 m    |    1 a    )                 ← scelta del periodo
┌────────────────────────────────────┐
│ (icona) TECNOLOGIA        -500 €   │    ← una card per categoria,
│         5 transazioni        40%   │      in ordine di importo decrescente
└────────────────────────────────────┘
…
```

### Stato della pagina

| Stato | Valori | Predefinito |
|---|---|---|
| Tipo | `Spese` (= `Type.uscita`) · `Entrate` (= `Type.entrata`) | Spese |
| Periodo | `1 m` = un mese · `1 a` = un anno | 1 m |
| Mese / anno visualizzato | cambia con lo **swipe** orizzontale sul grafico | mese / anno corrente |
| Gruppo selezionato | nessuno, oppure l'indice di una barra | nessuno |

### Periodo e gruppi (le barre)

| Periodo | Intervallo | Gruppi | Etichette |
|---|---|---|---|
| `1 m` | dal 1° all'ultimo giorno del **mese visualizzato** | blocchi fissi di 7 giorni a partire dal giorno 1, **non** settimane di calendario: 1–7, 8–14, 15–21, 22–28, 29–fine mese (l'ultimo esiste solo se il mese ha più di 28 giorni) | `1-7`, `8-14`, `15-21`, `22-28`, `29-31` / `29-30` / `29-29` |
| `1 a` | 1 gennaio – 31 dicembre dell'**anno visualizzato** | 12 mesi | iniziali: `G F M A M G L A S O N D` |

Il valore di un gruppo è la somma degli `amount` delle transazioni del tipo scelto con data nel gruppo. Gli importi sono sempre positivi: il segno dipende dal tipo.

### Navigazione tra mesi e anni (swipe)

Confermato: con uno **swipe orizzontale sul grafico** si passa al mese precedente o successivo (`1 m`) oppure all'anno precedente o successivo (`1 a`). All'apertura si parte dal mese o dall'anno corrente. Intestazione, totale e lista delle categorie seguono il periodo visualizzato.

Comportamento proposto dove gli screenshot non dicono nulla (da confermare):
- Si va indietro fino al mese o all'anno della transazione più vecchia, e avanti fino a quello corrente, senza periodi futuri.
- Lo swipe azzera la barra selezionata.
- Swipe verso sinistra = periodo successivo, come in un carosello di pagine.

### Intestazione

- Riga 1: `"<etichetta> · <periodo>"`. L'etichetta usa il colore del testo (`onSurface`), mentre `· <periodo>` è grigia (`onTertiary`).
  - Etichetta: **"Hai speso"** per le Spese. Per le Entrate l'app attuale scrive ancora "Hai speso" (bug G2): usare **"Hai guadagnato"** (da confermare).
  - Periodo senza selezione: `Dicembre 2026` (mese in italiano con l'iniziale maiuscola) per `1 m`, `2026` per `1 a`.
  - Periodo con una barra selezionata: l'etichetta del gruppo, es. `8-14`. Per `1 a` presumibilmente il nome del mese (da verificare).
- Riga 2: totale del periodo (o del gruppo selezionato), **arrotondato all'intero**, con il punto delle migliaia: `22.756 €`. Grassetto, circa 28 sp.

### Grafico a barre

- Barre verticali con gli **angoli superiori arrotondati**, una per gruppo, larghezza uniforme. Colore: rosso `onSecondary` per le Spese, blu `onPrimary` per le Entrate. Un gruppo a zero non ha barra; un valore piccolo mostra un piccolo segmento.
- Asse Y **solo a destra**, con tre valori interi e il punto delle migliaia (`2.061`, `1.030`, `0`): `0`, `max/2`, `max`, dove `max` è il valore del gruppo più alto, quindi la barra più alta tocca sempre la linea in cima.
- Due linee orizzontali **tratteggiate** a `max` e `max/2`; nessuna linea a 0. Nessuna griglia verticale e nessun asse a sinistra.
- **Tap su una barra:** seleziona quel gruppo. La barra selezionata resta colorata e le altre diventano grigie (`onSurface` al 20%: `tertiary` nel tema chiaro quasi spariva). Intestazione, totale e lista delle categorie si aggiornano solo su quel gruppo.
- **Secondo tap sulla barra selezionata:** la deseleziona e si torna all'intero periodo (confermato).

### Scelta del periodo `1 m | 1 a`

Controllo segmentato su tutta la larghezza: contenitore scuro (`secondary`) con il bordo arrotondato a pillola, e segmento selezionato grigio chiaro (circa `onTertiaryFixed` `#6B6B6B`). Testo del segmento selezionato bianco in tutti e due i temi, perché lo sfondo è lo stesso grigio; l'altro segmento usa `onSurface`.

### Lista delle categorie

Si costruisce dalle transazioni del tipo e del periodo scelti (o del gruppo selezionato), raggruppate per categoria e **ordinate per importo decrescente**. Ogni card contiene:

| Elemento | Formato |
|---|---|
| Icona | cerchio pieno (rosso per le Spese, blu per le Entrate) con l'icona della categoria in bianco |
| Nome | nome della categoria in maiuscolo |
| Sotto il nome | `N transazioni` in grigio. Usare il singolare **"1 transazione"** (l'app attuale scrive "1 transazioni", bug G3). |
| Importo | `-500 €` in rosso per le Spese, `+500 €` in blu per le Entrate; arrotondato all'intero, con il punto delle migliaia |
| Percentuale | quota della categoria sul totale del periodo, arrotondata all'intero: `40%`; se è maggiore di 0 ma minore di 1 → `<1%` |

Stile della card: sfondo `secondary`, raggio circa 16–20, spaziatura generosa, distanza tra le card circa 16. **Tap sulla card** → dettaglio della categoria (sezione 2).

### Barra di navigazione

Invariata rispetto al repository: Home, Grafici (icona blu quando è attiva) e Impostazioni, su sfondo `secondary`.

## 2. Dettaglio categoria (`category_transactions_screen.dart`)

```
←
SALUTE                                    ← nome della categoria (grassetto, grande)
1.234,56 € · 2026                (≡)      ← totale con 2 decimali · periodo, pulsante di ordinamento
09 Dicembre 2026            -12,50 €      ← (Per data) intestazione del giorno con il totale
┌──────────────────────────────────┐
│ (icona) Titolo transazio…  -12,50 € │
│         09/12/2026                  │
└──────────────────────────────────┘
```

- **Periodo:** lo stesso della pagina Grafici al momento del tap: il mese o l'anno visualizzato, oppure **solo il gruppo selezionato** se c'è una barra selezionata (confermato).
- **Titolo:** nome della categoria, maiuscolo e in grassetto (circa 26 sp), sotto la freccia indietro.
- **Sottotitolo:** totale della categoria nel periodo **con i decimali** (`formatDoubleToString`: al massimo 2 decimali, senza zeri finali), poi ` · ` e il periodo in grigio (`2026` o `Dicembre 2026`). Con un gruppo selezionato il formato non si vede negli screenshot. Proposta: `8-14 Dicembre 2026` per un blocco di giorni, `Maggio 2026` per un mese.
- **Pulsante di ordinamento:** cerchio grigio scuro (`tertiary`) con l'icona `Icons.sort`. Apre un menu a comparsa (sfondo `surfaceContainer`) con **"Per data"** e **"Per importo"**. Predefinito: Per data. La voce attiva ha la spunta (`CheckedPopupMenuItem`): gli screenshot dell'app attuale non lo mostrano, l'ha aggiunta la correzione O3 del collaudo.
- **Per data:** transazioni raggruppate per giorno, dal più recente. Intestazione `dd MMMM yyyy` in italiano con il mese maiuscolo (`09 Dicembre 2026`) e il totale del giorno in grigio a destra (`-12,50 €`). Le transazioni dello stesso giorno stanno **in un'unica card**, su più righe, come in `transactions_generator.dart`.
- **Per importo:** lista piatta, **senza intestazioni dei giorni**, una card per transazione, dall'importo più alto al più basso.
- **Riga della transazione:** icona della categoria nel cerchio colorato, titolo su una riga con i puntini se troppo lungo, data `dd/MM/yyyy` in grigio sotto, importo con il segno e il colore del tipo a destra (`-12,50 €`).

## 3. Bug dell'app attuale da NON replicare

| # | Bug | Evidenza |
|---|---|---|
| G1 | **Card della categoria duplicata:** la 5ª card ripete la 4ª | Visto sia nella vista mensile sia con una barra selezionata. La somma delle card senza il duplicato coincide con il totale, e il duplicato porterebbe le percentuali oltre il 100%. |
| G2 | "Hai speso" anche nella tab Entrate | Vista annuale delle entrate |
| G3 | "1 transazioni" al singolare | Più card |

## 4. Osservazioni sui dati

- Nell'app attuale la categoria **DEBITO è di tipo entrata** (compare in blu tra le Entrate), mentre **CREDITO è di tipo uscita**. ✅ Verificato sul database: le crea così il trigger della registrazione (`handle_new_user`, vedi [BACKEND_SUPABASE.md](BACKEND_SUPABASE.md)). [initial_categories.dart](../frontend/mobile/lib/common/utils/initial_categories.dart), che le mette tutte e due tra le uscite, è superato e non è usato.
- I grafici mostrano anche le categorie CREDITO e DEBITO, come categorie normali.

## 5. Domande sul comportamento

Confermato dall'utente (17/12/2026):
- ✅ Swipe orizzontale per passare tra mesi e anni
- ✅ Un secondo tap sulla barra selezionata la deseleziona
- ✅ Con una barra selezionata, il dettaglio della categoria mostra solo quel periodo

Ancora aperte. L'implementazione segue la proposta tra parentesi, da confermare provando l'app:
1. Fin dove arriva lo swipe? (dalla prima transazione al periodo corrente)
2. Cambiando Spese/Entrate o `1 m`/`1 a`, oppure con uno swipe, la selezione si azzera? (sì)
3. Passando da `1 a` a `1 m` si apre il mese corrente o un mese dell'anno visualizzato? (il mese corrente)
4. Nel dettaglio, il tap su una transazione apre `TransactionDetailScreen`? (sì, come nel resto dell'app)
5. Come appare tutto con il tema chiaro? (stessi ruoli del tema, come in ARCHITETTURA.md)

## 6. Implementazione (branch `feat/grafici`)

Struttura dei file. I nomi `graphs_screen`, `category_transactions_screen`, `graphs_carousel`, `graphs`, `category_amount_card` e `categories_amount_list` sono gli stessi dell'APK. I modelli dei gruppi (`amount_model`, `week_/month_/year_amount_model`, `category_amount_model`) sono invece riuniti in un solo file di logica pura:

```
lib/screens/graphs/
├── graphs_screen.dart                 GraphsScreen (stream Supabase) + GraphsView (stato: tipo, periodo, pagina, barra selezionata)
├── category_transactions_screen.dart  dettaglio della categoria (sezione 2)
└── components/
    ├── graphs_data.dart               logica pura, senza widget: gruppi, totali, categorie, ordinamenti, formati
    ├── graphs_carousel.dart           PageView invertito: pagina 0 = periodo corrente, swipe a destra = periodo precedente
    ├── graphs.dart                    grafico a barre disegnato a mano (senza fl_chart), asse Y a destra, linee tratteggiate
    ├── category_amount_card.dart      card della categoria
    └── categories_amount_list.dart    lista delle card, o il messaggio "Nessuna transazione in questo periodo."
```

Come funziona:
- **Dati:** `GraphsScreen` apre una sola volta `Db().getTransactions()` e `Db().getCategoriesStream()`, fa la join con `joinTransactionsWithCategories` (che scarta le transazioni con una categoria inesistente) e passa la lista a `GraphsView`. Tutti i calcoli avvengono nel client, senza nuove RPC. A ogni nuovo evento dello stream la pagina si ricalcola, quindi B3 non si ripresenta.
- **Gruppi:** `buildPage(transactions, type, period, now, periodsAgo)` restituisce una `GraphPage` con i gruppi `[start, end)` e le etichette (`label`, `headerLabel`, `detailLabel`). Le date vengono confrontate per giorno (`dateOnly`), quindi una data salvata a mezzanotte UTC resta nel giorno scritto.
- **Pagine dello swipe:** `periodsCount` conta i periodi dalla transazione più vecchia, di qualsiasi tipo, al periodo corrente (minimo 1).
- **Categorie:** `categoryAmounts(transactions, type, from, to)` raggruppa per `category.id`, quindi senza duplicati (G1), e ordina per importo decrescente; a parità di importo, per nome.
- **Dettaglio:** riceve `from`/`to` e l'etichetta del periodo: l'intera pagina, oppure il solo gruppo selezionato. Apre i propri stream e mostra le transazioni con il `TransactionCard` esistente, quindi il tap apre `TransactionDetailScreen`.
- **Formati:** i nomi dei mesi sono in una costante (`monthNames`), quindi non serve `initializeDateFormatting`; importi interi con `NumberFormat('#,##0', 'it_IT')`, importi con decimali con `formatDoubleToString`.
- **Colori:** solo dal tema (B5). Barre colorate con `onPrimary`/`onSecondary` e, quando sono grigie, con `onSurface` al 20%; pill selezionata `surfaceContainer`; card `secondary`; testo secondario `onTertiary`.
- **Modello:** `TransactionModel.fromMap` converte `amount` con `(num).toDouble()`, perché Supabase restituisce un `int` per gli importi interi (per esempio 352).
- **Test:** `test/graphs_data_test.dart` (logica: febbraio, anni bisestili, passaggio d'anno, percentuali, formati, join) e `test/graphs_view_test.dart` (widget: tap e secondo tap, barra vuota, Entrate, `1 a`, swipe, periodo passato al dettaglio, spunta del menu di ordinamento).
- `fl_chart` e `carousel_slider` non sono più usati dai grafici, ma restano nel `pubspec.yaml`.

Colori del tema scuro, per riferimento: sfondo `#000000`, card `#2A2A2A`, pill selezionata `#1A2330`, barre non selezionate `#373639`, testo secondario `#909092`, rosso `#FF6161`, blu `#6197FF`.
