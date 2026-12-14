import 'package:flutter/material.dart';
import '../data/petty_cash_store.dart';
import '../models/petty_cash_models.dart';
import '../utils/formatters.dart';
import '../widgets/transaction_badge.dart';
import '../widgets/transaction_sheets.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.store});

  final PettyCashStore store;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    final all = widget.store.transactions;
    final filtered = all.where((tx) {
      switch (_filter) {
        case 'draft':
          return tx.isDraft;
        case 'office':
          return tx.fundingSource == FundingSource.officeCash;
        case 'personal':
          return tx.fundingSource == FundingSource.personalCash;
        default:
          return true;
      }
    }).toList();

    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              FilterChip(
                label: const Text('Semua'),
                selected: _filter == 'all',
                onSelected: (_) => setState(() => _filter = 'all'),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('Draft'),
                selected: _filter == 'draft',
                onSelected: (_) => setState(() => _filter = 'draft'),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('Kas Kantor'),
                selected: _filter == 'office',
                onSelected: (_) => setState(() => _filter = 'office'),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('Uang Pribadi'),
                selected: _filter == 'personal',
                onSelected: (_) => setState(() => _filter = 'personal'),
              ),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? const Center(child: Text('Belum ada transaksi pada filter ini.'))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final tx = filtered[index];
                    final isIncoming = tx.type == TransactionType.topUp ||
                        tx.type == TransactionType.kasbonReturn;
                    return Card(
                      elevation: 0,
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: TransactionBadgeAvatar(type: tx.type),
                        onTap: tx.isDraft
                            ? () => showCompleteDraftSheet(
                                  context,
                                  widget.store,
                                  tx,
                                )
                            : null,
                        title: Text(tx.note),
                        subtitle: Text(
                          '${tx.category} • ${formatShortDate(tx.createdAt)}'
                          '${tx.isDraft ? ' • DRAFT (Ketuk untuk lengkapi)' : ''}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${isIncoming ? '+' : '-'}${formatRupiah(tx.amount)}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color:
                                    isIncoming ? Colors.green.shade700 : null,
                              ),
                            ),
                            if (tx.type != TransactionType.kasbonOut)
                              IconButton(
                                icon: const Icon(Icons.delete_outline, size: 20),
                                tooltip: 'Hapus',
                                onPressed: () =>
                                    widget.store.deleteTransaction(tx.id),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
