import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../data/petty_cash_store.dart';
import '../l10n/app_strings.dart';
import '../models/petty_cash_models.dart';
import '../utils/formatters.dart';
import 'transaction_badge.dart';

int _parseAmount(String raw) {
  final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
  return int.tryParse(digits) ?? 0;
}

Future<String?> _pickReceiptImage(BuildContext context) async {
  final picker = ImagePicker();
  final file = await picker.pickImage(
    source: ImageSource.gallery,
    imageQuality: 75,
  );
  return file?.path;
}

Future<DateTime?> _pickDateTime(
  BuildContext context,
  DateTime initial,
) async {
  final date = await showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: DateTime(2020),
    lastDate: DateTime(2100),
  );
  if (date == null || !context.mounted) return null;

  final time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(initial),
  );
  if (time == null) {
    return DateTime(
      date.year,
      date.month,
      date.day,
      initial.hour,
      initial.minute,
    );
  }
  return DateTime(date.year, date.month, date.day, time.hour, time.minute);
}

Widget _dateTimePickerTile(
  BuildContext context,
  AppStrings s,
  DateTime value,
  ValueChanged<DateTime> onChanged,
) {
  return OutlinedButton.icon(
    onPressed: () async {
      final picked = await _pickDateTime(context, value);
      if (picked != null) onChanged(picked);
    },
    icon: const Icon(Icons.calendar_today_outlined, size: 18),
    label: Text('${s.dateTimeLabel}: ${formatShortDate(value)}'),
  );
}

