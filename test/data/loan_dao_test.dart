import 'package:flutter_test/flutter_test.dart';
import 'package:pinjem_kelas/data/loan_dao.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Database database;
  late LoanDao dao;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    database = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
          await db.execute(
            'CREATE TABLE kategori (id INTEGER PRIMARY KEY AUTOINCREMENT, nama TEXT NOT NULL)',
          );
          await db.execute('''
            CREATE TABLE barang (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              nama TEXT NOT NULL,
              kode TEXT NOT NULL,
              kategori_id INTEGER NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE peminjam (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              nama TEXT NOT NULL,
              npm TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE peminjaman (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              barang_id INTEGER NOT NULL,
              peminjam_id INTEGER NOT NULL,
              tanggal_pinjam TEXT NOT NULL,
              batas_pengembalian TEXT NOT NULL,
              tanggal_kembali TEXT
            )
          ''');
          await db.insert('kategori', {'nama': 'Perangkat'});
          await db.insert('barang', {
            'nama': 'Proyektor',
            'kode': 'PRJ-01',
            'kategori_id': 1,
          });
        },
      ),
    );
    dao = LoanDao(database);
  });

  tearDown(() async {
    await database.close();
  });

  test('borrower records can be created, updated, and deleted', () async {
    final id = await dao.insertBorrower(name: '  Nadia  ', npm: '  12345 ');
    var borrowers = await dao.getBorrowers();
    expect(borrowers.single['nama'], 'Nadia');
    expect(borrowers.single['npm'], '12345');

    await dao.updateBorrower(id: id, name: 'Nadia Putri', npm: '54321');
    borrowers = await dao.getBorrowers();
    expect(borrowers.single['nama'], 'Nadia Putri');
    expect(borrowers.single['npm'], '54321');

    expect(await dao.deleteBorrower(id), 1);
    expect(await dao.getBorrowers(), isEmpty);
  });

  test('active loans hide an item until it is returned', () async {
    final borrowerId = await dao.insertBorrower(name: 'Nadia', npm: '12345');
    final items = await dao.getAvailableItems();
    expect(items, hasLength(1));

    final loanId = await dao.createLoan(
      itemId: items.single['id']! as int,
      borrowerId: borrowerId,
      loanDate: '2026-12-01',
      dueDate: '2026-12-08',
    );

    expect(await dao.getAvailableItems(), isEmpty);
    final history = await dao.getLoanHistory();
    expect(history.single, containsPair('barang_nama', 'Proyektor'));
    expect(history.single, containsPair('barang_kode', 'PRJ-01'));
    expect(history.single, containsPair('peminjam_nama', 'Nadia'));
    expect(history.single, containsPair('peminjam_npm', '12345'));
    expect(history.single['tanggal_kembali'], isNull);

    await expectLater(
      dao.createLoan(
        itemId: items.single['id']! as int,
        borrowerId: borrowerId,
        loanDate: '2026-12-02',
        dueDate: '2026-12-09',
      ),
      throwsA(isA<StateError>()),
    );

    await dao.returnLoan(loanId: loanId, returnedAt: '2026-12-05');
    expect(await dao.getAvailableItems(), hasLength(1));
    expect(
      (await dao.getLoanHistory()).single['tanggal_kembali'],
      '2026-12-05',
    );
  });

  test(
    'rejects invalid date order and deleting borrowers with history',
    () async {
      final borrowerId = await dao.insertBorrower(name: 'Nadia', npm: '12345');
      final items = await dao.getAvailableItems();

      await expectLater(
        dao.createLoan(
          itemId: items.single['id']! as int,
          borrowerId: borrowerId,
          loanDate: '2026-12-08',
          dueDate: '2026-12-07',
        ),
        throwsA(isA<ArgumentError>()),
      );

      await dao.createLoan(
        itemId: items.single['id']! as int,
        borrowerId: borrowerId,
        loanDate: '2026-12-01',
        dueDate: '2026-12-08',
      );
      await expectLater(
        dao.deleteBorrower(borrowerId),
        throwsA(isA<StateError>()),
      );
      await expectLater(
        dao.returnLoan(loanId: 99, returnedAt: '2026-12-05'),
        throwsA(isA<StateError>()),
      );
    },
  );
}
