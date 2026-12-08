import 'package:flutter/material.dart';

import 'features/inventory/category_page.dart';
import 'features/inventory/inventory_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PinjemKelasApp());
}

class PinjemKelasApp extends StatelessWidget {
  const PinjemKelasApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PinjemKelas',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: const HomeNavigationPage(),
    );
  }
}

class HomeNavigationPage extends StatefulWidget {
  const HomeNavigationPage({super.key});

  @override
  State<HomeNavigationPage> createState() => _HomeNavigationPageState();
}

class _HomeNavigationPageState extends State<HomeNavigationPage> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final Widget currentPage = switch (_selectedIndex) {
      0 => const InventoryPage(),
      _ => const CategoryPage(),
    };

    return Scaffold(
      body: currentPage,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2),
            label: 'Inventaris',
          ),
          NavigationDestination(
            icon: Icon(Icons.category_outlined),
            selectedIcon: Icon(Icons.category),
            label: 'Kategori',
          ),
        ],
      ),
    );
  }
}
