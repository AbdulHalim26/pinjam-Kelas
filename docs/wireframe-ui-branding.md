# Wireframe & Rencana UI/Branding — PinjamKelas

Dokumen ini menjadi acuan penyegaran antarmuka, identitas visual, dan mikro-interaksi untuk aplikasi Flutter **PinjamKelas** pada target utama iPhone (iOS), tanpa mengubah skema SQLite, DAO, validasi, maupun aturan bisnis yang sudah berjalan.

---

## 1. Arah Visual & Sistem Desain ("Akademik Modern")

### 1.1 Identitas & Konsep Logo
- **Nama produk:** PinjamKelas
- **Aset sumber:**
  - `assets/branding/pinjam_kelas_icon.svg` — Ikon orisinal berbentuk *squircle* indigo dengan siluet ruang/perangkat kelas dan panah sirkulasi pinjam-kembali beraksen teal.
  - `assets/branding/pinjam_kelas_wordmark.svg` — Kombinasi ikon + tipografi **PinjamKelas** dengan subjudul *Inventaris & Peminjaman*.
- **Penempatan proporsional:** Logo ikon ditampilkan secara ringkas di AppBar halaman beranda (**Inventaris**) sebagai jangkar identitas. Empat tab lainnya tetap memakai judul AppBar yang bersih agar tidak ramai.

### 1.2 Palet Warna (Kontras WCAG AA+)
| Peran | Hex | Penggunaan |
|---|---|---|
| Primary (Campus Indigo) | `#2B4499` | Aksi utama (`FilledButton`, indikator tab aktif, ikon aksen, logo) |
| Primary Container | `#E0E7FF` | Latar pill ringkasan Total, ikon badge, highlight halus |
| Secondary (Warm Teal) | `#0F8B8D` | Aksen sekunder, penanda sirkulasi/ketersediaan |
| Canvas / Scaffold | `#F6F8FC` | Latar belakang utama halaman agar kartu putih menonjol lembut |
| Surface / Card | `#FFFFFF` | Permukaan kartu, dialog, input field |
| Border / OutlineVariant | `#E2E8F0` | Garis tipis kartu & batas input non-aktif |
| Status Tersedia / Kembali | `#157F56` (teks) / `#E6F6EE` (latar) | Badge barang tersedia & pinjaman sudah kembali |
| Status Dipinjam | `#B45309` (teks) / `#FEF3C7` (latar) | Badge barang sedang dipinjam & pinjaman aktif |
| Error / Destructive | `#C62828` (teks) / `#FEE2E2` (latar) | Aksi hapus, pesan error validasi |

### 1.3 Tipografi & Bentuk Komponen
- **Tipografi:** Hierarki Material 3 (otomatis memakai *San Francisco* di iOS). Judul AppBar `SemiBold`, nama item/peminjam `SemiBold`, metadata (`Kode`, `NPM`, tanggal) memakai `onSurfaceVariant` yang kontras namun sekunder.
- **Bentuk komponen:**
  - Kartu: radius `16px`, latar putih, elevasi `0`, border `1px` `#E2E8F0`.
  - Input & Dropdown: radius `12px`, latar terisi halus, border fokus `Primary`.
  - Tombol aksi (`FilledButton` / `OutlinedButton`): radius `12px`, tinggi minimum `48px` (target sentuh nyaman iOS ≥ 44pt).
  - Status badge: bentuk pil (`radius 999px`) dengan teks `12sp` `SemiBold`.
  - Dialog: radius `20px` dengan konten `SingleChildScrollView`.
  - SnackBar: tipe `floating`, radius `12px`, disertai ikon status dan `hideCurrentSnackBar()` sebelum tampil.

---

## 2. Wireframe Lima Tab

