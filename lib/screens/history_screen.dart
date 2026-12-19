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
  String? _selectedPocketId;

  @override
  Widget build(BuildContext context) {
    final s = widget.store.s;
    final all = widget.store.transactionsForPocket(_selectedPocketId);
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
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: DropdownButtonFormField<String?>(
            initialValue: _selectedPocketId,
            decoration: InputDecoration(
              labelText: s.selectCardLabel,
              isDense: true,
              border: const OutlineInputBorder(),
            ),
            items: [
              DropdownMenuItem<String?>(
                value: null,
                child: Text(s.allCards),
              ),
              ...widget.store.pockets.map(
                (p) => DropdownMenuItem<String?>(
                  value: p.id,
                  child: Text(p.name),
                ),
              ),
            ],
            onChanged: (val) => setState(() => _selectedPocketId = val),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              FilterChip(
                label: Text(s.isEn ? 'All' : 'Semua'),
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
                label: Text(s.officeCashSource),
                selected: _filter == 'office',
                onSelected: (_) => setState(() => _filter = 'office'),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: Text(s.personalCashSource),
                selected: _filter == 'personal',
                onSelected: (_) => setState(() => _filter = 'personal'),
              ),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? Center(child: Text(s.noTransactions))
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
                        onTap: () => showTransactionDetailSheet(
                          context,
                          widget.store,
                          tx,
                        ),
                        title: Text(
                          tx.note,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          '${tx.category} • ${formatShortDate(tx.createdAt)}'
                          '${tx.isDraft ? ' • DRAFT' : ''}',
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
                  },
                ),
        ),
      ],
    );
  }
}
