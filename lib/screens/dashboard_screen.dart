import 'package:flutter/material.dart';
import '../data/petty_cash_store.dart';
import '../models/petty_cash_models.dart';
import '../utils/formatters.dart';
import '../widgets/transaction_sheets.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.store,
    required this.onNavigateTab,
  });

  final PettyCashStore store;
  final ValueChanged<int> onNavigateTab;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final drafts = store.draftTransactions;
    final recent = store.transactions.take(6).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        // 1. Kartu Utama: Kas Kantor di Tanganmu
        Card(
          color: colors.primaryContainer,
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.account_balance_wallet,
                      color: colors.onPrimaryContainer,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Kas Kantor di Tanganmu',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: colors.onPrimaryContainer,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: () => showCashOpnameSheet(context, store),
                      icon: const Icon(Icons.fact_check_outlined, size: 18),
                      label: const Text('Cek Fisik'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  formatRupiah(store.officeCashBalance),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colors.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Uang kantor yang seharusnya ada di dompet/amplopmu saat ini',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onPrimaryContainer.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // 2 & 3. Dua Kartu Pemantau: Kasbon Tim & Talangan Pribadi
        Row(
          children: [
            Expanded(
              child: Card(
                color: colors.secondaryContainer,
                elevation: 0,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onNavigateTab(1),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Uang di Tim',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: colors.onSecondaryContainer,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          formatRupiah(store.activeKasbonTotal),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colors.onSecondaryContainer,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${store.activeKasbons.length} kasbon aktif',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Card(
                color: store.unreimbursedPersonalTotal > 0
                    ? colors.errorContainer
                    : colors.surfaceContainerHighest,
                elevation: 0,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onNavigateTab(2),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Talangan Pribadi',
                          style: theme.textTheme.labelLarge,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          formatRupiah(store.unreimbursedPersonalTotal),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          store.unreimbursedPersonalTotal > 0
                              ? 'Perlu diganti kantor'
                              : 'Aman, tidak ada',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),

        if (drafts.isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(
            color: colors.tertiaryContainer,
            elevation: 0,
            child: ListTile(
              leading: const Icon(Icons.edit_note),
              title: Text('${drafts.length} Catatan Kilat belum dilengkapi'),
              subtitle: const Text('Ketuk untuk lihat di Riwayat'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => onNavigateTab(3),
            ),
          ),
        ],

        if (store.pendingKasbonChangeTotal > 0) ...[
          const SizedBox(height: 12),
          Card(
            color: colors.tertiaryContainer,
            elevation: 0,
            child: ListTile(
              leading: const Icon(Icons.payments_outlined),
              title: Text(
                'Sisa kasbon belum kembali: ${formatRupiah(store.pendingKasbonChangeTotal)}',
              ),
              subtitle: const Text('Ketuk untuk tandai sudah diterima'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => onNavigateTab(1),
            ),
          ),
        ],

        const SizedBox(height: 18),
        Text('Aksi Cepat', style: theme.textTheme.titleMedium),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: FilledButton.tonalIcon(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.green.shade50,
                  foregroundColor: Colors.green.shade800,
                ),
                onPressed: () => showTopUpSheet(context, store),
                icon: Icon(Icons.add_card, color: Colors.green.shade700),
                label: const Text('Terima'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton.tonalIcon(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.deepOrange.shade50,
                  foregroundColor: Colors.deepOrange.shade800,
                ),
                onPressed: () => showDirectExpenseSheet(context, store),
                icon: Icon(
                  Icons.shopping_bag_outlined,
                  color: Colors.deepOrange.shade700,
                ),
                label: const Text('Belanja'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton.tonalIcon(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.indigo.shade50,
                  foregroundColor: Colors.indigo.shade800,
                ),
                onPressed: () => showAddKasbonSheet(context, store),
                icon: Icon(
                  Icons.group_add_outlined,
                  color: Colors.indigo.shade700,
                ),
                label: const Text('Kasbon'),
              ),
            ),
          ],
        ),

        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Aktivitas Terbaru', style: theme.textTheme.titleMedium),
            if (store.transactions.isNotEmpty)
              TextButton(
                onPressed: () => onNavigateTab(3),
                child: const Text('Lihat Semua'),
              ),
          ],
        ),
        if (recent.isEmpty)
          Card(
            elevation: 0,
            color: colors.surfaceContainerLow,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Text(
                    'Belum ada catatan transaksi.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: store.seedDemoData,
                    icon: const Icon(Icons.auto_fix_high),
                    label: const Text('Isi Data Contoh (Simulasi)'),
                  ),
                ],
              ),
            ),
          )
        else
          ...recent.map((tx) => _TransactionTile(tx: tx)),
      ],
    );
  }
}

class _TransactionTile extends StatelessWidget {
  const _TransactionTile({required this.tx});

  final PettyCashTransaction tx;

  @override
  Widget build(BuildContext context) {
    final isIncoming = tx.type == TransactionType.topUp ||
        tx.type == TransactionType.kasbonReturn;
    final isPersonal = tx.fundingSource == FundingSource.personalCash &&
        tx.type == TransactionType.expense;

    final Color badgeBg;
    final Color badgeFg;
    final IconData badgeIcon;
    switch (tx.type) {
      case TransactionType.topUp:
      case TransactionType.kasbonReturn:
        badgeBg = Colors.green.shade50;
        badgeFg = Colors.green.shade700;
        badgeIcon = Icons.arrow_downward;
      case TransactionType.kasbonOut:
        badgeBg = Colors.indigo.shade50;
        badgeFg = Colors.indigo.shade700;
        badgeIcon = Icons.group_outlined;
      case TransactionType.expense:
        badgeBg = Colors.deepOrange.shade50;
        badgeFg = Colors.deepOrange.shade700;
        badgeIcon = Icons.shopping_bag_outlined;
      case TransactionType.reimbursePersonal:
        badgeBg = Colors.teal.shade50;
        badgeFg = Colors.teal.shade700;
        badgeIcon = Icons.check_circle_outline;
    }

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: badgeBg,
          foregroundColor: badgeFg,
          child: Icon(badgeIcon),
        ),
        title: Text(
          tx.note,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          '${tx.category} • ${isPersonal ? 'Uang Pribadi' : 'Kas Kantor'}${tx.isDraft ? ' • DRAFT' : ''}',
        ),
        trailing: Text(
          '${isIncoming ? '+' : '-'}${formatRupiah(tx.amount)}',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: isIncoming ? Colors.green.shade700 : null,
          ),
        ),
      ),
    );
  }
}
