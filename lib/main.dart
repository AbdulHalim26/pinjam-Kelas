import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/theme/app_theme.dart';
import 'core/widgets/ui_components.dart';
import 'data/app_database.dart';
import 'data/loan_dao.dart';
import 'features/inventory/category_page.dart';
import 'features/inventory/inventory_page.dart';
import 'features/loans/borrowers_page.dart';
import 'features/loans/loan_history_page.dart';
import 'features/loans/new_loan_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PinjemKelasApp());
}

class PinjemKelasApp extends StatelessWidget {
  const PinjemKelasApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PinjamKelas',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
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
  late Future<LoanDao> _loanDao;

  @override
  void initState() {
    super.initState();
    _loanDao = _createLoanDao();
  }

  Future<LoanDao> _createLoanDao() async {
    return LoanDao(await AppDatabase.instance.database);
  }

  Widget _buildLoanPage() {
    return FutureBuilder<LoanDao>(
      future: _loanDao,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return Scaffold(
            body: ErrorStateView(
              message: 'Gagal membuka database: ${snapshot.error}',
              retryLabel: 'Coba lagi',
              onRetry: () {
                setState(() => _loanDao = _createLoanDao());
              },
            ),
          );
        }

        final dao = snapshot.data!;
        return switch (_selectedIndex) {
          2 => BorrowersPage(dao: dao),
          3 => NewLoanPage(dao: dao),
          _ => LoanHistoryPage(dao: dao),
        };
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Widget currentPage = switch (_selectedIndex) {
      0 => const InventoryPage(key: ValueKey('tab_inventory')),
      1 => const CategoryPage(key: ValueKey('tab_category')),
      _ => KeyedSubtree(
          key: ValueKey('tab_loan_$_selectedIndex'),
          child: _buildLoanPage(),
        ),
    };

    return Scaffold(
      body: AnimatedSwitcher(
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 200),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        child: currentPage,
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.cardBorder)),
        ),
        child: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: (index) {
            if (index == _selectedIndex) return;
            HapticFeedback.selectionClick();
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
            NavigationDestination(
              icon: Icon(Icons.people_outline),
              selectedIcon: Icon(Icons.people),
              label: 'Peminjam',
            ),
            NavigationDestination(
              icon: Icon(Icons.assignment_outlined),
              selectedIcon: Icon(Icons.assignment),
              label: 'Pinjam',
            ),
            NavigationDestination(
              icon: Icon(Icons.history_outlined),
              selectedIcon: Icon(Icons.history),
              label: 'Riwayat',
            ),
          ],
        ),
      ),
    );
  }
}
