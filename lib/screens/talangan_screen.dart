import 'package:flutter/material.dart';
import '../data/petty_cash_store.dart';
import '../utils/formatters.dart';
import '../widgets/transaction_badge.dart';
import '../widgets/transaction_sheets.dart';

class TalanganScreen extends StatelessWidget {
  const TalanganScreen({super.key, required this.store});

  final PettyCashStore store;

  Future<void> _confirmReimburse(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ganti Talangan Pribadi'),
        content: Text(
          'Total talangan pribadimu sebesar ${formatRupiah(store.unreimbursedPersonalTotal)}. '
          'Uang penggantinya diambil dari mana?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          OutlinedButton(
            onPressed: () async {
              await store.reimburseAllPersonal(payFromOfficeCash: false);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Langsung dari Finance'),
          ),
          FilledButton(
            onPressed: () async {
              await store.reimburseAllPersonal(payFromOfficeCash: true);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Ambil dari Kas Kantor'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = store.s;
    final items = store.unreimbursedPersonalExpenses;
    final total = store.unreimbursedPersonalTotal;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        Card(
          elevation: 0,
          color: total > 0
              ? Theme.of(context).colorScheme.errorContainer
              : Theme.of(context).colorScheme.surfaceContainerHighest,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.personalAdvanceTitle),
                const SizedBox(height: 8),
                Text(
                  formatRupiah(total),
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                if (total > 0) ...[
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () => _confirmReimburse(context),
                    icon: const Icon(Icons.check_circle_outline),
                    label: Text(
                      s.isEn ? 'Mark as Reimbursed' : 'Tandai Sudah Diganti',
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          s.isEn
              ? 'Personal Advance Details'
              : 'Rincian Pengeluaran Pakai Uang Pribadi',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        if (items.isEmpty)
          Card(
            elevation: 0,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                s.allClear,
                textAlign: TextAlign.center,
              ),
            ),
          )
        else
          ...items.map(
            (tx) => Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                onTap: () => showTransactionDetailSheet(context, store, tx),
                leading: TransactionBadgeAvatar(type: tx.type),
                title: Text(tx.note),
                subtitle: Text(
                  '${tx.category} • ${formatShortDate(tx.createdAt)}',
                ),
                trailing: Text(
                  formatRupiah(tx.amount),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
