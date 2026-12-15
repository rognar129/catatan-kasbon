import 'package:flutter/material.dart';
import '../data/petty_cash_store.dart';
import '../models/petty_cash_models.dart';
import '../utils/formatters.dart';
import '../widgets/transaction_sheets.dart';

class KasbonScreen extends StatelessWidget {
  const KasbonScreen({super.key, required this.store});

  final PettyCashStore store;

  @override
  Widget build(BuildContext context) {
    final s = store.s;
    final kasbons = store.kasbons;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                s.teamKasbonTitle,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            FilledButton.icon(
              onPressed: () => showAddKasbonSheet(context, store),
              icon: const Icon(Icons.add),
              label: Text(s.giveKasbon),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (kasbons.isEmpty)
          Card(
            elevation: 0,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                s.noTransactions,
                textAlign: TextAlign.center,
              ),
            ),
          )
        else
          ...kasbons.map((item) => _KasbonCard(item: item, store: store)),
      ],
    );
  }
}

class _KasbonCard extends StatelessWidget {
  const _KasbonCard({required this.item, required this.store});

  final KasbonRecord item;
  final PettyCashStore store;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = store.s;
    final isActive = item.status == KasbonStatus.active;
    final hasPendingReturn = item.pendingChange > 0;

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => showKasbonDetailSheet(context, store, item),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      item.displayTarget,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Chip(
                    label: Text(
                      isActive
                          ? s.statusActive
                          : hasPendingReturn
                              ? s.statusPendingReturn
                              : s.statusSettled,
                    ),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (value) async {
                      if (value == 'detail') {
                        await showKasbonDetailSheet(context, store, item);
                      } else if (value == 'edit') {
                        await showEditKasbonSheet(context, store, item);
                      } else if (value == 'delete') {
                        await confirmDeleteKasbon(context, store, item);
                      }
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(value: 'detail', child: Text(s.detail)),
                      PopupMenuItem(value: 'edit', child: Text(s.edit)),
                      PopupMenuItem(value: 'delete', child: Text(s.delete)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(item.purpose),
              const SizedBox(height: 4),
              Text(
                formatShortDate(item.createdAt),
                style: theme.textTheme.bodySmall,
              ),
              const Divider(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(s.isEn ? 'Given' : 'Uang diberikan'),
                  Text(
                    formatRupiah(item.initialAmount),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              if (isActive) ...[
                if (item.totalUsed > 0) ...[
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(s.isEn ? 'Spent so far' : 'Sudah dibelanjakan'),
                      Text(formatRupiah(item.totalUsed)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(s.isEn ? 'Remaining' : 'Sisa di tim'),
                      Text(
                        formatRupiah(item.remainingWithMember),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: () =>
                            showAddKasbonUsageDialog(context, store, item),
                        icon: const Icon(Icons.add_shopping_cart, size: 18),
                        label: Text('+ ${s.expense}'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () =>
                            showSettleKasbonSheet(context, store, item),
                        icon: const Icon(
                          Icons.assignment_turned_in_outlined,
                          size: 18,
                        ),
                        label: Text(
                          s.isEn ? 'Return / Close' : 'Tutup / Sisa',
                        ),
                      ),
                    ),
                  ],
                ),
              ] else ...[
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(s.isEn ? 'Spent' : 'Total belanja (nota)'),
                    Text(formatRupiah(item.spentAmount)),
                  ],
                ),
                if (item.returnedAmount > 0) ...[
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        item.isChangeReturned
                            ? (s.isEn ? 'Returned' : 'Sisa dikembalikan')
                            : (s.isEn ? 'Not returned yet' : 'Sisa belum kembali'),
                      ),
                      Text(
                        formatRupiah(item.returnedAmount),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: item.isChangeReturned
                              ? Colors.green.shade700
                              : theme.colorScheme.error,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
              ] else if (hasPendingReturn) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => store.markKasbonChangeReturned(item.id),
                    icon: const Icon(Icons.check),
                    label: Text(
                      '${s.receiveCash} ${formatRupiah(item.pendingChange)}',
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
