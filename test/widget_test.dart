// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pinjem_kelas/data/inventory_dao.dart';
import 'package:pinjem_kelas/features/inventory/category_page.dart';
import 'package:pinjem_kelas/features/inventory/inventory_page.dart';

class _InMemoryInventoryDao extends InventoryDao {
  final List<Kategori> _kategoris = [
    const Kategori(id: 1, nama: 'Proyektor', jumlahBarang: 1),
    const Kategori(id: 2, nama: 'Kabel', jumlahBarang: 0),
  ];

  final List<Barang> _barangs = [
    const Barang(
      id: 1,
      nama: 'Proyektor Epson',
      kode: 'PRJ-001',
      kategoriId: 1,
      kategoriNama: 'Proyektor',
      sedangDipinjam: false,
    ),
  ];

  @override
  Future<List<Kategori>> getAllKategori() async {
    return _kategoris
        .map(
          (k) => k.copyWith(
            jumlahBarang: _barangs.where((b) => b.kategoriId == k.id).length,
          ),
        )
        .toList();
  }

  @override
  Future<int> insertKategori(String nama) async {
    final nextId =
        (_kategoris.map((e) => e.id ?? 0).fold(0, (a, b) => a > b ? a : b)) + 1;
    _kategoris.add(Kategori(id: nextId, nama: nama.trim()));
    return nextId;
  }

  @override
  Future<int> updateKategori(int id, String nama) async {
    final idx = _kategoris.indexWhere((k) => k.id == id);
    if (idx != -1) {
      _kategoris[idx] = _kategoris[idx].copyWith(nama: nama.trim());
    }
    return 1;
  }

  @override
  Future<int> deleteKategori(int id) async {
    _kategoris.removeWhere((k) => k.id == id);
    return 1;
  }

  @override
  Future<List<Barang>> getAllBarang({String? query, int? kategoriId}) async {
    return _barangs.where((b) {
      if (kategoriId != null && b.kategoriId != kategoriId) return false;
      return true;
    }).toList();
  }

  @override
  Future<int> updateBarang({
    required int id,
    required String nama,
    required String kode,
    required int kategoriId,
  }) async {
    final idx = _barangs.indexWhere((b) => b.id == id);
    if (idx != -1) {
      final katName = _kategoris.firstWhere((k) => k.id == kategoriId).nama;
      _barangs[idx] = _barangs[idx].copyWith(
        nama: nama.trim(),
        kode: kode.trim(),
        kategoriId: kategoriId,
        kategoriNama: katName,
      );
    }
    return 1;
  }

  @override
  Future<int> deleteBarang(int id) async {
    _barangs.removeWhere((b) => b.id == id);
    return 1;
  }
}

void main() {
  testWidgets(
    'InventoryPage edit opens ItemFormPage and delete stays on InventoryPage',
    (WidgetTester tester) async {
      final dao = _InMemoryInventoryDao();

      await tester.pumpWidget(MaterialApp(home: InventoryPage(dao: dao)));
      await tester.pumpAndSettle();

      expect(find.text('Inventaris Kelas'), findsOneWidget);
      expect(find.text('Proyektor Epson'), findsOneWidget);

      // Edit via PopupMenuButton opens Edit Barang form
      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();

      expect(find.text('Edit Barang'), findsOneWidget);

      // Quick add category inside ItemFormPage should not crash on dialog close
      await tester.tap(find.byTooltip('Tambah kategori baru'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).last, 'Audio');
      await tester.tap(find.widgetWithText(FilledButton, 'Tambah'));
      await tester.pumpAndSettle();

      expect(find.text('Edit Barang'), findsOneWidget);
      await tester.tap(find.text('Simpan Perubahan'));
      await tester.pumpAndSettle();

      expect(find.text('Inventaris Kelas'), findsOneWidget);

      // Delete via PopupMenuButton stays on Inventaris Kelas
      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();

      expect(find.text('Hapus Barang'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
      await tester.pumpAndSettle();

      expect(find.text('Inventaris Kelas'), findsOneWidget);
      expect(find.text('Belum ada data barang'), findsOneWidget);
    },
  );

  testWidgets(
    'CategoryPage edit and delete complete cleanly without controller crash',
    (WidgetTester tester) async {
      final dao = _InMemoryInventoryDao();

      await tester.pumpWidget(MaterialApp(home: CategoryPage(dao: dao)));
      await tester.pumpAndSettle();

      // Edit kategori
      await tester.tap(find.byTooltip('Edit kategori').first);
      await tester.pumpAndSettle();
      expect(find.text('Edit Kategori'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), 'Proyektor HD');
      await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
      await tester.pumpAndSettle();

      expect(find.text('Kelola Kategori'), findsOneWidget);
      expect(find.text('Proyektor HD'), findsOneWidget);

      // Delete kategori
      await tester.tap(find.byTooltip('Hapus kategori').last);
      await tester.pumpAndSettle();
      expect(find.text('Hapus Kategori'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
      await tester.pumpAndSettle();

      expect(find.text('Kelola Kategori'), findsOneWidget);
      expect(find.text('Kabel'), findsNothing);
    },
  );
}
