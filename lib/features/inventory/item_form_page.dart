import 'package:flutter/material.dart';

import '../../core/widgets/ui_components.dart';
import '../../data/inventory_dao.dart';

class ItemFormPage extends StatefulWidget {
  const ItemFormPage({
    super.key,
    this.existingBarang,
    this.dao,
  });

  final Barang? existingBarang;
  final InventoryDao? dao;

  @override
  State<ItemFormPage> createState() => _ItemFormPageState();
}

class _ItemFormPageState extends State<ItemFormPage> {
  late final InventoryDao _dao;
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _namaController;
  late final TextEditingController _kodeController;

  List<Kategori> _categories = [];
  int? _selectedKategoriId;
  bool _isLoadingCategories = true;
  bool _isSaving = false;

  bool get _isEdit => widget.existingBarang != null;

  @override
  void initState() {
    super.initState();
    _dao = widget.dao ?? InventoryDao();
    _namaController = TextEditingController(
      text: widget.existingBarang?.nama ?? '',
    );
    _kodeController = TextEditingController(
      text: widget.existingBarang?.kode ?? '',
    );
    _selectedKategoriId = widget.existingBarang?.kategoriId;
    _loadCategories();
  }

  @override
  void dispose() {
    _namaController.dispose();
    _kodeController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories({int? selectId}) async {
    if (!mounted) return;
    setState(() => _isLoadingCategories = true);
    try {
      final categories = await _dao.getAllKategori();
      if (!mounted) return;

      int? nextSelected = selectId ?? _selectedKategoriId;
      final exists = categories.any((c) => c.id == nextSelected);
      if (!exists) {
        nextSelected = categories.isNotEmpty ? categories.first.id : null;
      }

      setState(() {
        _categories = categories;
        _selectedKategoriId = nextSelected;
        _isLoadingCategories = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoadingCategories = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memuat kategori: $e')),
      );
    }
  }

  Future<void> _addQuickCategory() async {
    final newId = await showDialog<int>(
      context: context,
      builder: (_) => _QuickCategoryDialog(dao: _dao),
    );

    if (!mounted) return;
    if (newId != null) {
      await _loadCategories(selectId: newId);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedKategoriId == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Pilih kategori terlebih dahulu.')),
        );
      return;
    }

    final trimmedNama = _namaController.text.trim();
    final trimmedKode = _kodeController.text.trim();

    if (_isEdit) {
      final existing = widget.existingBarang!;
      if (trimmedNama == existing.nama.trim() &&
          trimmedKode == existing.kode.trim() &&
          _selectedKategoriId == existing.kategoriId) {
        showFeedbackSnackBar(
          context,
          'Tidak ada perubahan untuk disimpan.',
          icon: Icons.info_outline,
        );
        return;
      }
    }

    setState(() => _isSaving = true);
    try {
      if (_isEdit) {
        await _dao.updateBarang(
          id: widget.existingBarang!.id!,
          nama: trimmedNama,
          kode: trimmedKode,
          kategoriId: _selectedKategoriId!,
        );
      } else {
        await _dao.insertBarang(
          nama: trimmedNama,
          kode: trimmedKode,
          kategoriId: _selectedKategoriId!,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit Barang' : 'Tambah Barang'),
      ),
      body: _isLoadingCategories
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _namaController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Nama Barang',
                        hintText: 'Contoh: Proyektor Epson EB-X500',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Nama barang wajib diisi';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _kodeController,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Kode Barang',
                        hintText: 'Contoh: PRJ-001',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Kode barang wajib diisi';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    if (_categories.isEmpty)
                      Card(
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Belum ada kategori barang.',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Tambahkan minimal satu kategori sebelum menyimpan barang.',
                              ),
                              const SizedBox(height: 12),
                              FilledButton.icon(
                                onPressed: _addQuickCategory,
                                icon: const Icon(Icons.add),
                                label: const Text('Buat Kategori Baru'),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<int>(
                              key: ValueKey(_selectedKategoriId),
                              initialValue: _selectedKategoriId,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Kategori',
                                border: OutlineInputBorder(),
                              ),
                              selectedItemBuilder: (context) => _categories
                                  .map(
                                    (kategori) => Align(
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        kategori.nama,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        softWrap: false,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              items: _categories
                                  .map(
                                    (kategori) => DropdownMenuItem<int>(
                                      value: kategori.id,
                                      child: Text(
                                        kategori.nama,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) {
                                setState(() => _selectedKategoriId = value);
                              },
                              validator: (value) {
                                if (value == null) {
                                  return 'Kategori wajib dipilih';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: IconButton.filledTonal(
                              tooltip: 'Tambah kategori baru',
                              onPressed: _addQuickCategory,
                              icon: const Icon(Icons.add),
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed:
                          (_isSaving || _categories.isEmpty) ? null : _save,
                      icon: _isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.save_outlined),
                      label: Text(_isEdit ? 'Simpan Perubahan' : 'Simpan Barang'),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _QuickCategoryDialog extends StatefulWidget {
  const _QuickCategoryDialog({required this.dao});

  final InventoryDao dao;

  @override
  State<_QuickCategoryDialog> createState() => _QuickCategoryDialogState();
}

class _QuickCategoryDialogState extends State<_QuickCategoryDialog> {
  final _formKey = GlobalKey<FormState>();
  final _controller = TextEditingController();
  bool _isSubmitting = false;
  String? _errorText;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });

    try {
      final id = await widget.dao.insertKategori(_controller.text);
      if (!mounted) return;
      Navigator.of(context).pop(id);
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
      title: const Text('Tambah Kategori Baru'),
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
                  hintText: 'Contoh: Proyektor',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Nama kategori wajib diisi';
                  }
                  return null;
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
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _isSubmitting ? null : _submit,
          child: const Text('Tambah'),
        ),
      ],
    );
  }
}
