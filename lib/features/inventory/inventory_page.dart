import 'package:flutter/material.dart';

import '../../data/inventory_dao.dart';
import 'category_page.dart';
import 'item_form_page.dart';

class InventoryPage extends StatefulWidget {
  const InventoryPage({
    super.key,
    this.dao,
  });

  final InventoryDao? dao;

  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> {
  late final InventoryDao _dao;
  final TextEditingController _searchController = TextEditingController();

  List<Kategori> _categories = [];
  List<Barang> _items = [];
  int? _selectedCategoryId;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _dao = widget.dao ?? InventoryDao();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final categories = await _dao.getAllKategori();
      if (_selectedCategoryId != null &&
          !categories.any((c) => c.id == _selectedCategoryId)) {
        _selectedCategoryId = null;
      }
      final items = await _dao.getAllBarang(
        query: _searchController.text,
        kategoriId: _selectedCategoryId,
      );
      if (!mounted) return;
      setState(() {
        _categories = categories;
        _items = items;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal memuat data inventaris: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _openCategoryPage() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CategoryPage(dao: _dao),
      ),
    );
    if (!mounted) return;
    await _loadData();
  }

  Future<void> _openItemForm({Barang? existingBarang}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ItemFormPage(
          existingBarang: existingBarang,
          dao: _dao,
        ),
      ),
    );
    if (!mounted) return;
    if (saved == true) {
      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            existingBarang == null
                ? 'Barang berhasil ditambahkan.'
                : 'Barang berhasil diperbarui.',
          ),
        ),
      );
    } else {
      await _loadData();
    }
  }

  Future<void> _confirmDeleteItem(Barang barang) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus Barang'),
          content: Text(
            'Apakah Anda yakin ingin menghapus "${barang.nama}" (${barang.kode})?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(dialogContext).colorScheme.error,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true) return;

    try {
      await _dao.deleteBarang(barang.id!);
      if (!mounted) return;
      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Barang berhasil dihapus.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalBarang = _items.length;
    final sedangDipinjam = _items.where((item) => item.sedangDipinjam).length;
    final tersedia = totalBarang - sedangDipinjam;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Inventaris Kelas'),
        actions: [
          IconButton(
            tooltip: 'Kelola Kategori',
            onPressed: _openCategoryPage,
            icon: const Icon(Icons.category_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Cari nama atau kode barang...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        tooltip: 'Bersihkan pencarian',
                        onPressed: () {
                          _searchController.clear();
                          _loadData();
                        },
                        icon: const Icon(Icons.clear),
                      )
                    : null,
                border: const OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (_) => _loadData(),
            ),
          ),
          if (_categories.isNotEmpty)
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: const Text('Semua'),
                      selected: _selectedCategoryId == null,
                      onSelected: (_) {
                        setState(() => _selectedCategoryId = null);
                        _loadData();
                      },
                    ),
                  ),
                  ..._categories.map(
                    (kategori) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(kategori.nama),
                        selected: _selectedCategoryId == kategori.id,
                        onSelected: (_) {
                          setState(() {
                            _selectedCategoryId =
                                _selectedCategoryId == kategori.id
                                    ? null
                                    : kategori.id;
                          });
                          _loadData();
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Row(
              children: [
                _SummaryPill(
                  label: 'Total',
                  value: '$totalBarang',
                  color: Theme.of(context).colorScheme.primaryContainer,
                  textColor: Theme.of(context).colorScheme.onPrimaryContainer,
                ),
                const SizedBox(width: 8),
                _SummaryPill(
                  label: 'Tersedia',
                  value: '$tersedia',
                  color: Colors.green.shade100,
                  textColor: Colors.green.shade900,
                ),
                const SizedBox(width: 8),
                _SummaryPill(
                  label: 'Dipinjam',
                  value: '$sedangDipinjam',
                  color: Colors.orange.shade100,
                  textColor: Colors.orange.shade900,
                ),
              ],
            ),
          ),
          Expanded(child: _buildListBody()),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'inventory_fab',
        onPressed: () => _openItemForm(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Barang'),
      ),
    );
  }

  Widget _buildListBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _loadData,
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (_items.isEmpty) {
      final hasFilter =
          _searchController.text.trim().isNotEmpty || _selectedCategoryId != null;
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.inventory_2_outlined,
                size: 64,
                color: Theme.of(context).colorScheme.outline,
              ),
              const SizedBox(height: 12),
              Text(
                hasFilter ? 'Barang tidak ditemukan' : 'Belum ada data barang',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                hasFilter
                    ? 'Coba ubah kata kunci pencarian atau filter kategori.'
                    : _categories.isEmpty
                        ? 'Mulai dengan menambahkan kategori, lalu tambahkan barang inventaris.'
                        : 'Tekan tombol Tambah Barang untuk mencatat inventaris kelas.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
              if (!hasFilter && _categories.isEmpty) ...[
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: _openCategoryPage,
                  icon: const Icon(Icons.category_outlined),
                  label: const Text('Kelola Kategori'),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
        itemCount: _items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final barang = _items[index];
          return Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              title: Row(
                children: [
                  Expanded(
                    child: Text(
                      barang.nama,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _StatusBadge(sedangDipinjam: barang.sedangDipinjam),
                ],
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Kode: ${barang.kode}'),
                    Text('Kategori: ${barang.kategoriNama}'),
                  ],
                ),
              ),
              trailing: PopupMenuButton<String>(
                onSelected: (value) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (!mounted) return;
                    if (value == 'edit') {
                      _openItemForm(existingBarang: barang);
                    } else if (value == 'delete') {
                      _confirmDeleteItem(barang);
                    }
                  });
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.edit_outlined),
                      title: Text('Edit'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        Icons.delete_outline,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      title: Text(
                        'Hapus',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              onTap: () => _openItemForm(existingBarang: barang),
            ),
          );
        },
      ),
    );
  }
}

class _SummaryPill extends StatelessWidget {
  const _SummaryPill({
    required this.label,
    required this.value,
    required this.color,
    required this.textColor,
  });

  final String label;
  final String value;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: textColor,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: textColor,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.sedangDipinjam});

  final bool sedangDipinjam;

  @override
  Widget build(BuildContext context) {
    final backgroundColor =
        sedangDipinjam ? Colors.orange.shade100 : Colors.green.shade100;
    final textColor =
        sedangDipinjam ? Colors.orange.shade900 : Colors.green.shade900;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        sedangDipinjam ? 'Dipinjam' : 'Tersedia',
        style: TextStyle(
          color: textColor,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