Future<void> showCategorySettingsSheet(
  BuildContext context,
  PettyCashStore store,
) async {
  final ctrl = TextEditingController();
  final s = store.s;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) {
      return ListenableBuilder(
        listenable: store,
        builder: (ctx, _) {
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  s.manageCategories,
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: ctrl,
                        decoration: InputDecoration(
                          labelText: s.newCategoryHint,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () async {
                        if (ctrl.text.trim().isEmpty) return;
                        await store.addCategory(ctrl.text);
                        ctrl.clear();
                      },
                      child: Text(s.addCategory),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: store.categories.length,
                    itemBuilder: (ctx, idx) {
                      final cat = store.categories[idx];
                      return ListTile(
                        dense: true,
                        title: Text(cat),
                        trailing: store.categories.length > 1
                            ? IconButton(
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () => store.removeCategory(cat),
                              )
                            : null,
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

Future<void> showQuickDraftSheet(
  BuildContext context,
  PettyCashStore store,
) async {
  final s = store.s;
  final amountCtrl = TextEditingController();
  final noteCtrl = TextEditingController();
  var source = FundingSource.officeCash;
  var selectedDate = DateTime.now();
  String? receiptPath;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setState) {
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  s.quickDraft,
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  autofocus: true,
                  decoration: InputDecoration(
                    labelText: s.amountLabel,
                    prefixText: 'Rp ',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                SegmentedButton<FundingSource>(
                  segments: [
                    ButtonSegment(
                      value: FundingSource.officeCash,
                      label: Text(s.officeCashSource),
                      icon: const Icon(Icons.account_balance_wallet_outlined),
                    ),
                    ButtonSegment(
                      value: FundingSource.personalCash,
                      label: Text(s.personalCashSource),
                      icon: const Icon(Icons.person_outline),
                    ),
                  ],
                  selected: {source},
                  onSelectionChanged: (val) =>
                      setState(() => source = val.first),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteCtrl,
                  decoration: InputDecoration(
                    labelText: s.noteLabel,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                _dateTimePickerTile(
                  ctx,
                  s,
                  selectedDate,
                  (d) => setState(() => selectedDate = d),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await _pickReceiptImage(ctx);
                    if (picked != null) {
                      setState(() => receiptPath = picked);
                    }
                  },
                  icon: Icon(
                    receiptPath == null
                        ? Icons.receipt_long_outlined
                        : Icons.check_circle_outline,
                  ),
                  label: Text(
                    receiptPath == null ? s.attachPhoto : s.photoAttached,
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () async {
                    final amount = _parseAmount(amountCtrl.text);
                    if (amount <= 0) return;
                    await store.addDirectExpense(
                      amount: amount,
                      fundingSource: source,
                      category: store.categories.first,
                      note: noteCtrl.text.trim(),
                      receiptPath: receiptPath,
                      isDraft: true,
                      createdAt: selectedDate,
                    );
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: Text(s.save),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

Future<void> showTopUpSheet(
  BuildContext context,
  PettyCashStore store, {
  String? initialPocketId,
}) async {
  final s = store.s;
  final amountCtrl = TextEditingController();
  final fromCtrl = TextEditingController();
  final noteCtrl = TextEditingController();
  final wallets = store.cashWalletPockets;
  if (wallets.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          s.isEn
              ? 'Please add a Cash / Bank card first.'
              : 'Tambahkan minimal 1 kartu Kas / Dompet dulu.',
        ),
      ),
    );
    return;
  }
  var pocketId = initialPocketId != null &&
          wallets.any((w) => w.id == initialPocketId)
      ? initialPocketId
      : wallets.first.id;
  var selectedDate = DateTime.now();
  String? receiptPath;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setState) {
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    s.receiveCash,
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: amountCtrl,
                    keyboardType: TextInputType.number,
                    autofocus: true,
                    decoration: InputDecoration(
                      labelText: s.amountLabel,
                      prefixText: 'Rp ',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: pocketId,
                    decoration: InputDecoration(
                      labelText: s.toCardLabel,
                      border: const OutlineInputBorder(),
                    ),
                    items: wallets
                        .map(
                          (w) => DropdownMenuItem(
                            value: w.id,
                            child: Text(w.name),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => pocketId = val);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: fromCtrl,
                    decoration: InputDecoration(
                      labelText: s.fromLabel,
                      hintText: s.isEn ? 'e.g. Finance / Boss' : 'mis. Finance / Bos',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteCtrl,
                    decoration: InputDecoration(
                      labelText: s.noteLabel,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _dateTimePickerTile(
                    ctx,
                    s,
                    selectedDate,
                    (d) => setState(() => selectedDate = d),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await _pickReceiptImage(ctx);
                      if (picked != null) {
                        setState(() => receiptPath = picked);
                      }
                    },
                    icon: Icon(
                      receiptPath == null
                          ? Icons.photo_camera_outlined
                          : Icons.check_circle_outline,
                    ),
                    label: Text(
                      receiptPath == null ? s.attachPhoto : s.photoAttached,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () async {
                      final amount = _parseAmount(amountCtrl.text);
                      if (amount <= 0) return;
                      await store.addTopUp(
                        amount: amount,
                        pocketId: pocketId,
                        receivedFrom: fromCtrl.text.trim(),
                        note: noteCtrl.text.trim(),
                        receiptPath: receiptPath,
                        createdAt: selectedDate,
                      );
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    child: Text(s.save),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

Future<void> showDirectExpenseSheet(
  BuildContext context,
  PettyCashStore store, {
  String? initialPocketId,
}) async {
  final s = store.s;
  final amountCtrl = TextEditingController();
  final noteCtrl = TextEditingController();
  final selectable = store.expenseSelectablePockets;
  if (selectable.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          s.isEn
              ? 'Please add a Cash or Reimbursement card first.'
              : 'Tambahkan minimal 1 kartu Kas atau Talangan dulu.',
        ),
      ),
    );
    return;
  }
  var pocketId = initialPocketId != null &&
          selectable.any((p) => p.id == initialPocketId)
      ? initialPocketId
      : selectable.first.id;
  var category = store.categories.first;
  var selectedDate = DateTime.now();
  String? receiptPath;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setState) {
          final cats = store.categories;
          if (!cats.contains(category)) category = cats.first;

          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    s.expense,
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: amountCtrl,
                    keyboardType: TextInputType.number,
                    autofocus: true,
                    decoration: InputDecoration(
                      labelText: s.amountLabel,
                      prefixText: 'Rp ',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: pocketId,
                    decoration: InputDecoration(
                      labelText: s.selectCardLabel,
                      border: const OutlineInputBorder(),
                    ),
                    items: selectable
                        .map(
                          (p) => DropdownMenuItem(
                            value: p.id,
                            child: Text(p.name),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => pocketId = val);
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: category,
                          decoration: InputDecoration(
                            labelText: s.categoryLabel,
                            border: const OutlineInputBorder(),
                          ),
                          items: cats
                              .map(
                                (c) =>
                                    DropdownMenuItem(value: c, child: Text(c)),
                              )
                              .toList(),
                          onChanged: (val) {
                            if (val != null) setState(() => category = val);
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.outlined(
                        tooltip: s.manageCategories,
                        onPressed: () async {
                          await showCategorySettingsSheet(ctx, store);
                          setState(() {});
                        },
                        icon: const Icon(Icons.settings_outlined),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteCtrl,
                    decoration: InputDecoration(
                      labelText: s.noteLabel,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _dateTimePickerTile(
                    ctx,
                    s,
                    selectedDate,
                    (d) => setState(() => selectedDate = d),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await _pickReceiptImage(ctx);
                      if (picked != null) {
                        setState(() => receiptPath = picked);
                      }
                    },
                    icon: Icon(
                      receiptPath == null
                          ? Icons.photo_camera_outlined
                          : Icons.check_circle_outline,
                    ),
                    label: Text(
                      receiptPath == null ? s.attachPhoto : s.photoAttached,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () async {
                      final amount = _parseAmount(amountCtrl.text);
                      if (amount <= 0) return;
                      final selectedPocket = store.getPocketById(pocketId);
                      final source =
                          selectedPocket?.type == PocketType.reimbursement
                              ? FundingSource.personalCash
                              : FundingSource.officeCash;
                      await store.addDirectExpense(
                        amount: amount,
                        fundingSource: source,
                        pocketId: pocketId,
                        category: category,
                        note: noteCtrl.text.trim(),
                        receiptPath: receiptPath,
                        createdAt: selectedDate,
                      );
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    child: Text(s.save),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

Future<void> showAddKasbonSheet(
  BuildContext context,
  PettyCashStore store,
) async {
  final s = store.s;
  final emailCtrl = TextEditingController();
  final nameCtrl = TextEditingController();
  final amountCtrl = TextEditingController();
  final purposeCtrl = TextEditingController();
  final wallets = store.cashWalletPockets;
  final advances = store.advancePockets;
  if (wallets.isEmpty || advances.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          s.isEn
              ? 'Need at least 1 Cash card and 1 Advance card.'
              : 'Butuh minimal 1 kartu Kas dan 1 kartu Kasbon.',
        ),
      ),
    );
    return;
  }
  var sourcePocketId = wallets.first.id;
  var advancePocketId = advances.first.id;
  var selectedDate = DateTime.now();
  String? receiptPath;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setState) {
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    s.giveKasbon,
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    autofocus: true,
                    decoration: InputDecoration(
                      labelText: s.teamEmailLabel,
                      hintText: 'nama@kantor.com',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nameCtrl,
                    decoration: InputDecoration(
                      labelText: s.teamNameOptional,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: amountCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: s.amountLabel,
                      prefixText: 'Rp ',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: sourcePocketId,
                    decoration: InputDecoration(
                      labelText: s.fromCardLabel,
                      border: const OutlineInputBorder(),
                    ),
                    items: wallets
                        .map(
                          (w) => DropdownMenuItem(
                            value: w.id,
                            child: Text(w.name),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => sourcePocketId = val);
                    },
                  ),
                  if (advances.length > 1) ...[
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: advancePocketId,
                      decoration: InputDecoration(
                        labelText: s.toCardLabel,
                        border: const OutlineInputBorder(),
                      ),
                      items: advances
                          .map(
                            (a) => DropdownMenuItem(
                              value: a.id,
                              child: Text(a.name),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => advancePocketId = val);
                      },
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextField(
                    controller: purposeCtrl,
                    decoration: InputDecoration(
                      labelText: s.noteLabel,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _dateTimePickerTile(
                    ctx,
                    s,
                    selectedDate,
                    (d) => setState(() => selectedDate = d),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await _pickReceiptImage(ctx);
                      if (picked != null) {
                        setState(() => receiptPath = picked);
                      }
                    },
                    icon: Icon(
                      receiptPath == null
                          ? Icons.photo_camera_outlined
                          : Icons.check_circle_outline,
                    ),
                    label: Text(
                      receiptPath == null ? s.attachPhoto : s.photoAttached,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () async {
                      final amount = _parseAmount(amountCtrl.text);
                      final email = emailCtrl.text.trim();
                      final purpose = purposeCtrl.text.trim();
                      if (amount <= 0 || email.isEmpty) return;

                      await store.addKasbon(
                        memberEmail: email,
                        memberName: nameCtrl.text.trim(),
                        amount: amount,
                        purpose: purpose.isEmpty ? '-' : purpose,
                        sourcePocketId: sourcePocketId,
                        advancePocketId: advancePocketId,
                        receiptPath: receiptPath,
                        createdAt: selectedDate,
                      );
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    child: Text(s.save),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

Future<KasbonUsageItem?> _showAddUsageItemDialog(
  BuildContext context,
  PettyCashStore store,
) async {
  final s = store.s;
  final amountCtrl = TextEditingController();
  final noteCtrl = TextEditingController();
  var category = store.categories.first;
  var usedAt = DateTime.now();
  String? receiptPath;

  return showDialog<KasbonUsageItem>(
    context: context,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setState) {
          return AlertDialog(
            title: Text(s.addUsageItem),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: amountCtrl,
                    keyboardType: TextInputType.number,
                    autofocus: true,
                    decoration: InputDecoration(
                      labelText: s.amountLabel,
                      prefixText: 'Rp ',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: InputDecoration(
                      labelText: s.categoryLabel,
                      border: const OutlineInputBorder(),
                    ),
                    items: store.categories
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => category = val);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: noteCtrl,
                    decoration: InputDecoration(
                      labelText: s.noteLabel,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _dateTimePickerTile(
                    ctx,
                    s,
                    usedAt,
                    (d) => setState(() => usedAt = d),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await _pickReceiptImage(ctx);
                      if (picked != null) {
                        setState(() => receiptPath = picked);
                      }
                    },
                    icon: Icon(
                      receiptPath == null
                          ? Icons.photo_camera_outlined
                          : Icons.check_circle_outline,
                    ),
                    label: Text(
                      receiptPath == null ? s.attachPhoto : s.photoAttached,
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(s.cancel),
              ),
              FilledButton(
                onPressed: () {
                  final amount = _parseAmount(amountCtrl.text);
                  if (amount <= 0) return;
                  Navigator.pop(
                    ctx,
                    KasbonUsageItem(
                      id: 'u_${DateTime.now().microsecondsSinceEpoch}',
                      amount: amount,
                      category: category,
                      note: noteCtrl.text.trim().isEmpty
                          ? category
                          : noteCtrl.text.trim(),
                      usedAt: usedAt,
                      receiptPath: receiptPath,
                    ),
                  );
                },
                child: Text(s.save),
              ),
            ],
          );
        },
      );
    },
  );
}

Future<void> showAddKasbonUsageDialog(
  BuildContext context,
  PettyCashStore store,
  KasbonRecord kasbon,
) async {
  final item = await _showAddUsageItemDialog(context, store);
  if (item != null) {
    await store.addKasbonUsage(kasbonId: kasbon.id, item: item);
  }
}

Future<void> showSettleKasbonSheet(
  BuildContext context,
  PettyCashStore store,
  KasbonRecord kasbon,
) async {
  final s = store.s;
  final usages = List<KasbonUsageItem>.from(kasbon.usages);
  final initialSpent =
      usages.isNotEmpty ? kasbon.totalUsed : kasbon.initialAmount;
  final spentCtrl = TextEditingController(text: initialSpent.toString());
  final noteCtrl = TextEditingController();
  var isChangeReturned = true;
  var shortfallSource = FundingSource.officeCash;
  String? receiptPath;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setState) {
          final spent = _parseAmount(spentCtrl.text);
          final diff = kasbon.initialAmount - spent;

          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    kasbon.displayTarget,
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${formatRupiah(kasbon.initialAmount)} • ${kasbon.purpose}',
                    style: Theme.of(ctx).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        s.usageBreakdownTitle,
                        style: Theme.of(ctx).textTheme.titleSmall,
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          final item = await _showAddUsageItemDialog(ctx, store);
                          if (item != null) {
                            setState(() {
                              usages.add(item);
                              final sum = usages.fold(
                                0,
                                (acc, e) => acc + e.amount,
                              );
                              spentCtrl.text = sum.toString();
                            });
                          }
                        },
                        icon: const Icon(Icons.add, size: 18),
                        label: Text(s.addUsageItem),
                      ),
                    ],
                  ),
                  if (usages.isNotEmpty) ...[
                    ...usages.map(
                      (u) => Card(
                        elevation: 0,
                        margin: const EdgeInsets.only(bottom: 6),
                        child: ListTile(
                          dense: true,
                          title: Text('${u.category} • ${u.note}'),
                          subtitle: Text(formatShortDate(u.usedAt)),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(formatRupiah(u.amount)),
                              IconButton(
                                icon: const Icon(Icons.close, size: 18),
                                onPressed: () {
                                  setState(() {
                                    usages.remove(u);
                                    final sum = usages.fold(
                                      0,
                                      (acc, e) => acc + e.amount,
                                    );
                                    spentCtrl.text = sum.toString();
                                  });
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  TextField(
                    controller: spentCtrl,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: s.isEn
                          ? 'Total Spent (Rp)'
                          : 'Total Belanja Sesuai Nota (Rp)',
                      prefixText: 'Rp ',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (diff > 0) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Theme.of(ctx).colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${s.isEn ? 'Remaining' : 'Sisa Uang'}: ${formatRupiah(diff)}',
                            style: Theme.of(ctx).textTheme.titleMedium,
                          ),
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            value: isChangeReturned,
                            onChanged: (val) => setState(
                              () => isChangeReturned = val ?? true,
                            ),
                            title: Text(
                              s.isEn
                                  ? 'Remaining cash has been returned'
                                  : 'Sisa uang sudah dikembalikan ke tanganmu',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ] else if (diff < 0) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Theme.of(ctx).colorScheme.errorContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${s.isEn ? 'Shortfall' : 'Kurang Bayar'}: ${formatRupiah(diff.abs())}',
                            style: Theme.of(ctx).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          SegmentedButton<FundingSource>(
                            segments: [
                              ButtonSegment(
                                value: FundingSource.officeCash,
                                label: Text(s.officeCashSource),
                              ),
                              ButtonSegment(
                                value: FundingSource.personalCash,
                                label: Text(s.personalCashSource),
                              ),
                            ],
                            selected: {shortfallSource},
                            onSelectionChanged: (val) =>
                                setState(() => shortfallSource = val.first),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: noteCtrl,
                    decoration: InputDecoration(
                      labelText: s.noteLabel,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await _pickReceiptImage(ctx);
                      if (picked != null) {
                        setState(() => receiptPath = picked);
                      }
                    },
                    icon: Icon(
                      receiptPath == null
                          ? Icons.photo_camera_outlined
                          : Icons.check_circle_outline,
                    ),
                    label: Text(
                      receiptPath == null ? s.attachPhoto : s.photoAttached,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () async {
                      await store.settleKasbon(
                        kasbonId: kasbon.id,
                        spentAmount: spent,
                        isChangeReturned: isChangeReturned,
                        usages: List.of(usages),
                        shortfallSource: shortfallSource,
                        settlementNote: noteCtrl.text.trim(),
                        receiptPath: receiptPath,
                      );
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    child: Text(s.save),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

Future<void> showCompleteDraftSheet(
  BuildContext context,
  PettyCashStore store,
  PettyCashTransaction tx,
) {
  return showEditTransactionSheet(context, store, tx);
}

Future<void> showCashOpnameSheet(
  BuildContext context,
  PettyCashStore store,
) async {
  final s = store.s;
  final physicalCtrl = TextEditingController();

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setState) {
          final physical = _parseAmount(physicalCtrl.text);
          final hasInput = physicalCtrl.text.trim().isNotEmpty;
          final expected = store.officeCashBalance;
          final diff = physical - expected;

          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    s.checkPhysical,
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 14),
                  ListTile(
                    tileColor: Theme.of(ctx).colorScheme.surfaceContainerHighest,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    title: Text(s.officeCashTitle),
                    trailing: Text(
                      formatRupiah(expected),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: physicalCtrl,
                    keyboardType: TextInputType.number,
                    autofocus: true,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: s.amountLabel,
                      prefixText: 'Rp ',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  if (hasInput) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: diff == 0
                            ? Colors.green.shade50
                            : Theme.of(ctx).colorScheme.errorContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        diff == 0
                            ? (s.isEn ? 'Matched!' : 'Cocok!')
                            : '${s.isEn ? 'Difference' : 'Selisih'}: ${formatRupiah(diff)}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(height: 14),
                    FilledButton(
                      onPressed: () async {
                        if (diff != 0) {
                          await store.applyCashOpnameAdjustment(
                            physicalAmount: physical,
                            asDraft: diff < 0,
                          );
                        }
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      child: Text(s.save),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

Future<void> showTransactionDetailSheet(
  BuildContext context,
  PettyCashStore store,
  PettyCashTransaction tx,
) async {
  final s = store.s;
  final isIncoming = tx.type == TransactionType.topUp ||
      tx.type == TransactionType.kasbonReturn;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  TransactionBadgeAvatar(type: tx.type),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tx.category,
                          style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        Text(
                          formatShortDate(tx.createdAt),
                          style: Theme.of(ctx).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  if (tx.isDraft) const Chip(label: Text('DRAFT')),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                '${isIncoming ? '+' : '-'}${formatRupiah(tx.amount)}',
                style: Theme.of(ctx).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: isIncoming ? Colors.green.shade700 : null,
                    ),
              ),
              const Divider(height: 24),
              if (tx.receivedFrom != null && tx.receivedFrom!.isNotEmpty)
                _DetailRow(label: s.fromLabel, value: tx.receivedFrom!),
              _DetailRow(label: s.categoryLabel, value: tx.category),
              _DetailRow(
                label: s.isEn ? 'Source' : 'Sumber Dana',
                value: tx.fundingSource == FundingSource.officeCash
                    ? s.officeCashSource
                    : s.personalCashSource,
              ),
              _DetailRow(label: s.noteLabel, value: tx.note),
              if (tx.receiptPath != null && tx.receiptPath!.isNotEmpty) ...[
                const SizedBox(height: 10),
                _ReceiptPreview(receiptPath: tx.receiptPath!),
              ],
              const SizedBox(height: 18),
              Row(
                children: [
                  if (tx.type == TransactionType.kasbonOut &&
                      tx.kasbonId != null)
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () {
                          final kb = store.getKasbonById(tx.kasbonId!);
                          Navigator.pop(ctx);
                          if (kb != null) {
                            showKasbonDetailSheet(context, store, kb);
                          }
                        },
                        icon: const Icon(Icons.group_outlined),
                        label: Text('${s.detail} / ${s.edit} / ${s.delete}'),
                      ),
                    )
                  else ...[
                    OutlinedButton.icon(
                      onPressed: () async {
                        final ok = await _confirmDeleteDialog(
                          ctx,
                          '${s.delete}?',
                          '${tx.note} (${formatRupiah(tx.amount)})',
                        );
                        if (!ok) return;
                        await store.deleteTransaction(tx.id);
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      icon: const Icon(Icons.delete_outline),
                      label: Text(s.delete),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          showEditTransactionSheet(context, store, tx);
                        },
                        icon: const Icon(Icons.edit_outlined),
                        label: Text(s.edit),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}

Future<void> showEditTransactionSheet(
  BuildContext context,
  PettyCashStore store,
  PettyCashTransaction tx,
) async {
  final s = store.s;
  final amountCtrl = TextEditingController(text: tx.amount.toString());
  final fromCtrl = TextEditingController(text: tx.receivedFrom ?? '');
  final noteCtrl = TextEditingController(
    text: tx.note == 'Catat kilat (lengkapi nanti)' ? '' : tx.note,
  );
  var source = tx.fundingSource;
  final categories = tx.type == TransactionType.topUp
      ? ['Dana Kantor', 'Penyesuaian Opname', ...store.categories]
      : List.of(store.categories);
  var category =
      categories.contains(tx.category) ? tx.category : categories.first;
  var selectedDate = tx.createdAt;
  String? receiptPath = tx.receiptPath;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setState) {
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    s.edit,
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: amountCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: s.amountLabel,
                      prefixText: 'Rp ',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  if (tx.type == TransactionType.topUp) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: fromCtrl,
                      decoration: InputDecoration(
                        labelText: s.fromLabel,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ],
                  if (tx.type == TransactionType.expense) ...[
                    const SizedBox(height: 12),
                    SegmentedButton<FundingSource>(
                      segments: [
                        ButtonSegment(
                          value: FundingSource.officeCash,
                          label: Text(s.officeCashSource),
                        ),
                        ButtonSegment(
                          value: FundingSource.personalCash,
                          label: Text(s.personalCashSource),
                        ),
                      ],
                      selected: {source},
                      onSelectionChanged: (val) =>
                          setState(() => source = val.first),
                    ),
                  ],
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: InputDecoration(
                      labelText: s.categoryLabel,
                      border: const OutlineInputBorder(),
                    ),
                    items: categories
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => category = val);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteCtrl,
                    decoration: InputDecoration(
                      labelText: s.noteLabel,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _dateTimePickerTile(
                    ctx,
                    s,
                    selectedDate,
                    (d) => setState(() => selectedDate = d),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await _pickReceiptImage(ctx);
                      if (picked != null) {
                        setState(() => receiptPath = picked);
                      }
                    },
                    icon: Icon(
                      receiptPath == null
                          ? Icons.photo_camera_outlined
                          : Icons.check_circle_outline,
                    ),
                    label: Text(
                      receiptPath == null ? s.attachPhoto : s.replacePhoto,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () async {
                      final amount = _parseAmount(amountCtrl.text);
                      if (amount <= 0) return;
                      await store.updateTransaction(
                        txId: tx.id,
                        amount: amount,
                        category: category,
                        note: noteCtrl.text.trim(),
                        receivedFrom: fromCtrl.text.trim(),
                        fundingSource: source,
                        createdAt: selectedDate,
                        receiptPath: receiptPath,
                        isDraft: false,
                      );
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    child: Text(s.save),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

Future<bool> _confirmDeleteDialog(
  BuildContext context,
  String title,
  String message,
) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(ctx).colorScheme.error,
            foregroundColor: Theme.of(ctx).colorScheme.onError,
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Hapus'),
        ),
      ],
    ),
  );
  return result ?? false;
}

Future<bool> confirmDeleteKasbon(
  BuildContext context,
  PettyCashStore store,
  KasbonRecord kasbon,
) async {
  final s = store.s;
  final ok = await _confirmDeleteDialog(
    context,
    '${s.delete} ${kasbon.displayTarget}?',
    '${formatRupiah(kasbon.initialAmount)} • ${kasbon.purpose}',
  );
  if (ok) {
    await store.deleteKasbon(kasbon.id);
  }
  return ok;
}

Future<void> showKasbonDetailSheet(
  BuildContext context,
  PettyCashStore store,
  KasbonRecord kasbon,
) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) {
      return ListenableBuilder(
        listenable: store,
        builder: (ctx, _) {
          final s = store.s;
          final current = store.getKasbonById(kasbon.id) ?? kasbon;
          final isActive = current.status == KasbonStatus.active;

          return Padding(
            padding: const EdgeInsets.all(20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const TransactionBadgeAvatar(
                        type: TransactionType.kasbonOut,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              current.displayTarget,
                              style: Theme.of(ctx)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            Text(
                              formatShortDate(current.createdAt),
                              style: Theme.of(ctx).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Chip(
                        label: Text(
                          isActive ? s.statusActive : s.statusSettled,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    formatRupiah(current.initialAmount),
                    style: Theme.of(ctx).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const Divider(height: 24),
                  _DetailRow(
                    label: s.teamEmailLabel,
                    value: current.memberEmail,
                  ),
                  _DetailRow(label: s.noteLabel, value: current.purpose),
                  _DetailRow(
                    label: s.isEn ? 'Total Spent' : 'Sudah Dibelanjakan',
                    value: formatRupiah(current.totalUsed),
                  ),
                  if (isActive)
                    _DetailRow(
                      label: s.isEn ? 'Remaining with Team' : 'Sisa di Tim',
                      value: formatRupiah(current.remainingWithMember),
                    ),
                  if (current.receiptPath != null &&
                      current.receiptPath!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _ReceiptPreview(receiptPath: current.receiptPath!),
                  ],
                  if (current.usages.isNotEmpty) ...[
                    const Divider(height: 24),
                    Text(
                      s.usageBreakdownTitle,
                      style: Theme.of(ctx).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 6),
                    ...current.usages.map(
                      (u) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text('${u.category} • ${u.note}'),
                        subtitle: Text(formatShortDate(u.usedAt)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              formatRupiah(u.amount),
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            if (isActive)
                              IconButton(
                                icon: const Icon(Icons.delete_outline, size: 18),
                                onPressed: () => store.removeKasbonUsage(
                                  kasbonId: current.id,
                                  usageId: u.id,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  if (current.settlementReceiptPath != null &&
                      current.settlementReceiptPath!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _ReceiptPreview(receiptPath: current.settlementReceiptPath!),
                  ],
                  const SizedBox(height: 18),
                  if (existing != null && !canDelete)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        s.isEn
                            ? 'Card cannot be deleted while it still has transactions or is the last card.'
                            : 'Kartu tidak bisa dihapus jika masih memiliki transaksi atau merupakan kartu terakhir.',
                        style: Theme.of(ctx).textTheme.bodySmall,
                      ),
                    ),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: () async {
                          final deleted = await confirmDeleteKasbon(
                            ctx,
                            store,
                            current,
                          );
                          if (deleted && ctx.mounted) Navigator.pop(ctx);
                        },
                        icon: const Icon(Icons.delete_outline),
                        label: Text(s.delete),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            showEditKasbonSheet(context, store, current);
                          },
                          icon: const Icon(Icons.edit_outlined),
                          label: Text(s.edit),
                        ),
                      ),
                    ],
                  ),
                  if (isActive) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.tonalIcon(
                            onPressed: () => showAddKasbonUsageDialog(
                              ctx,
                              store,
                              current,
                            ),
                            icon: const Icon(Icons.add_shopping_cart),
                            label: Text('+ ${s.expense}'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () {
                              Navigator.pop(ctx);
                              showSettleKasbonSheet(context, store, current);
                            },
                            icon: const Icon(
                              Icons.assignment_turned_in_outlined,
                            ),
                            label: Text(
                              s.isEn ? 'Return / Close' : 'Kembalian / Tutup',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

Future<void> showEditKasbonSheet(
  BuildContext context,
  PettyCashStore store,
  KasbonRecord kasbon,
) async {
  final s = store.s;
  final emailCtrl = TextEditingController(text: kasbon.memberEmail);
  final nameCtrl = TextEditingController(text: kasbon.memberName);
  final amountCtrl = TextEditingController(text: kasbon.initialAmount.toString());
  final purposeCtrl = TextEditingController(text: kasbon.purpose);
  var selectedDate = kasbon.createdAt;
  String? receiptPath = kasbon.receiptPath;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setState) {
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    s.edit,
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      labelText: s.teamEmailLabel,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nameCtrl,
                    decoration: InputDecoration(
                      labelText: s.teamNameOptional,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: amountCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: s.amountLabel,
                      prefixText: 'Rp ',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: purposeCtrl,
                    decoration: InputDecoration(
                      labelText: s.noteLabel,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _dateTimePickerTile(
                    ctx,
                    s,
                    selectedDate,
                    (d) => setState(() => selectedDate = d),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await _pickReceiptImage(ctx);
                      if (picked != null) {
                        setState(() => receiptPath = picked);
                      }
                    },
                    icon: Icon(
                      receiptPath == null
                          ? Icons.photo_camera_outlined
                          : Icons.check_circle_outline,
                    ),
                    label: Text(
                      receiptPath == null ? s.attachPhoto : s.replacePhoto,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () async {
                      final amount = _parseAmount(amountCtrl.text);
                      final email = emailCtrl.text.trim();
                      final purpose = purposeCtrl.text.trim();
                      if (amount <= 0 || email.isEmpty) return;
                      await store.updateKasbon(
                        kasbonId: kasbon.id,
                        memberEmail: email,
                        memberName: nameCtrl.text.trim(),
                        initialAmount: amount,
                        purpose: purpose.isEmpty ? '-' : purpose,
                        receiptPath: receiptPath,
                        createdAt: selectedDate,
                      );
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    child: Text(s.save),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReceiptPreview extends StatelessWidget {
  const _ReceiptPreview({required this.receiptPath});

  final String receiptPath;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List>(
      future: XFile(receiptPath).readAsBytes(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            height: 140,
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final bytes = snapshot.data;
        if (bytes == null || bytes.isEmpty) {
          return const Text('Gagal memuat gambar.');
        }
        return GestureDetector(
          onTap: () {
            showDialog<void>(
              context: context,
              builder: (ctx) => Dialog(
                child: InteractiveViewer(
                  child: Image.memory(bytes, fit: BoxFit.contain),
                ),
              ),
            );
          },
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.memory(
              bytes,
              height: 180,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
        );
      },
    );
  }
}

const _pocketColors = [
  0xFF00796B,
  0xFF1565C0,
  0xFF3949AB,
  0xFF2E7D32,
  0xFFD84315,
  0xFF6A1B9A,
];

Future<void> showPocketFormSheet(
  BuildContext context,
  PettyCashStore store, {
  PocketCard? existing,
}) async {
  final s = store.s;
  final nameCtrl = TextEditingController(text: existing?.name ?? '');
  var selectedType = existing?.type ?? PocketType.cashWallet;
  var selectedColor = existing?.colorValue ?? _pocketColors.first;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setState) {
          final canDelete =
              existing != null && store.canDeletePocket(existing.id);

          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    existing == null ? s.addCard : s.editCard,
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: nameCtrl,
                    autofocus: existing == null,
                    decoration: InputDecoration(
                      labelText: s.cardNameLabel,
                      hintText: 'mis. Event Go To Jungle (Bank)',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  if (existing == null) ...[
                    const SizedBox(height: 12),
                    DropdownButtonFormField<PocketType>(
                      initialValue: selectedType,
                      decoration: InputDecoration(
                        labelText: s.cardTypeLabel,
                        border: const OutlineInputBorder(),
                      ),
                      items: [
                        DropdownMenuItem(
                          value: PocketType.cashWallet,
                          child: Text(s.typeCashWallet),
                        ),
                        DropdownMenuItem(
                          value: PocketType.advance,
                          child: Text(s.typeAdvance),
                        ),
                        DropdownMenuItem(
                          value: PocketType.reimbursement,
                          child: Text(s.typeReimbursement),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) setState(() => selectedType = val);
                      },
                    ),
                  ],
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    children: _pocketColors
                        .map(
                          (c) => InkWell(
                            onTap: () => setState(() => selectedColor = c),
                            child: CircleAvatar(
                              radius: 18,
                              backgroundColor: Color(c),
                              child: selectedColor == c
                                  ? const Icon(
                                      Icons.check,
                                      color: Colors.white,
                                      size: 18,
                                    )
                                  : null,
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 18),
                  if (existing != null && !canDelete)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        s.isEn
                            ? 'Card cannot be deleted while it still has transactions or is the last card.'
                            : 'Kartu tidak bisa dihapus jika masih memiliki transaksi atau merupakan kartu terakhir.',
                        style: Theme.of(ctx).textTheme.bodySmall,
                      ),
                    ),
                  Row(
                    children: [
                      if (canDelete) ...[
                        OutlinedButton.icon(
                          onPressed: () async {
                            await store.deletePocket(existing.id);
                            if (ctx.mounted) Navigator.pop(ctx);
                          },
                          icon: const Icon(Icons.delete_outline),
                          label: Text(s.delete),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: FilledButton(
                          onPressed: () async {
                            final name = nameCtrl.text.trim();
                            if (name.isEmpty) return;
                            if (existing == null) {
                              await store.addPocket(
                                name: name,
                                type: selectedType,
                                colorValue: selectedColor,
                              );
                            } else {
                              await store.updatePocket(
                                id: existing.id,
                                name: name,
                                colorValue: selectedColor,
                              );
                            }
                            if (ctx.mounted) Navigator.pop(ctx);
                          },
                          child: Text(s.save),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

Future<void> showTransferSheet(
  BuildContext context,
  PettyCashStore store,
) async {
  final s = store.s;
  final wallets = store.cashWalletPockets;
  if (wallets.length < 2) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          s.isEn
              ? 'Add another Cash / Bank card first to transfer funds.'
              : 'Tambahkan minimal 1 kartu Kas / Bank lagi untuk pindah saldo.',
        ),
      ),
    );
    return;
  }

  final amountCtrl = TextEditingController();
  final noteCtrl = TextEditingController();
  var fromId = wallets[0].id;
  var toId = wallets[1].id;
  var selectedDate = DateTime.now();

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setState) {
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    s.transferTitle,
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: fromId,
                    decoration: InputDecoration(
                      labelText: s.fromCardLabel,
                      border: const OutlineInputBorder(),
                    ),
                    items: wallets
                        .map(
                          (w) => DropdownMenuItem(
                            value: w.id,
                            child: Text(w.name),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => fromId = val);
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: toId,
                    decoration: InputDecoration(
                      labelText: s.toCardLabel,
                      border: const OutlineInputBorder(),
                    ),
                    items: wallets
                        .map(
                          (w) => DropdownMenuItem(
                            value: w.id,
                            child: Text(w.name),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => toId = val);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: amountCtrl,
                    keyboardType: TextInputType.number,
                    autofocus: true,
                    decoration: InputDecoration(
                      labelText: s.amountLabel,
                      prefixText: 'Rp ',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteCtrl,
                    decoration: InputDecoration(
                      labelText: s.noteLabel,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _dateTimePickerTile(
                    ctx,
                    s,
                    selectedDate,
                    (d) => setState(() => selectedDate = d),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () async {
                      final amount = _parseAmount(amountCtrl.text);
                      if (amount <= 0 || fromId == toId) return;
                      await store.addTransfer(
                        fromPocketId: fromId,
                        toPocketId: toId,
                        amount: amount,
                        note: noteCtrl.text.trim(),
                        createdAt: selectedDate,
                      );
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    child: Text(s.save),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}
