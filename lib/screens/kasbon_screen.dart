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
    final kasbons = store.kasbons;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Kasbon Anggota Tim',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            FilledButton.icon(
              onPressed: () => showAddKasbonSheet(context, store),
              icon: const Icon(Icons.add),
              label: const Text('Beri Kasbon'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (kasbons.isEmpty)
          const Card(
            elevation: 0,
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Belum ada kasbon ke tim. Gunakan tombol "Beri Kasbon" saat menyerahkan uang belanja ke anggota tim.',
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
                      item.memberName,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Chip(
                    label: Text(
                      isActive
                          ? 'Berjalan'
                          : hasPendingReturn
                              ? 'Tunggu Kembalian'
                              : 'Selesai',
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
                    itemBuilder: (context) => const [
                      PopupMenuItem(value: 'detail', child: Text('Detail')),
                      PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(value: 'delete', child: Text('Hapus')),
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
                const Text('Uang diberikan'),
                Text(
                  formatRupiah(item.initialAmount),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            if (!isActive) ...[
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total belanja (nota)'),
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
                          ? 'Sisa dikembalikan'
                          : 'Sisa belum kembali',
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
            if (isActive) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  onPressed: () => showSettleKasbonSheet(context, store, item),
                  icon: const Icon(Icons.assignment_turned_in_outlined),
                  label: const Text('Input Laporan / Pengembalian'),
                ),
              ),
            ] else if (hasPendingReturn) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => store.markKasbonChangeReturned(item.id),
                  icon: const Icon(Icons.check),
                  label: Text(
                    'Terima Kembalian ${formatRupiah(item.pendingChange)}',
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
