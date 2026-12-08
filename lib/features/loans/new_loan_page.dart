import 'package:material_ui/material_ui.dart';

import '../../data/loan_dao.dart';

class NewLoanPage extends StatefulWidget {
  const NewLoanPage({super.key, required this.dao});

  final LoanDao dao;

  @override
  State<NewLoanPage> createState() => _NewLoanPageState();
}

class _NewLoanPageState extends State<NewLoanPage> {
  final _formKey = GlobalKey<FormState>();
  final _loanDateController = TextEditingController();
  final _dueDateController = TextEditingController();
  List<Map<String, Object?>> _borrowers = [];
  List<Map<String, Object?>> _items = [];
  int? _borrowerId;
  int? _itemId;
  bool _loading = true;
  bool _saving = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadChoices();
  }

  @override
  void dispose() {
    _loanDateController.dispose();
    _dueDateController.dispose();
    super.dispose();
  }

  Future<void> _loadChoices() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final borrowers = await widget.dao.getBorrowers();
      final items = await widget.dao.getAvailableItems();
      if (!mounted) return;
      setState(() {
        _borrowers = borrowers;
        _items = items;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = '$error';
        _loading = false;
      });
    }
  }

  Future<void> _pickDate(TextEditingController controller) async {
    final initialDate = DateTime.tryParse(controller.text) ?? DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date == null) return;
    controller.text =
        '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  String? _validateDate(String? value) {
    if (value == null || value.isEmpty) return 'Pilih tanggal';
    final parsed = DateTime.tryParse(value);
    if (parsed == null || _dateString(parsed) != value) {
      return 'Format tanggal tidak valid';
    }
    return null;
  }

  String _dateString(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final loanDate = DateTime.parse(_loanDateController.text);
    final dueDate = DateTime.parse(_dueDateController.text);
    if (dueDate.isBefore(loanDate)) {
      _showMessage('Batas pengembalian tidak boleh sebelum tanggal pinjam.');
      return;
    }

    setState(() => _saving = true);
    try {
      await widget.dao.createLoan(
        itemId: _itemId!,
        borrowerId: _borrowerId!,
        loanDate: _loanDateController.text,
        dueDate: _dueDateController.text,
      );
      if (!mounted) return;
      _loanDateController.clear();
      _dueDateController.clear();
      setState(() {
        _borrowerId = null;
        _itemId = null;
      });
      _showMessage('Peminjaman berhasil disimpan.');
      await _loadChoices();
    } catch (error) {
      if (mounted) _showMessage('Gagal menyimpan peminjaman: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Peminjaman barang')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Gagal memuat pilihan: $_loadError',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: _loadChoices,
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
            )
          : _buildForm(),
    );
  }

  Widget _buildForm() {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          DropdownButtonFormField<int>(
            initialValue: _borrowerId,
            decoration: const InputDecoration(
              labelText: 'Peminjam',
              border: OutlineInputBorder(),
            ),
            items: _borrowers
                .map(
                  (borrower) => DropdownMenuItem(
                    value: borrower['id']! as int,
                    child: Text(
                      '${borrower['nama']} (${borrower['npm']})',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: _borrowers.isEmpty
                ? null
                : (value) => setState(() => _borrowerId = value),
            validator: (value) =>
                value == null ? 'Tambahkan atau pilih peminjam' : null,
          ),
          if (_borrowers.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('Belum ada data peminjam.'),
            ),
          const SizedBox(height: 16),
          DropdownButtonFormField<int>(
            initialValue: _itemId,
            decoration: const InputDecoration(
              labelText: 'Barang tersedia',
              border: OutlineInputBorder(),
            ),
            items: _items
                .map(
                  (item) => DropdownMenuItem(
                    value: item['id']! as int,
                    child: Text(
                      '${item['nama']} (${item['kode']})',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: _items.isEmpty
                ? null
                : (value) => setState(() => _itemId = value),
            validator: (value) =>
                value == null ? 'Tidak ada barang yang tersedia' : null,
          ),
          if (_items.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('Semua barang sedang dipinjam atau belum tersedia.'),
            ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _loanDateController,
            readOnly: true,
            decoration: const InputDecoration(
              labelText: 'Tanggal pinjam',
              border: OutlineInputBorder(),
              suffixIcon: Icon(Icons.calendar_today),
            ),
            onTap: () => _pickDate(_loanDateController),
            validator: _validateDate,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _dueDateController,
            readOnly: true,
            decoration: const InputDecoration(
              labelText: 'Batas pengembalian',
              border: OutlineInputBorder(),
              suffixIcon: Icon(Icons.event_available),
            ),
            onTap: () => _pickDate(_dueDateController),
            validator: _validateDate,
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _saving ? null : _submit,
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save),
            label: Text(_saving ? 'Menyimpan...' : 'Simpan peminjaman'),
          ),
        ],
      ),
    );
  }
}
