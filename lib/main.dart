import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'features/daily_verse/daily_verse.dart';
import 'features/reader/reader_screen.dart';

void main() {
  runApp(const ProviderScope(child: ElohimVaaniApp()));
}

class ElohimVaaniApp extends StatelessWidget {
  const ElohimVaaniApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Elohim va'ani",
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF1F3A5F),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorSchemeSeed: const Color(0xFF1F3A5F),
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      home: const HomeShell(),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _screens = [ReaderScreen(), DailyVerseScreen()];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.menu_book), label: 'Read'),
          NavigationDestination(
              icon: Icon(Icons.wb_sunny_outlined), label: 'Daily'),
        ],
      ),
    );
  }
}