### Tab 1 — Inventaris (`InventoryPage`)
Informasi paling penting: **status ketersediaan barang** (`Tersedia`/`Dipinjam`), pencarian cepat, dan ringkasan stok.
```text
+------------------------------------------+
| [Logo] Inventaris Kelas       [Kategori] |
+------------------------------------------+
| [ 🔍 Cari nama atau kode barang...   x ] |
| (Semua) (Proyektor) (Kabel) (Audio) ->   |
| +--------+  +----------+  +----------+   |
| |   12   |  |    9     |  |    3     |   |
| | Total  |  | Tersedia |  | Dipinjam |   |
| +--------+  +----------+  +----------+   |
| +--------------------------------------+ |
| | Proyektor Epson      [Tersedia]  (:) | |
| | Kode: PRJ-001                        | |
| | Kategori: Proyektor                  | |
| +--------------------------------------+ |
| +--------------------------------------+ |
| | Kabel HDMI 5m        [Dipinjam]  (:) | |
| | Kode: KBL-003                        | |
| | Kategori: Kabel                      | |
| +--------------------------------------+ |
|                        [+ Tambah Barang] |
+------------------------------------------+
| [Inv*] [Kat]  [Pmj]   [Pinjam] [Riwayat] |
+------------------------------------------+
```

### Tab 2 — Kategori (`CategoryPage`)
Informasi paling penting: **nama kategori** dan **jumlah barang** yang terhubung.
```text
+------------------------------------------+
| Kelola Kategori                          |
+------------------------------------------+
| +--------------------------------------+ |
| | [Icon] Proyektor            [✏️] [🗑️] | |
| |        4 barang                      | |
| +--------------------------------------+ |
| +--------------------------------------+ |
| | [Icon] Kabel                [✏️] [🗑️] | |
| |        3 barang                      | |
| +--------------------------------------+ |
|                      [+ Tambah Kategori] |
+------------------------------------------+
| [Inv]  [Kat*] [Pmj]   [Pinjam] [Riwayat] |
+------------------------------------------+
```

### Tab 3 — Peminjam (`BorrowersPage`)
Informasi paling penting: **nama lengkap** dan **NPM** peminjam.
```text
+------------------------------------------+
| Data peminjam                            |
+------------------------------------------+
| +--------------------------------------+ |
| | (👤) Siti Aisyah                 (:) | |
| |      NPM: 230810701001               | |
| +--------------------------------------+ |
| +--------------------------------------+ |
| | (👤) Budi Santoso                (:) | |
| |      NPM: 230810701002               | |
| +--------------------------------------+ |
|                              [+ Tambah]  |
+------------------------------------------+
| [Inv]  [Kat]  [Pmj*]  [Pinjam] [Riwayat] |
+------------------------------------------+
```

### Tab 4 — Pinjam (`NewLoanPage`)
Informasi paling penting: **pilihan peminjam**, **barang tersedia**, dan **rentang tanggal pinjam**.
```text
+------------------------------------------+
| Peminjaman barang                        |
+------------------------------------------+
| +--------------------------------------+ |
| | Detail Peminjaman                    | |
| | [ Peminjam (Nama & NPM ellipsis) v ] | |
| | [ Barang tersedia (ellipsis)     v ] | |
| +--------------------------------------+ |
| +--------------------------------------+ |
| | Jadwal Peminjaman                    | |
| | [ Tanggal pinjam (YYYY-MM-DD)   📅 ] | |
| | [ Batas pengembalian            📅 ] | |
| +--------------------------------------+ |
| [ 💾 Simpan peminjaman                 ] |
+------------------------------------------+
| [Inv]  [Kat]  [Pmj]   [Pinjam*][Riwayat] |
+------------------------------------------+
```

### Tab 5 — Riwayat (`LoanHistoryPage`)
Informasi paling penting: **status pinjaman** (`Dipinjam`/`Kembali`), **identitas barang & peminjam**, serta tombol **Kembalikan** pada pinjaman aktif.
```text
+------------------------------------------+
| Riwayat peminjaman                       |
+------------------------------------------+
| +--------------------------------------+ |
| | Proyektor Epson           [Dipinjam] | |
| | Kode barang: PRJ-001                 | |
| | Peminjam: Siti Aisyah (230810701001) | |
| | ------------------------------------ | |
| | Tanggal pinjam: 2026-12-08           | |
| | Batas pengembalian: 2026-12-10       | |
| | Tanggal kembali: -                   | |
| |                      [↩ Kembalikan]  | |
| +--------------------------------------+ |
| +--------------------------------------+ |
| | Kabel HDMI 5m              [Kembali] | |
| | ...                                  | |
| +--------------------------------------+ |
+------------------------------------------+
| [Inv]  [Kat]  [Pmj]   [Pinjam][Riwayat*] |
+------------------------------------------+
```

---

