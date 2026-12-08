import 'package:sqflite/sqflite.dart';

import 'app_database.dart';

class InventoryException implements Exception {
  const InventoryException(this.message);

  final String message;

  @override
  String toString() => message;
}

class Kategori {
  const Kategori({
    this.id,
    required this.nama,
    this.jumlahBarang = 0,
  });

  final int? id;
  final String nama;
  final int jumlahBarang;

  factory Kategori.fromMap(Map<String, Object?> map) {
    return Kategori(
      id: map['id'] as int?,
      nama: map['nama'] as String,
      jumlahBarang: (map['jumlah_barang'] as int?) ?? 0,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'nama': nama,
    };
  }

  Kategori copyWith({
    int? id,
    String? nama,
    int? jumlahBarang,
  }) {
    return Kategori(
      id: id ?? this.id,
      nama: nama ?? this.nama,
      jumlahBarang: jumlahBarang ?? this.jumlahBarang,
    );
  }
}

class Barang {
  const Barang({
    this.id,
    required this.nama,
    required this.kode,
    required this.kategoriId,
    this.kategoriNama = '',
    this.sedangDipinjam = false,
  });

  final int? id;
  final String nama;
  final String kode;
  final int kategoriId;
  final String kategoriNama;
  final bool sedangDipinjam;

  factory Barang.fromMap(Map<String, Object?> map) {
    return Barang(
      id: map['id'] as int?,
      nama: map['nama'] as String,
      kode: map['kode'] as String,
      kategoriId: map['kategori_id'] as int,
      kategoriNama: (map['kategori_nama'] as String?) ?? '',
      sedangDipinjam: ((map['sedang_dipinjam'] as int?) ?? 0) == 1,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'nama': nama,
      'kode': kode,
      'kategori_id': kategoriId,
    };
  }

  Barang copyWith({
    int? id,
    String? nama,
    String? kode,
    int? kategoriId,
    String? kategoriNama,
    bool? sedangDipinjam,
  }) {
    return Barang(
      id: id ?? this.id,
      nama: nama ?? this.nama,
      kode: kode ?? this.kode,
      kategoriId: kategoriId ?? this.kategoriId,
      kategoriNama: kategoriNama ?? this.kategoriNama,
      sedangDipinjam: sedangDipinjam ?? this.sedangDipinjam,
    );
  }
}

class InventoryDao {
  InventoryDao({AppDatabase? database})
      : _appDatabase = database ?? AppDatabase.instance;

  final AppDatabase _appDatabase;

  Future<Database> get _db => _appDatabase.database;

  // ==================== CRUD KATEGORI ====================

  Future<List<Kategori>> getAllKategori() async {
    final db = await _db;
    final rows = await db.rawQuery('''
      SELECT
        k.id,
        k.nama,
        COUNT(b.id) AS jumlah_barang
      FROM kategori k
      LEFT JOIN barang b ON b.kategori_id = k.id
      GROUP BY k.id, k.nama
      ORDER BY k.nama COLLATE NOCASE ASC
    ''');
    return rows.map(Kategori.fromMap).toList();
  }

  Future<Kategori?> getKategoriById(int id) async {
    final db = await _db;
    final rows = await db.rawQuery(
      '''
      SELECT
        k.id,
        k.nama,
        COUNT(b.id) AS jumlah_barang
      FROM kategori k
      LEFT JOIN barang b ON b.kategori_id = k.id
      WHERE k.id = ?
      GROUP BY k.id, k.nama
      LIMIT 1
      ''',
      [id],
    );
    if (rows.isEmpty) return null;
    return Kategori.fromMap(rows.first);
  }

  Future<int> insertKategori(String nama) async {
    final trimmed = nama.trim();
    if (trimmed.isEmpty) {
      throw const InventoryException('Nama kategori tidak boleh kosong.');
    }
    final db = await _db;
    return db.insert('kategori', {'nama': trimmed});
  }

