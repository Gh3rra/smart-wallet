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
| Periodo | `1 m` = mese corrente · `1 a` = anno corrente | 1 m |
| Gruppo selezionato | nessuno, oppure l'indice di una barra | nessuno |

### Periodo e gruppi (le barre)

| Periodo | Intervallo | Gruppi | Etichette |
|---|---|---|---|
| `1 m` | dal 1° all'ultimo giorno del **mese corrente** | blocchi fissi di 7 giorni a partire dal giorno 1, **non** settimane di calendario: 1–7, 8–14, 15–21, 22–28, 29–fine mese (l'ultimo esiste solo se il mese ha più di 28 giorni) | `1-7`, `8-14`, `15-21`, `22-28`, `29-31` / `29-30` / `29-29` |
| `1 a` | 1 gennaio – 31 dicembre dell'**anno corrente** | 12 mesi | iniziali: `G F M A M G L A S O N D` |

Il valore di un gruppo è la somma degli `amount` delle transazioni del tipo scelto con data nel gruppo. Gli importi sono sempre positivi: il segno dipende dal tipo.

### Intestazione

- Riga 1: `"<etichetta> · <periodo>"`. L'etichetta usa il colore del testo (`onSurface`), mentre `· <periodo>` è grigia (`onTertiary`).
  - Etichetta: **"Hai speso"** per le Spese. Per le Entrate l'app attuale scrive ancora "Hai speso" (bug G2): usare **"Hai guadagnato"** (da confermare).
  - Periodo senza selezione: `Dicembre 2026` (mese in italiano con l'iniziale maiuscola) per `1 m`, `2026` per `1 a`.
  - Periodo con una barra selezionata: l'etichetta del gruppo, es. `8-14`. Per `1 a` presumibilmente il nome del mese (da verificare).
- Riga 2: totale del periodo (o del gruppo selezionato), **arrotondato all'intero**, con il punto delle migliaia: `22.756 €`. Grassetto, circa 28 sp.

### Grafico a barre

- Barre verticali con gli **angoli superiori arrotondati**, una per gruppo, larghezza uniforme. Colore: rosso `onSecondary` per le Spese, blu `onPrimary` per le Entrate. Un gruppo a zero non ha barra; un valore piccolo mostra un piccolo segmento.
- Asse Y **solo a destra**, con tre valori interi: `0`, `max/2`, `max`, dove `max` è il valore del gruppo più alto, quindi la barra più alta tocca sempre la linea in cima.
- Due linee orizzontali **tratteggiate** a `max` e `max/2`; nessuna linea a 0. Nessuna griglia verticale e nessun asse a sinistra.
- **Tap su una barra:** seleziona quel gruppo. La barra selezionata resta colorata e le altre diventano grigie (`tertiary`). Intestazione, totale e lista delle categorie si aggiornano solo su quel gruppo.

### Scelta del periodo `1 m | 1 a`

Controllo segmentato su tutta la larghezza: contenitore scuro (`secondary`) con il bordo arrotondato a pillola, e segmento selezionato grigio chiaro (circa `onTertiaryFixed` `#6B6B6B`). Testo bianco.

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

- **Titolo:** nome della categoria, maiuscolo e in grassetto (circa 26 sp), sotto la freccia indietro.
- **Sottotitolo:** totale della categoria nel periodo **con i decimali** (`formatDoubleToString`: al massimo 2 decimali, senza zeri finali), poi ` · ` e il periodo in grigio (`2026` o `Dicembre 2026`).
- **Pulsante di ordinamento:** cerchio grigio scuro (`tertiary`) con l'icona `Icons.sort`. Apre un menu a comparsa (sfondo `surfaceContainer`) con **"Per data"** e **"Per importo"**. Predefinito: Per data.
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

- Nell'app attuale la categoria **DEBITO è di tipo entrata** (compare in blu tra le Entrate), mentre **CREDITO è di tipo uscita**. In [initial_categories.dart](../frontend/mobile/lib/common/utils/initial_categories.dart) invece sono tutte e due uscite: va verificato sul DB come sono le categorie iniziali, e il trigger che le crea.
- I grafici mostrano anche le categorie CREDITO e DEBITO, come categorie normali.

## 5. Da verificare nell'app

1. Si può passare a mesi o anni precedenti (es. scorrendo il grafico di lato)? L'APK contiene `graphs_carousel.dart`, che fa pensare di sì.
2. Un secondo tap sulla barra selezionata la deseleziona? Cambiando Spese/Entrate o `1 m`/`1 a` la selezione si azzera?
3. Con una barra selezionata, il dettaglio della categoria mostra solo quel gruppo o tutto il periodo?
4. Nel dettaglio, il tap su una transazione apre `TransactionDetailScreen`?
5. Come appare tutto con il tema chiaro?

## 6. Note per l'implementazione

Struttura dei file, ripresa dall'APK:

```
lib/screens/graphs/
├── graphs_screen.dart                 pagina + stato (tipo, periodo, gruppo selezionato)
├── category_transactions_screen.dart  dettaglio della categoria (sezione 2)
└── components/
    ├── graphs.dart / graphs_carousel.dart     grafico a barre (fl_chart BarChart)
    ├── amount_model.dart                      base: etichetta + importo di un gruppo
    ├── week_amount_model.dart                 gruppi di 7 giorni del mese
    ├── month_amount_model.dart                mesi dell'anno
    ├── year_amount_model.dart                 (probabilmente per anni precedenti o confronti)
    ├── category_amount_model.dart             categoria + somma + conteggio + percentuale
    ├── category_amount_card.dart              card della categoria
    └── categories_amount_list.dart            lista ordinata delle card
```

- **Dati:** riusare lo schema esistente: stream `Db().getTransactions()` + `Db().getCategoriesStream()` → `TransactionModel`. Tutto il calcolo avviene nel client, senza nuove RPC.
- **Calcolo separato dalla UI:** una funzione pura, per esempio `aggregate(transactions, type, period, now, selectedBucket)`, che restituisce i gruppi, il totale e le categorie ordinate. Così si può testare con unit test, anche su febbraio e sugli anni bisestili.
- **Evitare i bug del vecchio codice:** ricalcolare quando cambiano i dati (B3: niente calcolo solo in `initState`) e prendere i colori dal tema (B5: niente `Colors.white`).
- **Formati:** `initializeDateFormatting('it_IT')`; i mesi con `DateFormat('MMMM yyyy', 'it_IT')` più l'iniziale maiuscola; importi interi con `NumberFormat('#,###', 'it_IT')`, importi con decimali con `formatDoubleToString`.
- Colori nel tema scuro, per riferimento: sfondo `#000000`, card `#2A2A2A`, pill selezionata `#1A2330`, barre non selezionate `#373639`, testo secondario `#909092`, rosso `#FF6161`, blu `#6197FF`.
