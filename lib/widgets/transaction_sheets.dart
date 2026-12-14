import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../data/petty_cash_store.dart';
import '../models/petty_cash_models.dart';
import '../utils/formatters.dart';

const _expenseCategories = [
  'ATK',
  'Konsumsi',
  'Transportasi',
  'Perlengkapan',
  'Kurir / Ongkir',
  'Lainnya',
];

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
  DateTime value,
  ValueChanged<DateTime> onChanged,
) {
  return OutlinedButton.icon(
    onPressed: () async {
      final picked = await _pickDateTime(context, value);
      if (picked != null) onChanged(picked);
    },
    icon: const Icon(Icons.calendar_today_outlined, size: 18),
    label: Text('Tanggal & Jam: ${formatShortDate(value)}'),
  );
}

Future<void> showQuickDraftSheet(
  BuildContext context,
  PettyCashStore store,
) async {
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
                  'Catat Kilat (Draft)',
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  'Simpan nominal & nota dulu supaya tidak lupa, detail bisa dilengkapi nanti.',
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Nominal (Rp)',
                    prefixText: 'Rp ',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                SegmentedButton<FundingSource>(
                  segments: const [
                    ButtonSegment(
                      value: FundingSource.officeCash,
                      label: Text('Uang Kantor'),
                      icon: Icon(Icons.account_balance_wallet_outlined),
                    ),
                    ButtonSegment(
                      value: FundingSource.personalCash,
                      label: Text('Uang Pribadi'),
                      icon: Icon(Icons.person_outline),
                    ),
                  ],
                  selected: {source},
                  onSelectionChanged: (val) =>
                      setState(() => source = val.first),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Catatan singkat (opsional)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                _dateTimePickerTile(
                  ctx,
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
                    receiptPath == null
                        ? 'Lampirkan Foto Nota (Opsional)'
                        : 'Nota Terlampir',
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
                      category: 'Lainnya',
                      note: noteCtrl.text.trim(),
                      receiptPath: receiptPath,
                      isDraft: true,
                      createdAt: selectedDate,
                    );
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('Simpan Draft'),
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
  PettyCashStore store,
) async {
  final amountCtrl = TextEditingController();
  final noteCtrl = TextEditingController();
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
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Terima Dana dari Kantor',
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Nominal Diterima (Rp)',
                    prefixText: 'Rp ',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Keterangan (mis. Drop kas minggu ini)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                _dateTimePickerTile(
                  ctx,
                  selectedDate,
                  (d) => setState(() => selectedDate = d),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () async {
                    final amount = _parseAmount(amountCtrl.text);
                    if (amount <= 0) return;
                    await store.addTopUp(
                      amount: amount,
                      note: noteCtrl.text.trim(),
                      createdAt: selectedDate,
                    );
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('Simpan Dana Masuk'),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

Future<void> showDirectExpenseSheet(
  BuildContext context,
  PettyCashStore store,
) async {
  final amountCtrl = TextEditingController();
  final noteCtrl = TextEditingController();
  var source = FundingSource.officeCash;
  var category = _expenseCategories.first;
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
                    'Catat Belanja Langsung',
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: amountCtrl,
                    keyboardType: TextInputType.number,
                    autofocus: true,
                    decoration: const InputDecoration(
                      labelText: 'Nominal Belanja (Rp)',
                      prefixText: 'Rp ',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<FundingSource>(
                    segments: const [
                      ButtonSegment(
                        value: FundingSource.officeCash,
                        label: Text('Pakai Uang Kantor'),
                      ),
                      ButtonSegment(
                        value: FundingSource.personalCash,
                        label: Text('Talangan Pribadi'),
                      ),
                    ],
                    selected: {source},
                    onSelectionChanged: (val) =>
                        setState(() => source = val.first),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: const InputDecoration(
                      labelText: 'Kategori',
                      border: OutlineInputBorder(),
                    ),
                    items: _expenseCategories
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => category = val);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Keterangan / Keperluan',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _dateTimePickerTile(
                    ctx,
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
                      receiptPath == null
                          ? 'Lampirkan Foto Nota'
                          : 'Foto Nota Terlampir',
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
                        category: category,
                        note: noteCtrl.text.trim(),
                        receiptPath: receiptPath,
                        createdAt: selectedDate,
                      );
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    child: const Text('Simpan Pengeluaran'),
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
  final memberCtrl = TextEditingController();
  final amountCtrl = TextEditingController();
  final purposeCtrl = TextEditingController();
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
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Beri Kasbon ke Anggota Tim',
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: memberCtrl,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Nama Anggota Tim',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Nominal Diberikan (Rp)',
                    prefixText: 'Rp ',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: purposeCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Keperluan Belanja',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                _dateTimePickerTile(
                  ctx,
                  selectedDate,
                  (d) => setState(() => selectedDate = d),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () async {
                    final amount = _parseAmount(amountCtrl.text);
                    final member = memberCtrl.text.trim();
                    final purpose = purposeCtrl.text.trim();
                    if (amount <= 0 || member.isEmpty) return;

                    await store.addKasbon(
                      memberName: member,
                      amount: amount,
                      purpose:
                          purpose.isEmpty ? 'Belanja operasional' : purpose,
                      createdAt: selectedDate,
                    );
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('Catat Kasbon'),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

Future<void> showSettleKasbonSheet(
  BuildContext context,
  PettyCashStore store,
  KasbonRecord kasbon,
) async {
  final spentCtrl = TextEditingController(text: kasbon.initialAmount.toString());
  final noteCtrl = TextEditingController();
  var isChangeReturned = true;
  var shortfallSource = FundingSource.officeCash;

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
                    'Laporan Kasbon: ${kasbon.memberName}',
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Uang awal: ${formatRupiah(kasbon.initialAmount)} • ${kasbon.purpose}',
                    style: Theme.of(ctx).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: spentCtrl,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Total Belanja Sesuai Nota (Rp)',
                      prefixText: 'Rp ',
                      border: OutlineInputBorder(),
                      helperText: 'Isi 0 jika batal belanja & uang kembali penuh',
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
                            'Sisa Uang: ${formatRupiah(diff)}',
                            style: Theme.of(ctx).textTheme.titleMedium,
                          ),
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            value: isChangeReturned,
                            onChanged: (val) => setState(
                              () => isChangeReturned = val ?? true,
                            ),
                            title: const Text(
                              'Sisa uang sudah dikembalikan ke tanganmu',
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
                            'Kurang Bayar (Nombok): ${formatRupiah(diff.abs())}',
                            style: Theme.of(ctx).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          const Text('Kekurangan diganti pakai:'),
                          const SizedBox(height: 8),
                          SegmentedButton<FundingSource>(
                            segments: const [
                              ButtonSegment(
                                value: FundingSource.officeCash,
                                label: Text('Kas Kantor'),
                              ),
                              ButtonSegment(
                                value: FundingSource.personalCash,
                                label: Text('Uang Pribadi'),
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
                    decoration: const InputDecoration(
                      labelText: 'Catatan penyelesaian (opsional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () async {
                      await store.settleKasbon(
                        kasbonId: kasbon.id,
                        spentAmount: spent,
                        isChangeReturned: isChangeReturned,
                        shortfallSource: shortfallSource,
                        settlementNote: noteCtrl.text.trim(),
                      );
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    child: const Text('Selesaikan Kasbon'),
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
) async {
  final amountCtrl = TextEditingController(text: tx.amount.toString());
  final noteCtrl = TextEditingController(
    text: tx.note == 'Catat kilat (lengkapi nanti)' ? '' : tx.note,
  );
  var source = tx.fundingSource;
  var category = _expenseCategories.contains(tx.category)
      ? tx.category
      : _expenseCategories.first;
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
                    'Lengkapi Catatan Draft',
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: amountCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Nominal (Rp)',
                      prefixText: 'Rp ',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<FundingSource>(
                    segments: const [
                      ButtonSegment(
                        value: FundingSource.officeCash,
                        label: Text('Uang Kantor'),
                      ),
                      ButtonSegment(
                        value: FundingSource.personalCash,
                        label: Text('Talangan Pribadi'),
                      ),
                    ],
                    selected: {source},
                    onSelectionChanged: (val) =>
                        setState(() => source = val.first),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: const InputDecoration(
                      labelText: 'Kategori',
                      border: OutlineInputBorder(),
                    ),
                    items: _expenseCategories
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => category = val);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Keterangan / Keperluan',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _dateTimePickerTile(
                    ctx,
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
                      receiptPath == null
                          ? 'Lampirkan Foto Nota'
                          : 'Foto Nota Terlampir',
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () async {
                      final amount = _parseAmount(amountCtrl.text);
                      if (amount <= 0) return;
                      await store.completeDraftTransaction(
                        txId: tx.id,
                        amount: amount,
                        category: category,
                        note: noteCtrl.text.trim(),
                        fundingSource: source,
                        receiptPath: receiptPath,
                        createdAt: selectedDate,
                      );
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    child: const Text('Tandai Selesai'),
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

Future<void> showCashOpnameSheet(
  BuildContext context,
  PettyCashStore store,
) async {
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
                    'Cek Uang Fisik (Cash Opname)',
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Hitung uang tunai kantor yang benar-benar ada di dompet/amplopmu sekarang.',
                    style: Theme.of(ctx).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  ListTile(
                    tileColor: Theme.of(ctx).colorScheme.surfaceContainerHighest,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    title: const Text('Saldo Catatan Aplikasi'),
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
                    decoration: const InputDecoration(
                      labelText: 'Uang Fisik di Tangan (Rp)',
                      prefixText: 'Rp ',
                      border: OutlineInputBorder(),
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            diff == 0
                                ? 'Cocok! Uang fisik sesuai dengan catatan.'
                                : diff < 0
                                    ? 'Uang fisik kurang ${formatRupiah(diff.abs())}'
                                    : 'Uang fisik lebih ${formatRupiah(diff)}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          if (diff < 0)
                            const Padding(
                              padding: EdgeInsets.only(top: 4),
                              child: Text(
                                'Kemungkinan ada pengeluaran atau kasbon yang lupa dicatat.',
                              ),
                            )
                          else if (diff > 0)
                            const Padding(
                              padding: EdgeInsets.only(top: 4),
                              child: Text(
                                'Kemungkinan ada dana masuk/kembalian yang belum dicatat, atau uang pribadimu ikut tercampur.',
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (diff != 0)
                      FilledButton(
                        onPressed: () async {
                          await store.applyCashOpnameAdjustment(
                            physicalAmount: physical,
                            asDraft: diff < 0,
                          );
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        child: Text(
                          diff < 0
                              ? 'Catat Selisih sebagai Draft'
                              : 'Catat Penyesuaian Saldo',
                        ),
                      )
                    else
                      FilledButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Selesai'),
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
