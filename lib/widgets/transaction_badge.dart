import 'package:flutter/material.dart';
import '../models/petty_cash_models.dart';

class TransactionBadgeAvatar extends StatelessWidget {
  const TransactionBadgeAvatar({super.key, required this.type});

  final TransactionType type;

  @override
  Widget build(BuildContext context) {
    final Color badgeBg;
    final Color badgeFg;
    final IconData badgeIcon;

    switch (type) {
      case TransactionType.topUp:
      case TransactionType.kasbonReturn:
        badgeBg = Colors.green.shade100;
        badgeFg = Colors.green.shade800;
        badgeIcon = Icons.arrow_downward;
      case TransactionType.kasbonOut:
        badgeBg = Colors.indigo.shade100;
        badgeFg = Colors.indigo.shade800;
        badgeIcon = Icons.group_outlined;
      case TransactionType.expense:
        badgeBg = Colors.deepOrange.shade100;
        badgeFg = Colors.deepOrange.shade800;
        badgeIcon = Icons.shopping_bag_outlined;
      case TransactionType.reimbursePersonal:
        badgeBg = Colors.purple.shade100;
        badgeFg = Colors.purple.shade800;
        badgeIcon = Icons.check_circle_outline;
      case TransactionType.transfer:
        badgeBg = Colors.blue.shade100;
        badgeFg = Colors.blue.shade800;
        badgeIcon = Icons.swap_horiz;
    }

    return CircleAvatar(
      backgroundColor: badgeBg,
      foregroundColor: badgeFg,
      child: Icon(badgeIcon),
    );
  }
}