## 3. Alur Utama Pengguna
1. **Tambah / Edit / Hapus Kategori:** Tab `Kategori` -> FAB `Tambah Kategori` (dialog `_CategoryFormDialog`) -> simpan -> daftar termuat ulang + SnackBar. Edit tanpa perubahan menampilkan `"Tidak ada perubahan untuk disimpan."` dan tetap di dialog. Hapus meminta konfirmasi dan menolak kategori yang masih dipakai barang.
2. **Tambah / Edit / Hapus Barang:** Tab `Inventaris` -> FAB `Tambah Barang` atau ketuk item / menu `Edit` -> `ItemFormPage` (dengan tombol `+` tambah kategori cepat) -> simpan -> kembali ke daftar + SnackBar. Edit tanpa perubahan tetap di form dengan pesan no-op. Hapus meminta konfirmasi dan menolak barang yang sedang dipinjam atau punya riwayat.
3. **Tambah / Edit / Hapus Peminjam:** Tab `Peminjam` -> FAB `Tambah` atau menu `Ubah` -> `_BorrowerFormDialog` (validasi huruf/tanda baca nama & angka 0–9 NPM) -> simpan -> dialog menutup mulus + daftar termuat ulang + SnackBar.
4. **Buat Peminjaman:** Tab `Pinjam` -> pilih peminjam & barang tersedia -> pilih `Tanggal pinjam` & `Batas pengembalian` via `DatePicker` -> `Simpan peminjaman` -> SnackBar sukses + daftar barang tersedia diperbarui.
5. **Pengembalian Barang:** Tab `Riwayat` -> ketuk `Kembalikan` pada kartu berstatus `Dipinjam` -> pilih `Tanggal kembali` (>= tanggal pinjam) -> status berubah menjadi `Kembali` + SnackBar umpan balik.

---

## 4. Tampilan Kondisi Khusus (States)
- **Kondisi Kosong (Empty State):** `EmptyStateView` menampilkan ikon dalam wadah lingkaran lembut berlatar `primaryContainer`, judul tegas, deskripsi singkat berpusat, dan tombol aksi opsional bila relevan (dibungkus `SingleChildScrollView` agar aman saat keyboard terbuka).
- **Memuat Data (Loading):** `LoadingStateView` menampilkan `CircularProgressIndicator` terpusat dengan teks singkat (`Memuat data...`).
- **Gagal Memuat (Error):** `ErrorStateView` menampilkan ikon peringatan lembut, pesan error yang mudah dibaca, serta tombol `Coba Lagi`.
- **Berhasil Menyimpan / Mengembalikan:** Floating `SnackBar` berkontras tinggi dengan ikon centang (`Icons.check_circle_outline`) dan umpan balik haptik ringan (`HapticFeedback.lightImpact()`).
- **Validasi Form & No-op Edit:** Pesan error bahasa Indonesia langsung di bawah field (`TextFormField.validator`) atau di dalam dialog/SnackBar (`"Tidak ada perubahan untuk disimpan."`), tanpa menutup form.

---

## 5. Catatan Responsif iPhone & Aksesibilitas
- **Layar iPhone kecil (375×667 / SE):** Semua form dan dialog memakai `SingleChildScrollView` atau `ListView`; dropdown memakai `isExpanded: true` + `selectedItemBuilder` 1 baris `TextOverflow.ellipsis` agar ikon dropdown tidak pernah terdorong keluar.
- **Nama / NPM panjang:** Daftar item & kartu riwayat memakai `Expanded` pada baris judul berdampingan dengan badge status, serta jarak horizontal `8px`.
- **Keyboard terbuka:** Konten empty/error state dan `AlertDialog` dapat digulir vertikal sehingga tidak terjadi `BOTTOM OVERFLOWED`.
- **Ukuran teks besar (Dynamic Type):** Baris filter kategori memakai `SingleChildScrollView` horizontal tanpa tinggi tetap (`SizedBox(height: 44)` dihapus), dan label ringkasan memakai `maxLines: 1` + `ellipsis`.
- **SafeArea & Reduce Motion:** Navigasi bawah memakai `NavigationBar` yang menghormati *home indicator* iPhone; seluruh animasi transisi memeriksa `MediaQuery.disableAnimationsOf(context)` sehingga durasi otomatis menjadi `Duration.zero` saat *Reduce Motion* aktif.
