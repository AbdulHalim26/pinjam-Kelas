import 'package:flutter/material.dart';

import '../../core/widgets/ui_components.dart';
import '../../data/loan_dao.dart';

class LoanHistoryPage extends StatefulWidget {
  const LoanHistoryPage({super.key, required this.dao});

  final LoanDao dao;

  @override
  State<LoanHistoryPage> createState() => _LoanHistoryPageState();
}

class _LoanHistoryPageState extends State<LoanHistoryPage> {
  late Future<List<Map<String, Object?>>> _history;
  final Set<int> _returningLoanIds = {};

  @override
  void initState() {
    super.initState();
    _history = widget.dao.getLoanHistory();
  }

  Future<void> _reload() async {
    setState(() {
      _history = widget.dao.getLoanHistory();
    });
    await _history;
  }

  Future<void> _returnLoan(Map<String, Object?> loan) async {
    final now = DateTime.now();
    final firstDate = DateTime.parse(loan['tanggal_pinjam']! as String);
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: now.isBefore(firstDate) ? firstDate : now,
      firstDate: firstDate,
      lastDate: DateTime(2100),
    );
    if (pickedDate == null || !mounted) return;
    final returnedAt =
        '${pickedDate.year.toString().padLeft(4, '0')}-'
        '${pickedDate.month.toString().padLeft(2, '0')}-'
        '${pickedDate.day.toString().padLeft(2, '0')}';
    final loanId = loan['id']! as int;
    setState(() => _returningLoanIds.add(loanId));

    try {
      await widget.dao.returnLoan(loanId: loanId, returnedAt: returnedAt);
      await _reload();
      if (mounted) {
        showFeedbackSnackBar(context, 'Barang berhasil dikembalikan.');
      }
    } catch (error) {
      if (mounted) {
        showFeedbackSnackBar(
          context,
          'Gagal memproses pengembalian: $error',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _returningLoanIds.remove(loanId));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat peminjaman')),
      body: FutureBuilder<List<Map<String, Object?>>>(
        future: _history,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return ErrorStateView(
              message: 'Gagal memuat riwayat: ${snapshot.error}',
              retryLabel: 'Coba lagi',
              onRetry: _reload,
            );
          }

          final loans = snapshot.data!;
          if (loans.isEmpty) {
            return const EmptyStateView(
              icon: Icons.history_rounded,
              title: 'Belum ada riwayat peminjaman.',
              subtitle:
                  'Transaksi peminjaman dan pengembalian barang akan tercatat di sini.',
            );
          }

          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: loans.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) => AnimatedEntrance(
                child: _LoanCard(
                  loan: loans[index],
                  isReturning: _returningLoanIds.contains(
                    loans[index]['id']! as int,
                  ),
                  onReturn: () => _returnLoan(loans[index]),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _LoanCard extends StatelessWidget {
  const _LoanCard({
    required this.loan,
    required this.isReturning,
    required this.onReturn,
  });

  final Map<String, Object?> loan;
  final bool isReturning;
  final VoidCallback onReturn;

  @override
  Widget build(BuildContext context) {
    final returnedAt = loan['tanggal_kembali'] as String?;
    final isActive = returnedAt == null;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    loan['barang_nama']! as String,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
                const SizedBox(width: 8),
                AnimatedSwitcher(
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 200),
                  child: StatusPill(
                    key: ValueKey(isActive),
                    label: isActive ? 'Dipinjam' : 'Kembali',
                    isWarning: isActive,
                    icon: isActive ? Icons.pending_outlined : Icons.check,
                  ),
                ),
              ],
            ),
            Text('Kode barang: ${loan['barang_kode']}'),
            const SizedBox(height: 8),
            Text('Peminjam: ${loan['peminjam_nama']}'),
            Text('NPM: ${loan['peminjam_npm']}'),
            const Divider(height: 24),
            Text('Tanggal pinjam: ${loan['tanggal_pinjam']}'),
            Text('Batas pengembalian: ${loan['batas_pengembalian']}'),
            Text('Tanggal kembali: ${returnedAt ?? '-'}'),
            if (returnedAt == null) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.tonalIcon(
                  onPressed: isReturning ? null : onReturn,
                  icon: isReturning
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.assignment_return),
                  label: Text(isReturning ? 'Memproses...' : 'Kembalikan'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
