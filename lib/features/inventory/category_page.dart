import 'package:flutter/material.dart';

import '../../core/widgets/ui_components.dart';
import '../../data/inventory_dao.dart';

class CategoryPage extends StatefulWidget {
  const CategoryPage({
    super.key,
    this.dao,
  });

  final InventoryDao? dao;

  @override
  State<CategoryPage> createState() => _CategoryPageState();
}

class _CategoryPageState extends State<CategoryPage> {
  late final InventoryDao _dao;
  List<Kategori> _categories = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _dao = widget.dao ?? InventoryDao();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final data = await _dao.getAllKategori();
      if (!mounted) return;
      setState(() {
        _categories = data;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal memuat kategori: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _showCategoryFormDialog({Kategori? existing}) async {
    final isEdit = existing != null;

    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _CategoryFormDialog(
        dao: _dao,
        existing: existing,
      ),
    );

    if (!mounted) return;
    if (saved == true) {
      await _loadCategories();
      if (!mounted) return;
      showFeedbackSnackBar(
        context,
        isEdit
            ? 'Kategori berhasil diperbarui.'
            : 'Kategori berhasil ditambahkan.',
      );
    }
  }

  Future<void> _confirmDeleteCategory(Kategori kategori) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus Kategori'),
          content: Text(
            'Apakah Anda yakin ingin menghapus kategori "${kategori.nama}"?',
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
      await _dao.deleteKategori(kategori.id!);
      if (!mounted) return;
      await _loadCategories();
      if (!mounted) return;
      showFeedbackSnackBar(context, 'Kategori berhasil dihapus.');
    } catch (e) {
      if (!mounted) return;
      showFeedbackSnackBar(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Kategori'),
      ),
      body: _buildBody(),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'category_fab',
        onPressed: () => _showCategoryFormDialog(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Kategori'),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return ErrorStateView(
        message: _errorMessage!,
        onRetry: _loadCategories,
      );
    }

    if (_categories.isEmpty) {
      return const EmptyStateView(
        icon: Icons.category_outlined,
        title: 'Belum ada kategori',
        subtitle:
            'Tambahkan kategori terlebih dahulu agar barang dapat dikelompokkan.',
      );
    }

    return RefreshIndicator(
      onRefresh: _loadCategories,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
        itemCount: _categories.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final kategori = _categories[index];
          return AnimatedEntrance(
            child: Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor:
                      Theme.of(context).colorScheme.primaryContainer,
                  child: Icon(
                    Icons.category_outlined,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                title: Text(
                  kategori.nama,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text('${kategori.jumlahBarang} barang'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Edit kategori',
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () =>
                          _showCategoryFormDialog(existing: kategori),
                    ),
                    IconButton(
                      tooltip: 'Hapus kategori',
                      icon: Icon(
                        Icons.delete_outline,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      onPressed: () => _confirmDeleteCategory(kategori),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CategoryFormDialog extends StatefulWidget {
  const _CategoryFormDialog({
    required this.dao,
    this.existing,
  });

  final InventoryDao dao;
  final Kategori? existing;

  @override
  State<_CategoryFormDialog> createState() => _CategoryFormDialogState();
}

class _CategoryFormDialogState extends State<_CategoryFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;
  bool _isSubmitting = false;
  String? _errorText;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.existing?.nama ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    if (!_formKey.currentState!.validate()) return;

    final trimmed = _controller.text.trim();
    if (_isEdit && trimmed == widget.existing!.nama.trim()) {
      setState(() {
        _errorText = 'Tidak ada perubahan untuk disimpan.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });

    try {
      if (_isEdit) {
        await widget.dao.updateKategori(widget.existing!.id!, trimmed);
      } else {
        await widget.dao.insertKategori(trimmed);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorText = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isEdit ? 'Edit Kategori' : 'Tambah Kategori'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _controller,
                autofocus: true,
                enabled: !_isSubmitting,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Nama Kategori',
                  hintText: 'Contoh: Proyektor, Kabel, Audio',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Nama kategori wajib diisi';
                  }
                  return null;
                },
                onChanged: (_) {
                  if (_errorText != null) {
                    setState(() => _errorText = null);
                  }
                },
                onFieldSubmitted: (_) => _submit(),
              ),
              if (_errorText != null) ...[
                const SizedBox(height: 8),
                Text(
                  _errorText!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontSize: 12,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed:
              _isSubmitting ? null : () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _isSubmitting ? null : _submit,
          child: Text(_isEdit ? 'Simpan' : 'Tambah'),
        ),
      ],
    );
  }
}