  Future<int> updateKategori(int id, String nama) async {
    final trimmed = nama.trim();
    if (trimmed.isEmpty) {
      throw const InventoryException('Nama kategori tidak boleh kosong.');
    }
    final db = await _db;
    return db.update(
      'kategori',
      {'nama': trimmed},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteKategori(int id) async {
    final db = await _db;
    final countResult = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM barang WHERE kategori_id = ?',
      [id],
    );
    final total = Sqflite.firstIntValue(countResult) ?? 0;
    if (total > 0) {
      throw InventoryException(
        'Kategori masih digunakan oleh $total barang dan tidak dapat dihapus.',
      );
    }
    return db.delete('kategori', where: 'id = ?', whereArgs: [id]);
  }

  // ==================== CRUD BARANG ====================

  Future<List<Barang>> getAllBarang({
    String? query,
    int? kategoriId,
  }) async {
    final db = await _db;
    final whereClauses = <String>[];
    final args = <Object?>[];

    if (kategoriId != null) {
      whereClauses.add('b.kategori_id = ?');
      args.add(kategoriId);
    }

    final trimmedQuery = query?.trim() ?? '';
    if (trimmedQuery.isNotEmpty) {
      whereClauses.add('(b.nama LIKE ? OR b.kode LIKE ?)');
      final pattern = '%$trimmedQuery%';
      args.add(pattern);
      args.add(pattern);
    }

    final whereSql =
        whereClauses.isEmpty ? '' : 'WHERE ${whereClauses.join(' AND ')}';

    final rows = await db.rawQuery(
      '''
      SELECT
        b.id,
        b.nama,
        b.kode,
        b.kategori_id,
        k.nama AS kategori_nama,
        CASE
          WHEN EXISTS (
            SELECT 1
            FROM peminjaman p
            WHERE p.barang_id = b.id AND p.tanggal_kembali IS NULL
          ) THEN 1
          ELSE 0
        END AS sedang_dipinjam
      FROM barang b
      INNER JOIN kategori k ON k.id = b.kategori_id
      $whereSql
      ORDER BY b.nama COLLATE NOCASE ASC
      ''',
      args,
    );

    return rows.map(Barang.fromMap).toList();
  }

  Future<Barang?> getBarangById(int id) async {
    final db = await _db;
    final rows = await db.rawQuery(
      '''
      SELECT
        b.id,
        b.nama,
        b.kode,
        b.kategori_id,
        k.nama AS kategori_nama,
        CASE
          WHEN EXISTS (
            SELECT 1
            FROM peminjaman p
            WHERE p.barang_id = b.id AND p.tanggal_kembali IS NULL
          ) THEN 1
          ELSE 0
        END AS sedang_dipinjam
      FROM barang b
      INNER JOIN kategori k ON k.id = b.kategori_id
      WHERE b.id = ?
      LIMIT 1
      ''',
      [id],
    );
    if (rows.isEmpty) return null;
    return Barang.fromMap(rows.first);
  }

  Future<int> insertBarang({
    required String nama,
    required String kode,
    required int kategoriId,
  }) async {
    final trimmedNama = nama.trim();
    final trimmedKode = kode.trim();
    if (trimmedNama.isEmpty) {
      throw const InventoryException('Nama barang tidak boleh kosong.');
    }
    if (trimmedKode.isEmpty) {
      throw const InventoryException('Kode barang tidak boleh kosong.');
    }
    final db = await _db;
    return db.insert('barang', {
      'nama': trimmedNama,
      'kode': trimmedKode,
      'kategori_id': kategoriId,
    });
  }

  Future<int> updateBarang({
    required int id,
    required String nama,
    required String kode,
    required int kategoriId,
  }) async {
    final trimmedNama = nama.trim();
    final trimmedKode = kode.trim();
    if (trimmedNama.isEmpty) {
      throw const InventoryException('Nama barang tidak boleh kosong.');
    }
    if (trimmedKode.isEmpty) {
      throw const InventoryException('Kode barang tidak boleh kosong.');
    }
    final db = await _db;
    return db.update(
      'barang',
      {
        'nama': trimmedNama,
        'kode': trimmedKode,
        'kategori_id': kategoriId,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteBarang(int id) async {
    final db = await _db;
    final activeLoanResult = await db.rawQuery(
      '''
      SELECT COUNT(*) AS total
      FROM peminjaman
      WHERE barang_id = ? AND tanggal_kembali IS NULL
      ''',
      [id],
    );
    final activeLoans = Sqflite.firstIntValue(activeLoanResult) ?? 0;
    if (activeLoans > 0) {
      throw const InventoryException(
        'Barang sedang dipinjam dan tidak dapat dihapus.',
      );
    }

    final historyResult = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM peminjaman WHERE barang_id = ?',
      [id],
    );
    final totalLoans = Sqflite.firstIntValue(historyResult) ?? 0;
    if (totalLoans > 0) {
      throw const InventoryException(
        'Barang memiliki riwayat peminjaman dan tidak dapat dihapus.',
      );
    }

    return db.delete('barang', where: 'id = ?', whereArgs: [id]);
  }
}
