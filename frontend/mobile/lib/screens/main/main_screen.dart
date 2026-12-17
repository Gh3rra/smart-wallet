import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mobile/common/services/db.dart';
import 'package:mobile/common/services/notifications.dart';
import 'package:mobile/model/recurring_model.dart';
import 'package:mobile/screens/home/home_screen.dart';
import 'package:mobile/screens/settings/settings_screen.dart';
import 'package:mobile/screens/graphs/graphs_screen.dart';
import 'package:mobile/screens/main/components/bottom_bar_navigation.dart';

class MainScreen extends StatefulWidget {
  /// Pagina Principale. Contiene una bottom bar che decide quel pagina mostrare tra:
  /// + HomeScreen
  /// + GraphScreen
  /// + SettingScreen
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int selectedIndex = 0;
  List<Widget> pages = [
    const HomeScreen(),
    const GraphsScreen(),
    const SettingsScreen()
  ];
  late final StreamSubscription _recurringSubscription;

  @override
  void initState() {
    super.initState();
    // Di solito le aggiunge il job di ogni mattina su Supabase: qui si
    // recupera un giorno in cui il job fosse saltato.
    Db().applyRecurringTransactions();
    // A ogni modifica delle ricorrenti (anche del job) si riprogrammano gli
    // avvisi. asyncMap aspetta la fine di una programmazione prima della
    // successiva, così non si mescolano.
    _recurringSubscription = Db()
        .getRecurringStream()
        .asyncMap((rows) => scheduleRecurringNotifications(
            rows.map(RecurringModel.fromMap).toList()))
        .listen(null);
  }

  @override
  void dispose() {
    _recurringSubscription.cancel();
    super.dispose();
  }

  setIndex(int index) {
    setState(() {
      selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        body: SafeArea(child: pages[selectedIndex]),
        bottomNavigationBar: BottomBarNavigation(
          selectedIndex: selectedIndex,
          setIndex: (index) => setIndex(index),
        ));
  }
}
