import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/widgets/ui_components.dart';
import '../../data/loan_dao.dart';

class BorrowersPage extends StatefulWidget {
  const BorrowersPage({super.key, required this.dao});

  final LoanDao dao;

  @override
  State<BorrowersPage> createState() => _BorrowersPageState();
}

class _BorrowersPageState extends State<BorrowersPage> {
  late Future<List<Map<String, Object?>>> _borrowers;

  @override
  void initState() {
    super.initState();
    _borrowers = widget.dao.getBorrowers();
  }

  Future<void> _reload() async {
    if (!mounted) return;
    setState(() {
      _borrowers = widget.dao.getBorrowers();
    });
    await _borrowers;
  }

  Future<void> _showBorrowerForm([Map<String, Object?>? borrower]) async {
    final isEdit = borrower != null;
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _BorrowerFormDialog(
        dao: widget.dao,
        borrower: borrower,
      ),
    );

    if (!mounted || saved != true) return;
    await _reload();
    if (!mounted) return;
    showFeedbackSnackBar(
      context,
      isEdit
          ? 'Peminjam berhasil diperbarui.'
          : 'Peminjam berhasil ditambahkan.',
    );
  }

  Future<void> _deleteBorrower(Map<String, Object?> borrower) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus peminjam?'),
        content: Text('Hapus ${borrower['nama']} dari daftar peminjam?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (shouldDelete != true || !mounted) return;

    try {
      await widget.dao.deleteBorrower(borrower['id']! as int);
      if (!mounted) return;
      await _reload();
      if (!mounted) return;
      showFeedbackSnackBar(context, 'Peminjam berhasil dihapus.');
    } catch (error) {
      if (mounted) _showError(error);
    }
  }

  void _showError(Object error) {
    showFeedbackSnackBar(
      context,
      'Gagal memproses peminjam: $error',
      isError: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Data peminjam')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'borrowers_fab',
        onPressed: _showBorrowerForm,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Tambah'),
      ),
      body: FutureBuilder<List<Map<String, Object?>>>(
        future: _borrowers,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return ErrorStateView(
              message: 'Gagal memuat data: ${snapshot.error}',
              retryLabel: 'Coba lagi',
              onRetry: _reload,
            );
          }

          final borrowers = snapshot.data!;
          if (borrowers.isEmpty) {
            return const EmptyStateView(
              icon: Icons.people_outline,
              title: 'Belum ada data peminjam.',
              subtitle:
                  'Tambahkan data mahasiswa atau dosen peminjam untuk memulai pencatatan.',
            );
          }

          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
              itemCount: borrowers.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final borrower = borrowers[index];
                return AnimatedEntrance(
                  child: Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor:
                            Theme.of(context).colorScheme.primaryContainer,
                        child: Icon(
                          Icons.person_outline,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      title: Text(
                        borrower['nama']! as String,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text('NPM: ${borrower['npm']}'),
                      trailing: PopupMenuButton<String>(
                        onSelected: (action) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (!mounted) return;
                            if (action == 'edit') _showBorrowerForm(borrower);
                            if (action == 'delete') _deleteBorrower(borrower);
                          });
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem(value: 'edit', child: Text('Ubah')),
                          PopupMenuItem(value: 'delete', child: Text('Hapus')),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _BorrowerFormDialog extends StatefulWidget {
  const _BorrowerFormDialog({
    required this.dao,
    this.borrower,
  });

  final LoanDao dao;
  final Map<String, Object?>? borrower;

  @override
  State<_BorrowerFormDialog> createState() => _BorrowerFormDialogState();
}

class _BorrowerFormDialogState extends State<_BorrowerFormDialog> {
  static final RegExp _allowedNameChars = RegExp(
    r"[\p{L}\s.'’-]",
    unicode: true,
  );
  static final RegExp _validNamePattern = RegExp(
    r"^[\p{L}\s.'’-]+$",
    unicode: true,
  );
  static final RegExp _hasLetterPattern = RegExp(r'\p{L}', unicode: true);
  static final RegExp _digitsOnlyPattern = RegExp(r'^[0-9]+$');

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _npmController;
  late final String _initialName;
  late final String _initialNpm;

  bool _isSubmitting = false;
  String? _feedbackText;

  bool get _isEdit => widget.borrower != null;

  @override
  void initState() {
    super.initState();
    _initialName = (widget.borrower?['nama'] as String? ?? '').trim();
    _initialNpm = (widget.borrower?['npm'] as String? ?? '').trim();
    _nameController = TextEditingController(text: _initialName);
    _npmController = TextEditingController(text: _initialNpm);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _npmController.dispose();
    super.dispose();
  }

  String? _validateName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Nama wajib diisi';
    }
    if (!_validNamePattern.hasMatch(trimmed) ||
        !_hasLetterPattern.hasMatch(trimmed)) {
      return 'Nama hanya boleh berisi huruf, spasi, titik, apostrof, atau tanda hubung';
    }
    return null;
  }

  String? _validateNpm(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'NPM wajib diisi';
    }
    if (!_digitsOnlyPattern.hasMatch(trimmed)) {
      return 'NPM hanya boleh berisi angka 0-9';
    }
    return null;
  }

  void _clearFeedback() {
    if (_feedbackText != null) {
      setState(() => _feedbackText = null);
    }
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    if (!_formKey.currentState!.validate()) return;

    final trimmedName = _nameController.text.trim();
    final trimmedNpm = _npmController.text.trim();

    if (_isEdit && trimmedName == _initialName && trimmedNpm == _initialNpm) {
      setState(() {
        _feedbackText = 'Tidak ada perubahan untuk disimpan.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _feedbackText = null;
    });

    try {
      if (_isEdit) {
        await widget.dao.updateBorrower(
          id: widget.borrower!['id']! as int,
          name: trimmedName,
          npm: trimmedNpm,
        );
      } else {
        await widget.dao.insertBorrower(
          name: trimmedName,
          npm: trimmedNpm,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _feedbackText = 'Gagal memproses peminjam: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isEdit ? 'Ubah peminjam' : 'Tambah peminjam'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _nameController,
                enabled: !_isSubmitting,
                decoration: const InputDecoration(labelText: 'Nama'),
                textCapitalization: TextCapitalization.words,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(_allowedNameChars),
                ],
                validator: _validateName,
                onChanged: (_) => _clearFeedback(),
              ),
              TextFormField(
                controller: _npmController,
                enabled: !_isSubmitting,
                decoration: const InputDecoration(labelText: 'NPM'),
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                ],
                validator: _validateNpm,
                onChanged: (_) => _clearFeedback(),
                onFieldSubmitted: (_) => _submit(),
              ),
              if (_feedbackText != null) ...[
                const SizedBox(height: 10),
                Text(
                  _feedbackText!,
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
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
