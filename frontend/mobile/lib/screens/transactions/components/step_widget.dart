// ignore_for_file: use_build_context_synchronously

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:mobile/common/services/db.dart';
import 'package:mobile/common/services/notifications.dart';
import 'package:mobile/model/category_model.dart';
import 'package:mobile/model/recurring_model.dart';
import 'package:mobile/model/transaction_model.dart';
import 'package:mobile/model/wallet_model.dart';
import 'package:mobile/theme/theme_manager.dart';
import 'package:mobile/common/utils/utils.dart';
import 'package:mobile/common/widgets/my_button.dart';
import 'package:mobile/common/widgets/my_text_field.dart';
import 'package:provider/provider.dart';

class StepWidget extends StatefulWidget {
  const StepWidget({super.key});

  @override
  State<StepWidget> createState() => _StepWidgetState();
}

class _StepWidgetState extends State<StepWidget> {
  int step = 0;
  int stepReached = 0;
  double paddingTitle = 20;
  bool isLoading = false;
  bool isLoadingCategory = false;
  bool isLoadingWallet = false;
  bool amountError = false;
  bool titleError = false;
  bool categoryError = false;
  bool repeat = false;
  bool forever = false;
  Type? type;
  final TextEditingController amountController = TextEditingController();
  final TextEditingController titleController = TextEditingController();
  final TextEditingController monthsController =
      TextEditingController(text: "12");
  DateTime selectedDate = DateTime.now();
  CategoryModel? category;
  WalletModel? wallet;
  List<DropdownMenuItem> categoryList = [];
  List<DropdownMenuItem> walletList = [
    const DropdownMenuItem(
      value: null,
      child: Text("NON SPECIFICATO"),
    )
  ];
  FocusNode focusAmount = FocusNode();
  FocusNode focusTitle = FocusNode();

  @override
  void initState() {
    super.initState();
    setWalletList();
  }

  validateAmount() {
    if (amountController.text.isNotEmpty &&
        RegExp(r"^\d+([.,]{1}\d{1,2}){0,1}$").hasMatch(amountController.text)) {
      setState(() {
        amountError = false;
      });
      return true;
    }
    setState(() {
      amountError = true;
    });
    return false;
  }

  validateTitle() {
    if (titleController.text.isNotEmpty) {
      setState(() {
        titleError = false;
      });
      return true;
    }
    setState(() {
      titleError = true;
    });
    return false;
  }

  validateCategory() {
    if (category != null) {
      setState(() {
        categoryError = false;
      });
      return true;
    }
    setState(() {
      categoryError = true;
    });
    return false;
  }

  /// null vuol dire senza fine.
  int? get months => forever ? null : int.tryParse(monthsController.text);

  bool get monthsValid => !repeat || forever || (months ?? 0) > 0;

  pickDate() async {
    final colors = Theme.of(context).colorScheme;
    DateTime? tempDate = await showDatePicker(
        initialDate: selectedDate,
        context: context,
        initialEntryMode: DatePickerEntryMode.calendar,
        keyboardType: TextInputType.datetime,
        builder: (context, child) => Theme(
            data: ThemeData(
                colorScheme: ColorScheme(
                    brightness: Theme.of(context).brightness,
                    primary: colors.onPrimary,
                    onPrimary: colors.primary,
                    secondary: colors.secondary,
                    onSecondary: colors.onSecondary,
                    error: colors.error,
                    onError: colors.onError,
                    surface: colors.secondary,
                    onSurface: colors.onSurface)),
            child: child!),
        firstDate: DateTime(2000),
        lastDate: DateTime(2100),
        helpText: "",
        locale: const Locale('it', 'IT'));
    if (tempDate != null) {
      setState(() {
        selectedDate = tempDate;
      });
    }
  }

  String get repeatSummary {
    if (!repeat) return "No";
    if (months == null) return "Ogni mese, senza fine";
    return "Ogni mese, per $months ${months == 1 ? "mese" : "mesi"}";
  }

