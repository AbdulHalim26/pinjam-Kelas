import 'package:flutter/material.dart';

import '../../core/branding/pinjam_kelas_logo.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/ui_components.dart';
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
      showFeedbackSnackBar(
        context,
        existingBarang == null
            ? 'Barang berhasil ditambahkan.'
            : 'Barang berhasil diperbarui.',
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
      showFeedbackSnackBar(context, 'Barang berhasil dihapus.');
    } catch (e) {
      if (!mounted) return;
      showFeedbackSnackBar(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalBarang = _items.length;
    final sedangDipinjam = _items.where((item) => item.sedangDipinjam).length;
    final tersedia = totalBarang - sedangDipinjam;

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            PinjamKelasLogoIcon(size: 30),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Inventaris Kelas',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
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
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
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
                  color: AppColors.availableBg,
                  textColor: AppColors.availableFg,
                ),
                const SizedBox(width: 8),
                _SummaryPill(
                  label: 'Dipinjam',
                  value: '$sedangDipinjam',
                  color: AppColors.loanedBg,
                  textColor: AppColors.loanedFg,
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
      return ErrorStateView(
        message: _errorMessage!,
        onRetry: _loadData,
      );
    }

    if (_items.isEmpty) {
      final hasFilter =
          _searchController.text.trim().isNotEmpty || _selectedCategoryId != null;
      return EmptyStateView(
        icon: Icons.inventory_2_outlined,
        title: hasFilter ? 'Barang tidak ditemukan' : 'Belum ada data barang',
        subtitle: hasFilter
            ? 'Coba ubah kata kunci pencarian atau filter kategori.'
            : _categories.isEmpty
                ? 'Mulai dengan menambahkan kategori, lalu tambahkan barang inventaris.'
                : 'Tekan tombol Tambah Barang untuk mencatat inventaris kelas.',
        action: (!hasFilter && _categories.isEmpty)
            ? OutlinedButton.icon(
                onPressed: _openCategoryPage,
                icon: const Icon(Icons.category_outlined),
                label: const Text('Kelola Kategori'),
              )
            : null,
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
          return AnimatedEntrance(
            child: Card(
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
                    StatusPill(
                      label: barang.sedangDipinjam ? 'Dipinjam' : 'Tersedia',
                      isWarning: barang.sedangDipinjam,
                    ),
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
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            AnimatedSwitcher(
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              child: Text(
                value,
                key: ValueKey(value),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: textColor,
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: textColor,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
