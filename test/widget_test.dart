import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pinjem_kelas/data/app_database.dart';
import 'package:pinjem_kelas/data/inventory_dao.dart';
import 'package:pinjem_kelas/data/loan_dao.dart';
import 'package:pinjem_kelas/features/inventory/category_page.dart';
import 'package:pinjem_kelas/features/inventory/inventory_page.dart';
import 'package:pinjem_kelas/features/loans/borrowers_page.dart';
import 'package:pinjem_kelas/features/loans/new_loan_page.dart';
import 'package:pinjem_kelas/main.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _InMemoryInventoryDao extends InventoryDao {
  int updateKategoriCount = 0;
  int updateBarangCount = 0;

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
    updateKategoriCount++;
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
    updateBarangCount++;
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
    'PinjemKelasApp navigates across all five tabs and opens forms/dialogs with TextField',
    (WidgetTester tester) async {
      late Directory tempDir;

      await tester.runAsync(() async {
        sqfliteFfiInit();
        databaseFactory = databaseFactoryFfiNoIsolate;
        tempDir = await Directory.systemTemp.createTemp('pinjem_kelas_test_');
        await databaseFactoryFfiNoIsolate.setDatabasesPath(tempDir.path);
        await AppDatabase.instance.close();
        await AppDatabase.instance.database;
      });

      addTearDown(() async {
        await tester.runAsync(() async {
          await AppDatabase.instance.close();
          if (tempDir.existsSync()) {
            tempDir.deleteSync(recursive: true);
          }
        });
      });

      Future<void> settleAsync() async {
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        });
        await tester.pumpAndSettle();
      }

      await tester.pumpWidget(const PinjemKelasApp());
      await settleAsync();

      // Tab 0: Inventaris (AppBar + search TextField)
      expect(find.text('Inventaris Kelas'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);

      // Buka form Tambah Barang yang memiliki TextField
      await tester.tap(find.text('Tambah Barang'));
      await settleAsync();
      expect(find.text('Tambah Barang'), findsOneWidget);
      expect(find.byType(TextFormField), findsNWidgets(2));
      await tester.pageBack();
      await settleAsync();

      // Tab 1: Kategori + buka dialog Tambah Kategori (memiliki TextField)
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Kategori'),
        ),
      );
      await settleAsync();
      expect(find.text('Kelola Kategori'), findsOneWidget);

      await tester.tap(find.text('Tambah Kategori'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.byType(TextFormField), findsOneWidget);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      // Tab 2: Peminjam + buka dialog Tambah Peminjam (memiliki TextField)
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Peminjam'),
        ),
      );
      await settleAsync();
      expect(find.text('Data peminjam'), findsOneWidget);

      await tester.tap(find.text('Tambah'));
      await tester.pumpAndSettle();
      expect(find.text('Tambah peminjam'), findsOneWidget);
      expect(find.byType(TextFormField), findsNWidgets(2));
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      // Tab 3: Pinjam (form dengan TextFormField tanggal)
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Pinjam'),
        ),
      );
      await settleAsync();
      expect(find.text('Peminjaman barang'), findsOneWidget);
      expect(find.byType(TextFormField), findsNWidgets(2));

      // Tab 4: Riwayat
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Riwayat'),
        ),
      );
      await settleAsync();
      expect(find.text('Riwayat peminjaman'), findsOneWidget);
    },
  );

  testWidgets(
    'InventoryPage edit opens ItemFormPage and delete stays on InventoryPage',
    (WidgetTester tester) async {
      final dao = _InMemoryInventoryDao();

      await tester.pumpWidget(
        MaterialApp(
          home: InventoryPage(dao: dao),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Inventaris Kelas'), findsOneWidget);
      expect(find.text('Proyektor Epson'), findsOneWidget);

      // Edit via PopupMenuButton opens Edit Barang form
      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();

      expect(find.text('Edit Barang'), findsOneWidget);

      // Simpan tanpa perubahan: tidak memanggil updateBarang & tetap di form
      await tester.tap(find.text('Simpan Perubahan'));
      await tester.pumpAndSettle();
      expect(dao.updateBarangCount, 0);
      expect(find.text('Edit Barang'), findsOneWidget);
      expect(find.text('Tidak ada perubahan untuk disimpan.'), findsOneWidget);

      // Quick add category inside ItemFormPage should not crash on dialog close
      await tester.tap(find.byTooltip('Tambah kategori baru'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).last, 'Audio');
      await tester.tap(find.widgetWithText(FilledButton, 'Tambah'));
      await tester.pumpAndSettle();

      // Ubah nama barang lalu simpan (perubahan nyata)
      await tester.enterText(
        find.byType(TextFormField).first,
        'Proyektor Epson HD',
      );
      expect(find.text('Edit Barang'), findsOneWidget);
      await tester.tap(find.text('Simpan Perubahan'));
      await tester.pumpAndSettle();

      expect(dao.updateBarangCount, 1);
      expect(find.text('Inventaris Kelas'), findsOneWidget);
      expect(find.text('Proyektor Epson HD'), findsOneWidget);
      expect(find.text('Barang berhasil diperbarui.'), findsOneWidget);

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

      await tester.pumpWidget(
        MaterialApp(
          home: CategoryPage(dao: dao),
        ),
      );
      await tester.pumpAndSettle();

      // Edit kategori tanpa perubahan -> tetap di dialog & tidak update DB
      await tester.tap(find.byTooltip('Edit kategori').first);
      await tester.pumpAndSettle();
      expect(find.text('Edit Kategori'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
      await tester.pumpAndSettle();

      expect(dao.updateKategoriCount, 0);
      expect(find.text('Edit Kategori'), findsOneWidget);
      expect(find.text('Tidak ada perubahan untuk disimpan.'), findsOneWidget);

      // Edit kategori dengan perubahan nyata -> tersimpan
      await tester.enterText(find.byType(TextFormField), 'Proyektor HD');
      await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
      await tester.pumpAndSettle();

      expect(dao.updateKategoriCount, 1);
      expect(find.text('Kelola Kategori'), findsOneWidget);
      expect(find.text('Proyektor HD'), findsOneWidget);
      expect(find.text('Kategori berhasil diperbarui.'), findsOneWidget);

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

  testWidgets(
    'NewLoanPage handles long borrower name/NPM and long item name without overflow on narrow iPhone screen',
    (WidgetTester tester) async {
      late Database db;
      late LoanDao loanDao;

      const longName =
          'Muhammad Abdurrahman Al-Faruq Pratama Wijaya Kusuma Negara';
      const longNpm = '230810701009999';
      const longItemName =
          'Proyektor Epson EB-X500 Portable Ruang Kuliah Lantai 3';
      const longItemCode = 'PRJ-LAB-TI-0099';

      await tester.runAsync(() async {
        sqfliteFfiInit();
        db = await databaseFactoryFfiNoIsolate.openDatabase(
          inMemoryDatabasePath,
          options: OpenDatabaseOptions(
            version: 1,
            onCreate: (database, version) async {
              await database.execute(
                'CREATE TABLE kategori (id INTEGER PRIMARY KEY AUTOINCREMENT, nama TEXT NOT NULL)',
              );
              await database.execute('''
                CREATE TABLE barang (
                  id INTEGER PRIMARY KEY AUTOINCREMENT,
                  nama TEXT NOT NULL,
                  kode TEXT NOT NULL,
                  kategori_id INTEGER NOT NULL
                )
              ''');
              await database.execute('''
                CREATE TABLE peminjam (
                  id INTEGER PRIMARY KEY AUTOINCREMENT,
                  nama TEXT NOT NULL,
                  npm TEXT NOT NULL
                )
              ''');
              await database.execute('''
                CREATE TABLE peminjaman (
                  id INTEGER PRIMARY KEY AUTOINCREMENT,
                  barang_id INTEGER NOT NULL,
                  peminjam_id INTEGER NOT NULL,
                  tanggal_pinjam TEXT NOT NULL,
                  batas_pengembalian TEXT NOT NULL,
                  tanggal_kembali TEXT
                )
              ''');
              await database.insert('kategori', {'nama': 'Perangkat Kelas'});
              await database.insert('barang', {
                'nama': longItemName,
                'kode': longItemCode,
                'kategori_id': 1,
              });
              await database.insert('peminjam', {
                'nama': longName,
                'npm': longNpm,
              });
            },
          ),
        );
        loanDao = LoanDao(db);
      });

      addTearDown(() async {
        await tester.runAsync(() async {
          await db.close();
        });
      });

      // Simulasi layar iPhone kecil (375x667) dengan ukuran teks diperbesar (1.4x)
      tester.view.physicalSize = const Size(375, 667);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.4),
            ),
            child: child!,
          ),
          home: NewLoanPage(dao: loanDao),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      // Pilih peminjam dengan nama & NPM panjang
      await tester.tap(find.byType(DropdownButtonFormField<int>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('$longName ($longNpm)').last);
      await tester.pumpAndSettle();

      // Pilih barang dengan nama & kode panjang
      await tester.tap(find.byType(DropdownButtonFormField<int>).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('$longItemName ($longItemCode)').last);
      await tester.pumpAndSettle();

      expect(find.text('$longName ($longNpm)'), findsOneWidget);
      expect(find.text('$longItemName ($longItemCode)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Adding and editing borrower works without red screen, guards no-op edit, and validates name/NPM',
    (WidgetTester tester) async {
      late Directory tempDir;

      await tester.runAsync(() async {
        sqfliteFfiInit();
        databaseFactory = databaseFactoryFfiNoIsolate;
        tempDir = await Directory.systemTemp.createTemp('pinjem_borrower_test_');
        await databaseFactoryFfiNoIsolate.setDatabasesPath(tempDir.path);
        await AppDatabase.instance.close();
        await AppDatabase.instance.database;
      });

      addTearDown(() async {
        await tester.runAsync(() async {
          await AppDatabase.instance.close();
          if (tempDir.existsSync()) {
            tempDir.deleteSync(recursive: true);
          }
        });
      });

      Future<void> settleAsync() async {
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        });
        await tester.pumpAndSettle();
      }

      await tester.pumpWidget(const PinjemKelasApp());
      await settleAsync();

      // Pindah ke tab Peminjam
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Peminjam'),
        ),
      );
      await settleAsync();
      expect(find.text('Data peminjam'), findsOneWidget);

      // Buka dialog Tambah peminjam & uji filter angka di Nama serta huruf/simbol di NPM
      await tester.tap(find.text('Tambah'));
      await tester.pumpAndSettle();
      expect(find.text('Tambah peminjam'), findsOneWidget);

      final nameField = find.widgetWithText(TextFormField, 'Nama');
      final npmField = find.widgetWithText(TextFormField, 'NPM');

      // Ketik angka pada nama -> angka harus ditolak oleh formatter
      await tester.enterText(nameField, 'Siti123 Aisyah');
      await tester.pump();
      expect(find.text('Siti Aisyah'), findsOneWidget);
      expect(find.text('Siti123 Aisyah'), findsNothing);

      // Ketik huruf & tanda baca pada NPM -> hanya angka 0-9 yang masuk
      await tester.enterText(npmField, '23A-08.1!5');
      await tester.pump();
      expect(find.text('230815'), findsOneWidget);
      expect(find.text('23A-08.1!5'), findsNothing);

      // Uji validasi saat simpan untuk nama hanya tanda baca & NPM kosong
      await tester.enterText(nameField, '...');
      await tester.enterText(npmField, '');
      await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Nama hanya boleh berisi huruf, spasi, titik, apostrof, atau tanda hubung',
        ),
        findsOneWidget,
      );
      expect(find.text('NPM wajib diisi'), findsOneWidget);

      // Masukkan data valid (termasuk tanda baca nama yang wajar) lalu Simpan
      await tester.enterText(nameField, "Siti Aisyah-O'Connor, S.Kom.");
      await tester.enterText(npmField, '230810701001');
      await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
      await settleAsync();

      // Pastikan tidak ada red screen, dialog tertutup, dan daftar peminjam terbarui
      expect(tester.takeException(), isNull);
      expect(find.text('Tambah peminjam'), findsNothing);
      expect(find.text("Siti Aisyah-O'Connor S.Kom."), findsOneWidget);
      expect(find.text('NPM: 230810701001'), findsOneWidget);
      expect(find.text('Peminjam berhasil ditambahkan.'), findsOneWidget);

      // Buka edit peminjam -> simpan tanpa perubahan -> tetap di dialog
      await tester.tap(find.byType(PopupMenuButton<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ubah'));
      await tester.pumpAndSettle();
      expect(find.text('Ubah peminjam'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
      await tester.pumpAndSettle();
      expect(find.text('Ubah peminjam'), findsOneWidget);
      expect(find.text('Tidak ada perubahan untuk disimpan.'), findsOneWidget);

      // Edit peminjam dengan perubahan nyata -> tersimpan
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama'),
        'Siti Aisyah Putri',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
      await settleAsync();

      expect(tester.takeException(), isNull);
      expect(find.text('Ubah peminjam'), findsNothing);
      expect(find.text('Siti Aisyah Putri'), findsOneWidget);
      expect(find.text('Peminjam berhasil diperbarui.'), findsOneWidget);

      // Pastikan masih bisa berpindah ke tab lain tanpa red screen
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Inventaris'),
        ),
      );
      await settleAsync();
      expect(find.text('Inventaris Kelas'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'BorrowersPage validator rejects invalid initial/pasted values on save and LoanDao rejects invalid inputs',
    (WidgetTester tester) async {
      late Database db;
      late LoanDao loanDao;

      await tester.runAsync(() async {
        sqfliteFfiInit();
        db = await databaseFactoryFfiNoIsolate.openDatabase(
          inMemoryDatabasePath,
          options: OpenDatabaseOptions(
            version: 1,
            onCreate: (database, version) async {
              await database.execute('''
                CREATE TABLE peminjam (
                  id INTEGER PRIMARY KEY AUTOINCREMENT,
                  nama TEXT NOT NULL,
                  npm TEXT NOT NULL
                )
              ''');
              // Simulasi data lama di DB yang tidak valid untuk menguji validator saat simpan
              await database.insert('peminjam', {
                'nama': 'Budi99',
                'npm': 'ABC-12',
              });
            },
          ),
        );
        loanDao = LoanDao(db);
      });

      addTearDown(() async {
        await tester.runAsync(() async {
          await db.close();
        });
      });

      // Validasi di level DAO
      await expectLater(
        () => loanDao.insertBorrower(name: 'Budi 123', npm: '230810'),
        throwsArgumentError,
      );
      await expectLater(
        () => loanDao.insertBorrower(name: 'Budi', npm: '23A-10'),
        throwsArgumentError,
      );

      // Validasi di level UI saat tombol Simpan ditekan
      await tester.pumpWidget(MaterialApp(home: BorrowersPage(dao: loanDao)));
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      await tester.tap(find.byType(PopupMenuButton<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ubah'));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Nama hanya boleh berisi huruf, spasi, titik, apostrof, atau tanda hubung',
        ),
        findsOneWidget,
      );
      expect(find.text('NPM hanya boleh berisi angka 0-9'), findsOneWidget);
      expect(find.text('Ubah peminjam'), findsOneWidget);
    },
  );
}
