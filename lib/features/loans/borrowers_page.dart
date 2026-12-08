import 'package:material_ui/material_ui.dart';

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
    setState(() {
      _borrowers = widget.dao.getBorrowers();
    });
    await _borrowers;
  }

  Future<void> _showBorrowerForm([Map<String, Object?>? borrower]) async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(
      text: borrower?['nama'] as String? ?? '',
    );
    final npmController = TextEditingController(
      text: borrower?['npm'] as String? ?? '',
    );

    final values = await showDialog<(String, String)>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(borrower == null ? 'Tambah peminjam' : 'Ubah peminjam'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Nama'),
                textCapitalization: TextCapitalization.words,
                validator: _requiredValidator,
              ),
              TextFormField(
                controller: npmController,
                decoration: const InputDecoration(labelText: 'NPM'),
                validator: _requiredValidator,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(
                  context,
                  (nameController.text.trim(), npmController.text.trim()),
                );
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    nameController.dispose();
    npmController.dispose();
    if (values == null || !mounted) return;

    try {
      if (borrower == null) {
        await widget.dao.insertBorrower(name: values.$1, npm: values.$2);
      } else {
        await widget.dao.updateBorrower(
          id: borrower['id']! as int,
          name: values.$1,
          npm: values.$2,
        );
      }
      await _reload();
    } catch (error) {
      if (mounted) _showError(error);
    }
  }

  String? _requiredValidator(String? value) {
    if (value == null || value.trim().isEmpty) return 'Wajib diisi';
    return null;
  }

  Future<void> _deleteBorrower(Map<String, Object?> borrower) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus peminjam?'),
        content: Text('Hapus ${borrower['nama']} dari daftar peminjam?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (shouldDelete != true || !mounted) return;

    try {
      await widget.dao.deleteBorrower(borrower['id']! as int);
      await _reload();
    } catch (error) {
      if (mounted) _showError(error);
    }
  }

  void _showError(Object error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Gagal memproses peminjam: $error')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Data peminjam')),
      floatingActionButton: FloatingActionButton.extended(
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
            return _LoadError(message: '${snapshot.error}', onRetry: _reload);
          }

          final borrowers = snapshot.data!;
          if (borrowers.isEmpty) {
            return const Center(child: Text('Belum ada data peminjam.'));
          }

          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
              itemCount: borrowers.length,
              itemBuilder: (context, index) {
                final borrower = borrowers[index];
                return Card(
                  child: ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.person)),
                    title: Text(borrower['nama']! as String),
                    subtitle: Text('NPM: ${borrower['npm']}'),
                    trailing: PopupMenuButton<String>(
                      onSelected: (action) {
                        if (action == 'edit') _showBorrowerForm(borrower);
                        if (action == 'delete') _deleteBorrower(borrower);
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(value: 'edit', child: Text('Ubah')),
                        PopupMenuItem(value: 'delete', child: Text('Hapus')),
                      ],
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

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Gagal memuat data: $message', textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ],
        ),
      ),
    );
  }
}
