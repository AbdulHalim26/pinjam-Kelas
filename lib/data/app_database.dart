import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();

  static const String _databaseName = 'pinjem_kelas.db';
  static const int _databaseVersion = 1;

  Database? _database;

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _databaseName);

    return openDatabase(
      path,
      version: _databaseVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE kategori (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE barang (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama TEXT NOT NULL,
        kode TEXT NOT NULL,
        kategori_id INTEGER NOT NULL,
        FOREIGN KEY (kategori_id) REFERENCES kategori (id) ON DELETE RESTRICT
      )
    ''');

    await db.execute('''
      CREATE TABLE peminjam (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama TEXT NOT NULL,
        npm TEXT NOT NULL
      )
    ''');

    // Semua kolom tanggal disimpan dengan format YYYY-MM-DD.
    await db.execute('''
      CREATE TABLE peminjaman (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        barang_id INTEGER NOT NULL,
        peminjam_id INTEGER NOT NULL,
        tanggal_pinjam TEXT NOT NULL,
        batas_pengembalian TEXT NOT NULL,
        tanggal_kembali TEXT NULL,
        FOREIGN KEY (barang_id) REFERENCES barang (id) ON DELETE RESTRICT,
        FOREIGN KEY (peminjam_id) REFERENCES peminjam (id) ON DELETE RESTRICT
      )
    ''');
  }

  Future<void> close() async {
    final db = _database;
    if (db != null && db.isOpen) {
      await db.close();
      _database = null;
    }
  }
}
