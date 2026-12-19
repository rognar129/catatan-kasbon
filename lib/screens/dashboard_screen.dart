import 'package:flutter/material.dart';
import '../data/petty_cash_store.dart';
import '../models/petty_cash_models.dart';
import '../utils/formatters.dart';
import '../widgets/transaction_badge.dart';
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
    final s = store.s;
    final drafts = store.draftTransactions;
    final recent = store.transactions.take(6).toList();
    final officePocket = store.getPocketById(PocketCard.defaultOfficeCashId);
    final teamPocket = store.getPocketById(PocketCard.defaultTeamAdvanceId);
    final personalPocket =
        store.getPocketById(PocketCard.defaultPersonalAdvanceId);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        if (officePocket != null) ...[
          Card(
            color: colors.primaryContainer,
            elevation: 0,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onLongPress: () =>
                  showPocketFormSheet(context, store, existing: officePocket),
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
                            officePocket.name == 'Cash on Hand'
                                ? s.officeCashTitle
                                : officePocket.name,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: colors.onPrimaryContainer,
                            ),
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: s.editCard,
                          onPressed: () => showPocketFormSheet(
                            context,
                            store,
                            existing: officePocket,
                          ),
                          icon: Icon(
                            Icons.edit_outlined,
                            size: 18,
                            color: colors.onPrimaryContainer,
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => showCashOpnameSheet(context, store),
                          icon: const Icon(Icons.fact_check_outlined, size: 18),
                          label: Text(s.checkPhysical),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      formatRupiah(store.getPocketBalance(officePocket)),
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colors.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      s.officeCashHint,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onPrimaryContainer.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (teamPocket != null || personalPocket != null)
          Row(
            children: [
              if (teamPocket != null)
                Expanded(
                  child: Card(
                    color: colors.secondaryContainer,
                    elevation: 0,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => onNavigateTab(1),
                      onLongPress: () => showPocketFormSheet(
                        context,
                        store,
                        existing: teamPocket,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    teamPocket.name == 'Uang di Tim'
                                        ? s.teamCashTitle
                                        : teamPocket.name,
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      color: colors.onSecondaryContainer,
                                    ),
                                  ),
                                ),
                                InkWell(
                                  onTap: () => showPocketFormSheet(
                                    context,
                                    store,
                                    existing: teamPocket,
                                  ),
                                  child: Icon(
                                    Icons.edit_outlined,
                                    size: 16,
                                    color: colors.onSecondaryContainer,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              formatRupiah(store.getPocketBalance(teamPocket)),
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colors.onSecondaryContainer,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${store.activeKasbons.length} ${s.activeKasbonCountLabel}',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              if (teamPocket != null && personalPocket != null)
                const SizedBox(width: 10),
              if (personalPocket != null)
                Expanded(
                  child: Card(
                    color: store.getPocketBalance(personalPocket) > 0
                        ? colors.errorContainer
                        : colors.surfaceContainerHighest,
                    elevation: 0,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => onNavigateTab(2),
                      onLongPress: () => showPocketFormSheet(
                        context,
                        store,
                        existing: personalPocket,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    personalPocket.name == 'Talangan Pribadi'
                                        ? s.personalAdvanceTitle
                                        : personalPocket.name,
                                    style: theme.textTheme.labelLarge,
                                  ),
                                ),
                                InkWell(
                                  onTap: () => showPocketFormSheet(
                                    context,
                                    store,
                                    existing: personalPocket,
                                  ),
                                  child: const Icon(
                                    Icons.edit_outlined,
                                    size: 16,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              formatRupiah(
                                store.getPocketBalance(personalPocket),
                              ),
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              store.getPocketBalance(personalPocket) > 0
                                  ? s.needsReimburse
                                  : s.allClear,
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
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(s.cardsTitle, style: theme.textTheme.titleSmall),
            TextButton.icon(
              onPressed: () => showPocketFormSheet(context, store),
              icon: const Icon(Icons.add_card_outlined, size: 18),
              label: Text(s.addCard),
            ),
          ],
        ),
        if (store.pockets.where((p) => !p.isDefault).isNotEmpty) ...[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: store.pockets.where((p) => !p.isDefault).map((pocket) {
                final color = Color(pocket.colorValue);
                final bal = store.getPocketBalance(pocket);
                return Container(
                  width: 190,
                  margin: const EdgeInsets.only(right: 10),
                  child: Card(
                    elevation: 0,
                    color: color.withValues(alpha: 0.12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => showPocketFormSheet(
                        context,
                        store,
                        existing: pocket,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 6,
                                  backgroundColor: color,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    pocket.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelLarge,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              formatRupiah(bal),
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              pocket.type == PocketType.cashWallet
                                  ? s.typeCashWallet
                                  : pocket.type == PocketType.advance
                                      ? s.typeAdvance
                                      : s.typeReimbursement,
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
        if (drafts.isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(
            color: colors.tertiaryContainer,
            elevation: 0,
            child: ListTile(
              leading: const Icon(Icons.edit_note),
              title: Text('${drafts.length} Draft'),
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
                '${s.statusPendingReturn}: ${formatRupiah(store.pendingKasbonChangeTotal)}',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => onNavigateTab(1),
            ),
          ),
        ],
        const SizedBox(height: 18),
        Text(s.quickActions, style: theme.textTheme.titleMedium),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _QuickActionTile(
                icon: Icons.add_card,
                label: s.receiveCash,
                backgroundColor: Colors.green.shade50,
                foregroundColor: Colors.green.shade800,
                iconColor: Colors.green.shade700,
                onTap: () => showTopUpSheet(context, store),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _QuickActionTile(
                icon: Icons.shopping_bag_outlined,
                label: s.expense,
                backgroundColor: Colors.deepOrange.shade50,
                foregroundColor: Colors.deepOrange.shade800,
                iconColor: Colors.deepOrange.shade700,
                onTap: () => showDirectExpenseSheet(context, store),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _QuickActionTile(
                icon: Icons.group_add_outlined,
                label: s.kasbon,
                backgroundColor: Colors.indigo.shade50,
                foregroundColor: Colors.indigo.shade800,
                iconColor: Colors.indigo.shade700,
                onTap: () => showAddKasbonSheet(context, store),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _QuickActionTile(
                icon: Icons.swap_horiz,
                label: s.transfer,
                backgroundColor: Colors.blue.shade50,
                foregroundColor: Colors.blue.shade800,
                iconColor: Colors.blue.shade700,
                onTap: () => showTransferSheet(context, store),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(s.recentActivity, style: theme.textTheme.titleMedium),
            if (store.transactions.isNotEmpty)
              TextButton(
                onPressed: () => onNavigateTab(3),
                child: Text(s.seeAll),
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
                  Text(
                    s.noTransactions,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: store.seedDemoData,
                    icon: const Icon(Icons.auto_fix_high),
                    label: Text(s.seedDemo),
                  ),
                ],
              ),
            ),
          )
        else
          ...recent.map((tx) => _TransactionTile(tx: tx, store: store)),
      ],
    );
  }
}

class _TransactionTile extends StatelessWidget {
  const _TransactionTile({required this.tx, required this.store});

  final PettyCashTransaction tx;
  final PettyCashStore store;

  @override
  Widget build(BuildContext context) {
    final isIncoming = tx.type == TransactionType.topUp ||
        tx.type == TransactionType.kasbonReturn;

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: () => showTransactionDetailSheet(context, store, tx),
        leading: TransactionBadgeAvatar(type: tx.type),
        title: Text(
          tx.note,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          '${tx.category} • ${store.pocketName(tx.pocketId)}\n'
          '${formatShortDate(tx.createdAt)}${tx.isDraft ? ' • DRAFT' : ''}',
        ),
        isThreeLine: true,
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

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.iconColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: iconColor, size: 24),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: foregroundColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