  setCategoryList() async {
    setState(() {
      isLoadingCategory = true;
      category = null;
      categoryList.clear();
    });

    if (type == Type.entrata) {
      List<CategoryModel> categories = await Db().getIncomeCategories();
      for (var element in categories) {
        categoryList.add(DropdownMenuItem(
          value: element,
          child: Text(element.name),
        ));
      }
    } else {
      List<CategoryModel> categories = await Db().getExpenseCategories();
      for (var element in categories) {
        categoryList.add(DropdownMenuItem(
          value: element,
          child: Text(element.name),
        ));
      }
    }
    setState(() {
      isLoadingCategory = false;
    });
  }

  setWalletList() async {
    setState(() {
      isLoadingWallet = true;
    });
    List<WalletModel> wallets = await Db().getWallets();
    for (var element in wallets) {
      walletList.add(DropdownMenuItem(
        value: element,
        child: Text(element.name),
      ));
    }
    setState(() {
      isLoadingWallet = false;
    });
  }

  submitAmount() {
    if (validateAmount()) {
      setState(() {
        step++;
        if (step > stepReached) {
          stepReached = step;
        }
        Future.delayed(const Duration(milliseconds: 200), () {
          focusTitle.requestFocus();
        });
      });
    }
  }

  submitTitle() {
    if (validateTitle()) {
      setState(() {
        step++;
        if (step > stepReached) {
          stepReached = step;
        }
      });
    }
  }

