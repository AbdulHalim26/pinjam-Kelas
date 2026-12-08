import 'package:sqflite/sqflite.dart';

class LoanDao {
  LoanDao(this._database);

  final Database _database;

  Future<List<Map<String, Object?>>> getBorrowers() {
    return _database.query('peminjam', orderBy: 'nama COLLATE NOCASE');
  }

  static final RegExp _validNamePattern = RegExp(
    r"^[\p{L}\s.'’-]+$",
    unicode: true,
  );
  static final RegExp _hasLetterPattern = RegExp(r'\p{L}', unicode: true);
  static final RegExp _digitsOnlyPattern = RegExp(r'^[0-9]+$');

  void _validateBorrowerInput({required String name, required String npm}) {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError('Nama wajib diisi.');
    }
    if (!_validNamePattern.hasMatch(trimmedName) ||
        !_hasLetterPattern.hasMatch(trimmedName)) {
      throw ArgumentError(
        'Nama hanya boleh berisi huruf, spasi, titik, apostrof, atau tanda hubung.',
      );
    }

    final trimmedNpm = npm.trim();
    if (trimmedNpm.isEmpty) {
      throw ArgumentError('NPM wajib diisi.');
    }
    if (!_digitsOnlyPattern.hasMatch(trimmedNpm)) {
      throw ArgumentError('NPM hanya boleh berisi angka 0-9.');
    }
  }

  Future<int> insertBorrower({required String name, required String npm}) {
    _validateBorrowerInput(name: name, npm: npm);
    return _database.insert('peminjam', {
      'nama': name.trim(),
      'npm': npm.trim(),
    });
  }

  Future<int> updateBorrower({
    required int id,
    required String name,
    required String npm,
  }) {
    _validateBorrowerInput(name: name, npm: npm);
    return _database.update(
      'peminjam',
      {'nama': name.trim(), 'npm': npm.trim()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteBorrower(int id) async {
    return _database.transaction((transaction) async {
      final loans = await transaction.query(
        'peminjaman',
        columns: ['id'],
        where: 'peminjam_id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (loans.isNotEmpty) {
        throw StateError(
          'Peminjam yang memiliki riwayat pinjaman tidak dapat dihapus.',
        );
      }

      return transaction.delete('peminjam', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<List<Map<String, Object?>>> getAvailableItems() {
    return _database.rawQuery('''
      SELECT b.id, b.nama, b.kode, b.kategori_id
      FROM barang AS b
      WHERE NOT EXISTS (
        SELECT 1
        FROM peminjaman AS p
        WHERE p.barang_id = b.id AND p.tanggal_kembali IS NULL
      )
      ORDER BY b.nama COLLATE NOCASE
    ''');
  }

  Future<int> createLoan({
    required int itemId,
    required int borrowerId,
    required String loanDate,
    required String dueDate,
  }) async {
    final parsedLoanDate = _parseDate(loanDate, 'Tanggal pinjam');
    final parsedDueDate = _parseDate(dueDate, 'Batas pengembalian');
    if (parsedDueDate.isBefore(parsedLoanDate)) {
      throw ArgumentError(
        'Batas pengembalian tidak boleh sebelum tanggal pinjam.',
      );
    }

    return _database.transaction((transaction) async {
      final item = await transaction.query(
        'barang',
        columns: ['id'],
        where: 'id = ?',
        whereArgs: [itemId],
        limit: 1,
      );
      if (item.isEmpty) {
        throw StateError('Barang tidak ditemukan.');
      }

      final activeLoans = await transaction.query(
        'peminjaman',
        columns: ['id'],
        where: 'barang_id = ? AND tanggal_kembali IS NULL',
        whereArgs: [itemId],
        limit: 1,
      );
      if (activeLoans.isNotEmpty) {
        throw StateError('Barang sedang dipinjam dan belum dikembalikan.');
      }

      final borrower = await transaction.query(
        'peminjam',
        columns: ['id'],
        where: 'id = ?',
        whereArgs: [borrowerId],
        limit: 1,
      );
      if (borrower.isEmpty) {
        throw StateError('Peminjam tidak ditemukan.');
      }

      return transaction.insert('peminjaman', {
        'barang_id': itemId,
        'peminjam_id': borrowerId,
        'tanggal_pinjam': loanDate,
        'batas_pengembalian': dueDate,
        'tanggal_kembali': null,
      });
    });
  }

  Future<List<Map<String, Object?>>> getLoanHistory() {
    return _database.rawQuery('''
      SELECT
        p.id,
        p.barang_id,
        p.peminjam_id,
        b.nama AS barang_nama,
        b.kode AS barang_kode,
        pm.nama AS peminjam_nama,
        pm.npm AS peminjam_npm,
        p.tanggal_pinjam,
        p.batas_pengembalian,
        p.tanggal_kembali
      FROM peminjaman AS p
      INNER JOIN barang AS b ON b.id = p.barang_id
      INNER JOIN peminjam AS pm ON pm.id = p.peminjam_id
      ORDER BY p.tanggal_pinjam DESC, p.id DESC
    ''');
  }

  Future<int> returnLoan({
    required int loanId,
    required String returnedAt,
  }) async {
    final parsedReturnDate = _parseDate(returnedAt, 'Tanggal kembali');

    return _database.transaction((transaction) async {
      final loans = await transaction.query(
        'peminjaman',
        columns: ['tanggal_pinjam', 'tanggal_kembali'],
        where: 'id = ?',
        whereArgs: [loanId],
        limit: 1,
      );
      if (loans.isEmpty) {
        throw StateError('Data peminjaman tidak ditemukan.');
      }
      if (loans.single['tanggal_kembali'] != null) {
        throw StateError('Barang ini sudah dikembalikan.');
      }

      final parsedLoanDate = _parseDate(
        loans.single['tanggal_pinjam']! as String,
        'Tanggal pinjam',
      );
      if (parsedReturnDate.isBefore(parsedLoanDate)) {
        throw ArgumentError(
          'Tanggal kembali tidak boleh sebelum tanggal pinjam.',
        );
      }

      final updated = await transaction.update(
        'peminjaman',
        {'tanggal_kembali': returnedAt},
        where: 'id = ? AND tanggal_kembali IS NULL',
        whereArgs: [loanId],
      );
      if (updated != 1) {
        throw StateError('Peminjaman tidak lagi aktif.');
      }
      return updated;
    });
  }

  DateTime _parseDate(String value, String label) {
    final datePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');
    final parsed = DateTime.tryParse(value);
    if (!datePattern.hasMatch(value) ||
        parsed == null ||
        _formatDate(parsed) != value) {
      throw FormatException(
        '$label harus menggunakan format YYYY-MM-DD.',
        value,
      );
    }
    return parsed;
  }

  String _formatDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }
}