  submit() async {
    setState(() {
      isLoading = true;
    });
    if (repeat) {
      await Db().insertRecurring(
          title: titleController.text,
          type: type!,
          amount: formatDoubleFromString(amountController.text),
          categoryId: category!.id,
          startDate: selectedDate,
          walletId: wallet?.id,
          months: months);
      // Le date fino a oggi compaiono subito, senza aspettare il job.
      await Db().applyRecurringTransactions();
      await askNotificationPermission();
    } else {
      await Db().insertTransaction(
          title: titleController.text,
          type: type!,
          amount: formatDoubleFromString(amountController.text),
          categoryId: category!.id,
          date: selectedDate,
          walletId: wallet?.id);
    }
    Navigator.pop(context);
    setState(() {
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    List<Step> steps = [
      //TYPE
      Step(
          state: step == 0
              ? StepState.editing
              : stepReached > 0
                  ? StepState.complete
                  : StepState.indexed,
          isActive: step == 0,
          title: const Text("Tipo"),
          stepStyle: StepStyle(
              color: stepReached > 0 || step == 0
                  ? Theme.of(context).colorScheme.onSurface
                  : Colors.transparent),
          content: Container(
            padding: const EdgeInsets.symmetric(horizontal: 15),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                SizedBox(
                  width: 110,
                  child: MyButton(
                    padding: EdgeInsets.zero,
                    onPressed: () {
                      setState(() {
                        type = Type.entrata;
                        step++;
                        if (step > stepReached) stepReached = step;
                      });
                      setCategoryList();
                      Future.delayed(const Duration(milliseconds: 200), () {
                        focusAmount.requestFocus();
                      });
                    },
                    text: "ENTRATA",
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    backgroundColor: Theme.of(context).colorScheme.onPrimary,
                    height: 40,
                    radius: 20,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                SizedBox(
                  width: 110,
                  child: MyButton(
                    onPressed: () {
                      setState(() {
                        type = Type.uscita;
                        step++;
                        if (step > stepReached) stepReached = step;
                      });
                      setCategoryList();
                      Future.delayed(const Duration(milliseconds: 200), () {
                        focusAmount.requestFocus();
                      });
                    },
                    text: "USCITA",
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    backgroundColor: Theme.of(context).colorScheme.onSecondary,
                    height: 40,
                    radius: 20,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                )
              ],
            ),
          )),
      //AMOUNT
      Step(
          state: step == 1
              ? StepState.editing
              : stepReached > 1
                  ? StepState.complete
                  : StepState.indexed,
          isActive: step == 1,
          stepStyle: StepStyle(
              color: stepReached > 1 || step == 1
                  ? Theme.of(context).colorScheme.onSurface
                  : Colors.transparent),
          title: const Text("Importo"),
          content: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Column(
              children: [
                IntrinsicWidth(
                  child: MyTextField(
                    textInputAction: TextInputAction.go,
                    onFieldSubmitted: (e) {
                      submitAmount();
                    },
                    focusNode: focusAmount,
                    controller: amountController,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w400),
                    prefix: Container(
                      padding: const EdgeInsets.only(left: 15),
                      child: const Text(
                        "€ ",
                        style: TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w500),
                      ),
                    ),
                    keyboardType: const TextInputType.numberWithOptions(),
                  ),
                ),
                const SizedBox(
                  height: 5,
                ),
                amountError == true
                    ? Text(
                        "Inserisci un importo",
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.onSecondary,
                            fontSize: 13),
                      )
                    : const SizedBox(),
                const SizedBox(
                  height: 15,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    MyButton(
                      onPressed: () {
                        setState(() {
                          step--;
                        });
                      },
                      fontSize: 14,
                      text: "INDIETRO",
                      backgroundColor: Theme.of(context).colorScheme.onSurface,
                      height: 40,
                      radius: 20,
                      color: Theme.of(context).colorScheme.secondary,
                    ),
                    MyButton(
                      onPressed: submitAmount,
                      fontSize: 14,
                      text: "CONTINUA",
                      backgroundColor: Theme.of(context).colorScheme.onSurface,
                      height: 40,
                      radius: 20,
                      color: Theme.of(context).colorScheme.secondary,
                    )
                  ],
                ),
              ],
            ),
          )),
      //TITLE
      Step(
          state: step == 2
              ? StepState.editing
              : stepReached > 2
                  ? StepState.complete
                  : StepState.indexed,
          isActive: step == 2,
          stepStyle: StepStyle(
              color: stepReached > 2 || step == 2
                  ? Theme.of(context).colorScheme.onSurface
                  : Colors.transparent),
          title: const Text("Titolo"),
          content: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: MyTextField(
                    onFieldSubmitted: (e) {
                      submitTitle();
                    },
                    focusNode: focusTitle,
                    keyboardType: TextInputType.text,
                    textCapitalization:
                        Provider.of<ThemeManager>(context).capsLock == true
                            ? TextCapitalization.characters
                            : TextCapitalization.sentences,
                    controller: titleController,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w400),
                    prefix: Container(
                      padding: const EdgeInsets.only(left: 10),
                      child: const Icon(
                        Icons.title_rounded,
                        size: 27,
                      ),
                    ),
                  ),
                ),
                const SizedBox(
                  height: 5,
                ),
                titleError == true
                    ? Text(
                        "Inserisci un titolo",
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.onSecondary,
                            fontSize: 13),
                      )
                    : const SizedBox(),
                const SizedBox(
                  height: 15,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    MyButton(
                      onPressed: () {
                        setState(() {
                          step--;
                        });
                        Future.delayed(const Duration(milliseconds: 200), () {
                          focusAmount.requestFocus();
                        });
                      },
                      fontSize: 14,
                      text: "INDIETRO",
                      backgroundColor: Theme.of(context).colorScheme.onSurface,
                      height: 40,
                      radius: 20,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    MyButton(
                      onPressed: submitTitle,
                      fontSize: 14,
                      text: "CONTINUA",
                      backgroundColor: Theme.of(context).colorScheme.onSurface,
                      height: 40,
                      radius: 20,
                      color: Theme.of(context).colorScheme.primary,
                    )
                  ],
                ),
              ],
            ),
          )),
      //DATE
      Step(
          state: step == 3
              ? StepState.editing
              : stepReached > 3
                  ? StepState.complete
                  : StepState.indexed,
          isActive: step == 3,
          stepStyle: StepStyle(
              color: stepReached > 3 || step == 3
                  ? Theme.of(context).colorScheme.onSurface
                  : Colors.transparent),
          title: const Text("Data"),
          content: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: _DateRepeatBox(
                    date: selectedDate,
                    repeat: repeat,
                    forever: forever,
                    monthsController: monthsController,
                    months: months,
                    monthsValid: monthsValid,
                    onDatePressed: pickDate,
                    onRepeatPressed: () => setState(() => repeat = !repeat),
                    onForeverPressed: () => setState(() => forever = !forever),
                    onMonthsChanged: () => setState(() {}),
                  ),
                ),
                const SizedBox(
                  height: 20,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    MyButton(
                      onPressed: () {
                        setState(() {
                          step--;
                        });
                        Future.delayed(const Duration(milliseconds: 200), () {
                          focusTitle.requestFocus();
                        });
                      },
                      fontSize: 14,
                      text: "INDIETRO",
                      backgroundColor: Theme.of(context).colorScheme.onSurface,
                      height: 40,
                      radius: 20,
                      color: Theme.of(context).colorScheme.secondary,
                    ),
                    MyButton(
                      onPressed: () {
                        // L'errore è già scritto sotto il numero di mesi.
                        if (!monthsValid) return;
                        setState(() {
                          step++;
                          if (step > stepReached) {
                            stepReached = step;
                          }
                        });
                      },
                      fontSize: 14,
                      text: "CONTINUA",
                      backgroundColor: Theme.of(context).colorScheme.onSurface,
                      height: 40,
                      radius: 20,
                      color: Theme.of(context).colorScheme.secondary,
                    )
                  ],
                ),
              ],
            ),
          )),
      //CATEGORY
      Step(
          state: step == 4
              ? StepState.editing
              : stepReached > 4
                  ? StepState.complete
                  : StepState.indexed,
          isActive: step == 4,
          stepStyle: StepStyle(
              color: stepReached > 4 || step == 4
                  ? Theme.of(context).colorScheme.onSurface
                  : Colors.transparent),
          title: const Text("Categoria"),
          content: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: DropdownButtonFormField(
                    dropdownColor: Theme.of(context).colorScheme.tertiary,
                    borderRadius: BorderRadius.circular(15),
                    hint: Text("Seleziona categoria",
                        style: TextStyle(
                            fontWeight: FontWeight.w400,
                            color: Theme.of(context).colorScheme.onSurface)),
                    decoration: InputDecoration(
                        border: const OutlineInputBorder(
                            borderSide: BorderSide.none,
                            borderRadius:
                                BorderRadius.all(Radius.circular(15))),
                        focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(15),
                            borderSide: BorderSide.none),
                        contentPadding: const EdgeInsets.all(20),
                        filled: true,
                        fillColor: Theme.of(context).colorScheme.tertiary,
                        suffixIcon: isLoadingCategory == false
                            ? Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 10),
                                child: Icon(
                                  Icons.arrow_drop_down_rounded,
                                  size: 35,
                                  color:
                                      Theme.of(context).colorScheme.onSurface,
                                ),
                              )
                            : Container(
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 20),
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color:
                                      Theme.of(context).colorScheme.onSurface,
                                ),
                              ),
                        suffixIconConstraints:
                            const BoxConstraints(minHeight: 0, minWidth: 0)),
                    icon: const SizedBox(),
                    initialValue: category,
                    items: categoryList,
                    onChanged: (value) {
                      category = value;
                    },
                  ),
                ),
                const SizedBox(
                  height: 5,
                ),
                categoryError == true
                    ? Text(
                        "Inserisci una categoria",
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.onSecondary,
                            fontSize: 13),
                      )
                    : const SizedBox(),
                const SizedBox(
                  height: 15,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    MyButton(
                      onPressed: () {
                        setState(() {
                          step--;
                        });
                      },
                      fontSize: 14,
                      text: "INDIETRO",
                      backgroundColor: Theme.of(context).colorScheme.onSurface,
                      height: 40,
                      radius: 20,
                      color: Theme.of(context).colorScheme.secondary,
                    ),
                    MyButton(
                      onPressed: () {
                        if (validateCategory()) {
                          setState(() {
                            step++;
                            if (step > stepReached) {
                              stepReached = step;
                            }
                          });
                        }
                      },
                      fontSize: 14,
                      text: "CONTINUA",
                      backgroundColor: Theme.of(context).colorScheme.onSurface,
                      height: 40,
                      radius: 20,
                      color: Theme.of(context).colorScheme.secondary,
                    )
                  ],
                ),
              ],
            ),
          )),
      //WALLET
      Step(
          state: step == 5
              ? StepState.editing
              : stepReached > 5
                  ? StepState.complete
                  : StepState.indexed,
          isActive: step == 5,
          stepStyle: StepStyle(
              color: stepReached > 5 || step == 5
                  ? Theme.of(context).colorScheme.onSurface
                  : Colors.transparent),
          title: const Text("Portafoglio"),
          content: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: DropdownButtonFormField(
                    dropdownColor: Theme.of(context).colorScheme.tertiary,
                    borderRadius: BorderRadius.circular(15),
                    hint: Text("Seleziona portafoglio",
                        style: TextStyle(
                            fontWeight: FontWeight.w400,
                            color: Theme.of(context).colorScheme.onSurface)),
                    decoration: InputDecoration(
                        border: const OutlineInputBorder(
                            borderSide: BorderSide.none,
                            borderRadius:
                                BorderRadius.all(Radius.circular(15))),
                        focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(15),
                            borderSide: BorderSide.none),
                        contentPadding: const EdgeInsets.all(20),
                        filled: true,
                        fillColor: Theme.of(context).colorScheme.tertiary,
                        suffixIcon: isLoadingWallet == false
                            ? Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 10),
                                child: Icon(
                                  Icons.arrow_drop_down_rounded,
                                  size: 35,
                                  color:
                                      Theme.of(context).colorScheme.onSurface,
                                ),
                              )
                            : Container(
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 20),
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color:
                                      Theme.of(context).colorScheme.onSurface,
                                ),
                              ),
                        suffixIconConstraints:
                            const BoxConstraints(minHeight: 0, minWidth: 0)),
                    icon: const SizedBox(),
                    initialValue: wallet,
                    items: walletList,
                    onChanged: (value) {
                      wallet = value;
                    },
                  ),
                ),
                const SizedBox(
                  height: 20,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    MyButton(
                      onPressed: () {
                        setState(() {
                          step--;
                        });
                      },
                      fontSize: 14,
                      text: "INDIETRO",
                      backgroundColor: Theme.of(context).colorScheme.onSurface,
                      height: 40,
                      radius: 20,
                      color: Theme.of(context).colorScheme.secondary,
                    ),
                    MyButton(
                      onPressed: () {
                        setState(() {
                          step++;
                          if (step > stepReached) {
                            stepReached = step;
                          }
                        });
                      },
                      fontSize: 14,
                      text: "CONTINUA",
                      backgroundColor: Theme.of(context).colorScheme.onSurface,
                      height: 40,
                      radius: 20,
                      color: Theme.of(context).colorScheme.secondary,
                    )
                  ],
                ),
              ],
            ),
          )),
      //SUMMARY
      Step(
          state: step == 6
              ? StepState.editing
              : stepReached > 6
                  ? StepState.complete
                  : StepState.indexed,
          isActive: step == 6,
          stepStyle: StepStyle(
              color: stepReached > 6 || step == 6
                  ? Theme.of(context).colorScheme.onSurface
                  : Colors.transparent),
          title: const Text("Invia"),
          content: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      color: Theme.of(context).colorScheme.tertiary,
                    ),
                    width: double.infinity,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text.rich(TextSpan(children: [
                          const TextSpan(
                              text: "Tipo: ",
                              style: TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.w500)),
                          TextSpan(
                              text: type?.name.toUpperCase(),
                              style: const TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.w400)),
                        ])),
                        const SizedBox(
                          height: 10,
                        ),
                        Text.rich(TextSpan(children: [
                          const TextSpan(
                              text: "Titolo: ",
                              style: TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.w500)),
                          TextSpan(
                              text:
                                  Provider.of<ThemeManager>(context).capsLock ==
                                          true
                                      ? titleController.text.toUpperCase()
                                      : titleController.text,
                              style: const TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.w400)),
                        ])),
                        const SizedBox(
                          height: 10,
                        ),
                        Text.rich(TextSpan(children: [
                          const TextSpan(
                              text: "Importo: ",
                              style: TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.w500)),
                          TextSpan(
                              text:
                                  "${amountController.text.replaceAll(".", ",")} €",
                              style: const TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.w400)),
                        ])),
                        const SizedBox(
                          height: 10,
                        ),
                        Text.rich(TextSpan(children: [
                          const TextSpan(
                              text: "Data: ",
                              style: TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.w500)),
                          TextSpan(
                              text:
                                  DateFormat("dd/MM/yyyy").format(selectedDate),
                              style: const TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.w400)),
                        ])),
                        const SizedBox(
                          height: 10,
                        ),
                        Text.rich(TextSpan(children: [
                          const TextSpan(
                              text: "Categoria: ",
                              style: TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.w500)),
                          TextSpan(
                              text: category == null ? "" : category!.name,
                              style: const TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.w400)),
                        ])),
                        const SizedBox(
                          height: 10,
                        ),
                        Text.rich(TextSpan(children: [
                          const TextSpan(
                              text: "Portafoglio: ",
                              style: TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.w500)),
                          TextSpan(
                              text: wallet == null
                                  ? "NON SPECIFICATO"
                                  : wallet!.name,
                              style: const TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.w400)),
                        ])),
                        const SizedBox(
                          height: 10,
                        ),
                        Text.rich(TextSpan(children: [
                          const TextSpan(
                              text: "Ripeti: ",
                              style: TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.w500)),
                          TextSpan(
                              text: repeatSummary,
                              style: const TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.w400)),
                        ])),
                        const SizedBox(
                          height: 10,
                        ),
                        if (repeat &&
                            countDue(selectedDate, months, DateTime.now()) > 0)
                          Text(
                            "Transazioni aggiunte subito (fino a oggi): "
                            "${countDue(selectedDate, months, DateTime.now())}",
                            style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w400,
                                color:
                                    Theme.of(context).colorScheme.onTertiary),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(
                  height: 20,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    MyButton(
                      onPressed: () {
                        setState(() {
                          step--;
                        });
                      },
                      fontSize: 14,
                      text: "INDIETRO",
                      backgroundColor: Theme.of(context).colorScheme.onSurface,
                      height: 40,
                      radius: 20,
                      color: Theme.of(context).colorScheme.secondary,
                    ),
                    MyButton(
                      onPressed: isLoading == false ? submit : null,
                      fontSize: 14,
                      isLoading: isLoading,
                      text: "INVIA",
                      backgroundColor: Theme.of(context).colorScheme.onSurface,
                      height: 40,
                      radius: 20,
                      color: Theme.of(context).colorScheme.secondary,
                    )
                  ],
                ),
              ],
            ),
          ))
    ];

    return Stepper(
      physics: const ClampingScrollPhysics(),
      stepIconBuilder: (stepIndex, stepState) {
        switch (stepState) {
          case StepState.indexed:
            return Text(
              "${stepIndex + 1}",
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: stepReached > stepIndex || stepIndex == 0
                      ? Theme.of(context).colorScheme.secondary
                      : Theme.of(context).colorScheme.onSurface),
            );
          case StepState.complete:
            return Icon(
              Icons.check_rounded,
              size: 18,
              color: Theme.of(context).colorScheme.secondary,
            );
          case StepState.editing:
            return Icon(
              Icons.edit_rounded,
              size: 17,
              color: Theme.of(context).colorScheme.secondary,
            );
          default:
        }
        return null;
      },
      connectorColor:
          WidgetStatePropertyAll(Theme.of(context).colorScheme.onSurface),
      connectorThickness: 2,
      controlsBuilder: (context, details) {
        return const SizedBox();
      },
      onStepTapped: (value) {
        if (value < step) {
          setState(() {
            step = value;
          });
          switch (value) {
            case 1:
              Future.delayed(const Duration(milliseconds: 200), () {
                focusAmount.requestFocus();
              });
            case 2:
              Future.delayed(const Duration(milliseconds: 200), () {
                focusTitle.requestFocus();
              });
          }
        }
      },
      currentStep: step,
      steps: steps,
    );
  }
}

/// Riquadro dello step "Data": la data e, con l'icona a destra, la
/// ripetizione ogni mese. Lo stato resta in _StepWidgetState, che lo usa anche
/// nel riepilogo e nell'invio.
class _DateRepeatBox extends StatelessWidget {
  const _DateRepeatBox({
    required this.date,
    required this.repeat,
    required this.forever,
    required this.monthsController,
    required this.months,
    required this.monthsValid,
    required this.onDatePressed,
    required this.onRepeatPressed,
    required this.onForeverPressed,
    required this.onMonthsChanged,
  });

  final DateTime date;
  final bool repeat;
  final bool forever;
  final TextEditingController monthsController;
  final int? months;
  final bool monthsValid;
  final VoidCallback onDatePressed;
  final VoidCallback onRepeatPressed;
  final VoidCallback onForeverPressed;
  final VoidCallback onMonthsChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.tertiary,
      borderRadius: BorderRadius.circular(15),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          InkWell(
            onTap: onDatePressed,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(15, 10, 10, 10),
              child: Row(
                children: [
                  // Colore esplicito: il tema chiaro dichiara Brightness.dark,
                  // quindi l'icona di default sarebbe bianca.
                  Icon(Icons.calendar_month_rounded,
                      size: 27, color: colors.onSurface),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(DateFormat("dd/MM/yyyy").format(date),
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w400)),
                        if (repeat)
                          Text("e poi ogni mese",
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: colors.onPrimary)),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: onRepeatPressed,
                    tooltip: "Ripeti ogni mese",
                    isSelected: repeat,
                    style: IconButton.styleFrom(
                      fixedSize: const Size(44, 44),
                      backgroundColor:
                          repeat ? colors.onPrimary : colors.secondary,
                      foregroundColor:
                          repeat ? colors.primary : colors.onSurface,
                    ),
                    icon: const Icon(Icons.repeat_rounded, size: 22),
                  ),
                ],
              ),
            ),
          ),
          if (repeat) ...[
            Divider(
                height: 1,
                indent: 15,
                endIndent: 15,
                color: colors.onTertiary.withValues(alpha: 0.3)),
            _MonthsRow(
              forever: forever,
              monthsController: monthsController,
              onForeverPressed: onForeverPressed,
              onMonthsChanged: onMonthsChanged,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(15, 5, 15, 15),
              child: SizedBox(
                width: double.infinity,
                child: Text(
                  monthsValid
                      ? repeatPreview(date, months, DateTime.now())
                      : "Inserisci un numero di mesi",
                  style: TextStyle(
                      fontSize: 13,
                      color:
                          monthsValid ? colors.onTertiary : colors.onSecondary),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// "Per [12] mesi ☐ Senza fine": con "Senza fine" il numero non conta.
class _MonthsRow extends StatelessWidget {
  const _MonthsRow({
    required this.forever,
    required this.monthsController,
    required this.onForeverPressed,
    required this.onMonthsChanged,
  });

  final bool forever;
  final TextEditingController monthsController;
  final VoidCallback onForeverPressed;
  final VoidCallback onMonthsChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final border = OutlineInputBorder(
        borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none);
    return Padding(
      padding: const EdgeInsets.fromLTRB(15, 10, 5, 0),
      child: Row(
        children: [
          Opacity(
            opacity: forever ? 0.35 : 1,
            child: Row(
              children: [
                const Text("Per", style: TextStyle(fontSize: 15)),
                const SizedBox(width: 8),
                SizedBox(
                  width: 52,
                  child: TextField(
                    controller: monthsController,
                    enabled: !forever,
                    onChanged: (_) => onMonthsChanged(),
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(3),
                    ],
                    textAlign: TextAlign.center,
                    cursorColor: colors.onSurface,
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w600),
                    decoration: InputDecoration(
                      isDense: true,
                      filled: true,
                      fillColor: colors.secondary,
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                      border: border,
                      // Il tema chiaro ha un bordo sottolineato per il focus.
                      focusedBorder: border,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Text("mesi", style: TextStyle(fontSize: 15)),
              ],
            ),
          ),
          const Spacer(),
          InkWell(
            onTap: onForeverPressed,
            borderRadius: BorderRadius.circular(22),
            child: Padding(
              // Checkbox compatta, per stare nella riga anche sui telefoni
              // stretti; l'area da toccare è tutto il pulsante.
              padding: const EdgeInsets.fromLTRB(4, 6, 10, 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Checkbox(
                    value: forever,
                    onChanged: (_) => onForeverPressed(),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                    activeColor: colors.onPrimary,
                    checkColor: colors.primary,
                    side: BorderSide(color: colors.onTertiary, width: 2),
                  ),
                  const Text("Senza fine",
                      style: TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w500)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
