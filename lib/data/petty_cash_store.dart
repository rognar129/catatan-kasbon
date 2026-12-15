import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n/app_strings.dart';
import '../models/petty_cash_models.dart';

class PettyCashStore extends ChangeNotifier {
  static const _txKey = 'petty_cash_transactions_v1';
  static const _kasbonKey = 'petty_cash_kasbons_v1';
  static const _categoriesKey = 'petty_cash_categories_v1';
  static const _langKey = 'petty_cash_language_v1';

  static const defaultCategories = [
    'ATK',
    'Konsumsi',
    'Transportasi',
    'Perlengkapan',
    'Kurir / Ongkir',
    'Lainnya',
  ];

  final List<PettyCashTransaction> _transactions = [];
  final List<KasbonRecord> _kasbons = [];
  final List<String> _categories = List.of(defaultCategories);
  AppLanguage _language = AppLanguage.id;
  bool _isLoaded = false;

  bool get isLoaded => _isLoaded;
  AppLanguage get language => _language;
  AppStrings get s => AppStrings(_language);

  List<String> get categories => List.unmodifiable(_categories);

  List<PettyCashTransaction> get transactions =>
      List.unmodifiable(_transactions);

  List<KasbonRecord> get kasbons => List.unmodifiable(_kasbons);

  List<KasbonRecord> get activeKasbons =>
      _kasbons.where((k) => k.status == KasbonStatus.active).toList();

  List<KasbonRecord> get pendingReturnKasbons =>
      _kasbons.where((k) => k.pendingChange > 0).toList();

  List<PettyCashTransaction> get unreimbursedPersonalExpenses => _transactions
      .where(
        (t) =>
            t.type == TransactionType.expense &&
            t.fundingSource == FundingSource.personalCash &&
            !t.isReimbursed,
      )
      .toList();

  List<PettyCashTransaction> get draftTransactions =>
      _transactions.where((t) => t.isDraft).toList();

  int get officeCashBalance {
    var balance = 0;
    for (final tx in _transactions) {
      if (tx.fundingSource != FundingSource.officeCash) continue;
      switch (tx.type) {
        case TransactionType.topUp:
        case TransactionType.kasbonReturn:
          balance += tx.amount;
        case TransactionType.expense:
        case TransactionType.kasbonOut:
        case TransactionType.reimbursePersonal:
          balance -= tx.amount;
      }
    }
    return balance;
  }

  int get activeKasbonTotal =>
      activeKasbons.fold(0, (sum, item) => sum + item.remainingWithMember);

  int get pendingKasbonChangeTotal =>
      pendingReturnKasbons.fold(0, (sum, item) => sum + item.pendingChange);

  int get unreimbursedPersonalTotal => unreimbursedPersonalExpenses.fold(
        0,
        (sum, item) => sum + item.amount,
      );

  int get totalTopUp => _transactions
      .where((t) => t.type == TransactionType.topUp)
      .fold(0, (sum, item) => sum + item.amount);

  int get totalDirectExpense => _transactions
      .where((t) => t.type == TransactionType.expense)
      .fold(0, (sum, item) => sum + item.amount);

  String _nextId(String prefix) =>
      '${prefix}_${DateTime.now().microsecondsSinceEpoch}';

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final txRaw = prefs.getString(_txKey);
    final kasbonRaw = prefs.getString(_kasbonKey);
    final savedCats = prefs.getStringList(_categoriesKey);
    final savedLang = prefs.getString(_langKey);

    if (savedLang != null) {
      _language = AppLanguage.values.firstWhere(
        (e) => e.name == savedLang,
        orElse: () => AppLanguage.id,
      );
    }

    if (savedCats != null && savedCats.isNotEmpty) {
      _categories
        ..clear()
        ..addAll(savedCats);
    }

    _transactions.clear();
    if (txRaw != null && txRaw.isNotEmpty) {
      final decoded = jsonDecode(txRaw) as List<dynamic>;
      _transactions.addAll(
        decoded
            .map((e) => PettyCashTransaction.fromJson(e as Map<String, dynamic>)),
      );
    }

    _kasbons.clear();
    if (kasbonRaw != null && kasbonRaw.isNotEmpty) {
      final decoded = jsonDecode(kasbonRaw) as List<dynamic>;
      _kasbons.addAll(
        decoded.map((e) => KasbonRecord.fromJson(e as Map<String, dynamic>)),
      );
    }

    _sortAll();
    _isLoaded = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _txKey,
      jsonEncode(_transactions.map((e) => e.toJson()).toList()),
    );
    await prefs.setString(
      _kasbonKey,
      jsonEncode(_kasbons.map((e) => e.toJson()).toList()),
    );
    await prefs.setStringList(_categoriesKey, _categories);
    await prefs.setString(_langKey, _language.name);
  }

  void _sortAll() {
    _transactions.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    _kasbons.sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<void> setLanguage(AppLanguage lang) async {
    if (_language == lang) return;
    _language = lang;
    notifyListeners();
    await _persist();
  }

  Future<void> toggleLanguage() {
    return setLanguage(
      _language == AppLanguage.id ? AppLanguage.en : AppLanguage.id,
    );
  }

  Future<void> addCategory(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final exists = _categories.any(
      (c) => c.toLowerCase() == trimmed.toLowerCase(),
    );
    if (exists) return;
    _categories.add(trimmed);
    notifyListeners();
    await _persist();
  }

  Future<void> removeCategory(String name) async {
    if (_categories.length <= 1) return;
    _categories.remove(name);
    notifyListeners();
    await _persist();
  }

  Future<void> addTopUp({
    required int amount,
    String receivedFrom = '',
    required String note,
    String? receiptPath,
    DateTime? createdAt,
  }) async {
    final fromText = receivedFrom.trim();
    _transactions.add(
      PettyCashTransaction(
        id: _nextId('tx'),
        createdAt: createdAt ?? DateTime.now(),
        type: TransactionType.topUp,
        fundingSource: FundingSource.officeCash,
        amount: amount,
        category: 'Dana Kantor',
        receivedFrom: fromText.isEmpty ? null : fromText,
        note: note.isEmpty
            ? (fromText.isNotEmpty
                ? 'Terima cash dari $fromText'
                : 'Terima dana petty cash')
            : note,
        receiptPath: receiptPath,
      ),
    );
    _sortAll();
    notifyListeners();
    await _persist();
  }

  Future<void> addDirectExpense({
    required int amount,
    required FundingSource fundingSource,
    required String category,
    required String note,
    String? receiptPath,
    bool isDraft = false,
    DateTime? createdAt,
  }) async {
    _transactions.add(
      PettyCashTransaction(
        id: _nextId('tx'),
        createdAt: createdAt ?? DateTime.now(),
        type: TransactionType.expense,
        fundingSource: fundingSource,
        amount: amount,
        category: category,
        note: note.isEmpty ? (isDraft ? 'Catat kilat (lengkapi nanti)' : '-') : note,
        receiptPath: receiptPath,
        isDraft: isDraft,
      ),
    );
    _sortAll();
    notifyListeners();
    await _persist();
  }

  Future<void> updateTransaction({
    required String txId,
    required int amount,
    required String category,
    required String note,
    required FundingSource fundingSource,
    String? receivedFrom,
    DateTime? createdAt,
    String? receiptPath,
    bool? isDraft,
  }) async {
    final idx = _transactions.indexWhere((t) => t.id == txId);
    if (idx == -1) return;
    _transactions[idx] = _transactions[idx].copyWith(
      amount: amount,
      category: category,
      note: note.isEmpty ? '-' : note,
      receivedFrom: receivedFrom ?? _transactions[idx].receivedFrom,
      fundingSource: fundingSource,
      receiptPath: receiptPath ?? _transactions[idx].receiptPath,
      createdAt: createdAt ?? _transactions[idx].createdAt,
      isDraft: isDraft ?? _transactions[idx].isDraft,
    );
    _sortAll();
    notifyListeners();
    await _persist();
  }

  Future<void> completeDraftTransaction({
    required String txId,
    required int amount,
    required String category,
    required String note,
    required FundingSource fundingSource,
    String? receiptPath,
    DateTime? createdAt,
  }) {
    return updateTransaction(
      txId: txId,
      amount: amount,
      category: category,
      note: note,
      fundingSource: fundingSource,
      receiptPath: receiptPath,
      createdAt: createdAt,
      isDraft: false,
    );
  }

  Future<void> deleteTransaction(String txId) async {
    _transactions.removeWhere((t) => t.id == txId);
    notifyListeners();
    await _persist();
  }

  Future<void> updateTransactionDriveUrl(String txId, String driveUrl) async {
    final idx = _transactions.indexWhere((t) => t.id == txId);
    if (idx == -1) return;
    _transactions[idx] = _transactions[idx].copyWith(receiptDriveUrl: driveUrl);
    notifyListeners();
    await _persist();
  }

  Future<void> applyCashOpnameAdjustment({
    required int physicalAmount,
    bool asDraft = false,
  }) async {
    final diff = physicalAmount - officeCashBalance;
    if (diff == 0) return;

    if (diff < 0) {
      _transactions.add(
        PettyCashTransaction(
          id: _nextId('tx'),
          createdAt: DateTime.now(),
          type: TransactionType.expense,
          fundingSource: FundingSource.officeCash,
          amount: diff.abs(),
          category: 'Penyesuaian Opname',
          note: asDraft
              ? 'Selisih kurang saat cek fisik (lengkapi catatan)'
              : 'Selisih kurang saat cek fisik uang tunai',
          isDraft: asDraft,
        ),
      );
    } else {
      _transactions.add(
        PettyCashTransaction(
          id: _nextId('tx'),
          createdAt: DateTime.now(),
          type: TransactionType.topUp,
          fundingSource: FundingSource.officeCash,
          amount: diff,
          category: 'Penyesuaian Opname',
          note: 'Selisih lebih saat cek fisik uang tunai',
        ),
      );
    }
    _sortAll();
    notifyListeners();
    await _persist();
  }

  String buildCsvReport() {
    String esc(String v) => '"${v.replaceAll('"', '""')}"';
    final buf = StringBuffer();
    buf.writeln('PETTY CASH MANAGEMENT REPORT');
    buf.writeln('Office Cash on Hand,$officeCashBalance');
    buf.writeln('Cash with Team,$activeKasbonTotal');
    buf.writeln('Personal Advance,$unreimbursedPersonalTotal');
    buf.writeln('');
    buf.writeln(
      'ID,Time,Type,Funding Source,From,Category,Amount,Note,Status,Receipt Link',
    );
    for (final tx in _transactions) {
      buf.writeln([
        esc(tx.id),
        esc(tx.createdAt.toIso8601String()),
        esc(tx.type.name),
        esc(tx.fundingSource == FundingSource.officeCash
            ? 'Kas Kantor'
            : 'Uang Pribadi'),
        esc(tx.receivedFrom ?? ''),
        esc(tx.category),
        tx.amount.toString(),
        esc(tx.note),
        esc(tx.isDraft ? 'Draft' : 'Selesai'),
        esc(tx.receiptDriveUrl ?? ''),
      ].join(','));
    }
    buf.writeln('');
    buf.writeln(
      'Kasbon ID,Time,Email,Name,Purpose,Initial Amount,Status,Spent,Remaining,Returned',
    );
    for (final kb in _kasbons) {
      buf.writeln([
        esc(kb.id),
        esc(kb.createdAt.toIso8601String()),
        esc(kb.memberEmail),
        esc(kb.memberName),
        esc(kb.purpose),
        kb.initialAmount.toString(),
        esc(kb.status == KasbonStatus.active ? 'Berjalan' : 'Selesai'),
        kb.spentAmount.toString(),
        kb.returnedAmount.toString(),
        esc(kb.isChangeReturned ? 'Ya' : 'Belum'),
      ].join(','));
    }
    return buf.toString();
  }

  String buildTsvReport({
    List<PettyCashTransaction>? txList,
    List<KasbonRecord>? kasbonList,
  }) {
    final txs = txList ?? _transactions;
    final kbs = kasbonList ?? _kasbons;
    String clean(String v) => v.replaceAll('\t', ' ').replaceAll('\n', ' ');
    final buf = StringBuffer();
    buf.writeln('PETTY CASH MANAGEMENT REPORT');
    buf.writeln('Kas Kantor di Tangan\t$officeCashBalance');
    buf.writeln('Uang di Tim\t$activeKasbonTotal');
    buf.writeln('Talangan Pribadi\t$unreimbursedPersonalTotal');
    buf.writeln('');
    buf.writeln(
      'ID\tWaktu\tJenis\tSumber Dana\tDari\tKategori\tNominal\tKeterangan\tStatus',
    );
    for (final tx in txs) {
      buf.writeln([
        clean(tx.id),
        clean(tx.createdAt.toIso8601String()),
        clean(tx.type.name),
        clean(tx.fundingSource == FundingSource.officeCash
            ? 'Kas Kantor'
            : 'Uang Pribadi'),
        clean(tx.receivedFrom ?? ''),
        clean(tx.category),
        tx.amount.toString(),
        clean(tx.note),
        clean(tx.isDraft ? 'Draft' : 'Selesai'),
      ].join('\t'));
    }
    buf.writeln('');
    buf.writeln(
      'Kasbon ID\tWaktu\tEmail\tNama\tKeperluan\tNominal Awal\tTotal Belanja\tSisa\tStatus',
    );
    for (final kb in kbs) {
      buf.writeln([
        clean(kb.id),
        clean(kb.createdAt.toIso8601String()),
        clean(kb.memberEmail),
        clean(kb.memberName),
        clean(kb.purpose),
        kb.initialAmount.toString(),
        kb.totalUsed.toString(),
        kb.remainingWithMember.toString(),
        clean(kb.status == KasbonStatus.active ? 'Berjalan' : 'Selesai'),
      ].join('\t'));
    }
    return buf.toString();
  }

  String buildWhatsAppSummary({
    List<PettyCashTransaction>? txList,
    List<KasbonRecord>? kasbonList,
    String periodLabel = '',
  }) {
    final txs = txList ?? _transactions;
    final kbs = kasbonList ?? activeKasbons;
    final buf = StringBuffer();
    buf.writeln('*PETTY CASH MANAGEMENT REPORT*');
    if (periodLabel.isNotEmpty) {
      buf.writeln('Periode: $periodLabel');
    }
    buf.writeln('Kas Kantor di Tangan: $officeCashBalance');
    buf.writeln('Uang di Tim (Kasbon): $activeKasbonTotal');
    buf.writeln('Talangan Pribadi: $unreimbursedPersonalTotal');

    final totalIn = txs
        .where((t) => t.type == TransactionType.topUp)
        .fold(0, (s, t) => s + t.amount);
    final totalOut = txs
        .where((t) => t.type == TransactionType.expense)
        .fold(0, (s, t) => s + t.amount);
    buf.writeln('');
    buf.writeln('Total Terima Cash: $totalIn');
    buf.writeln('Total Belanja Langsung: $totalOut');

    if (kbs.isNotEmpty) {
      buf.writeln('');
      buf.writeln('*Kasbon Tim:*');
      for (final kb in kbs) {
        buf.writeln(
          '- ${kb.displayTarget}: ${kb.initialAmount} (Terpakai: ${kb.totalUsed}, Sisa: ${kb.remainingWithMember})',
        );
      }
    }
    return buf.toString();
  }

  Future<void> addKasbon({
    required String memberEmail,
    String memberName = '',
    required int amount,
    required String purpose,
    String? receiptPath,
    DateTime? createdAt,
  }) async {
    final kasbonId = _nextId('kb');
    final now = createdAt ?? DateTime.now();
    final email = memberEmail.trim();
    final name = memberName.trim();

    _kasbons.add(
      KasbonRecord(
        id: kasbonId,
        createdAt: now,
        memberEmail: email,
        memberName: name,
        purpose: purpose,
        initialAmount: amount,
        status: KasbonStatus.active,
        receiptPath: receiptPath,
      ),
    );

    final targetLabel = name.isNotEmpty ? '$name ($email)' : email;
    _transactions.add(
      PettyCashTransaction(
        id: _nextId('tx'),
        createdAt: now,
        type: TransactionType.kasbonOut,
        fundingSource: FundingSource.officeCash,
        amount: amount,
        category: 'Kasbon Tim',
        note: 'Kasbon ke $targetLabel ($purpose)',
        kasbonId: kasbonId,
        receiptPath: receiptPath,
      ),
    );

    _sortAll();
    notifyListeners();
    await _persist();
  }

  KasbonRecord? getKasbonById(String kasbonId) {
    final idx = _kasbons.indexWhere((k) => k.id == kasbonId);
    return idx == -1 ? null : _kasbons[idx];
  }

  Future<void> updateKasbon({
    required String kasbonId,
    required String memberEmail,
    String memberName = '',
    required int initialAmount,
    required String purpose,
    String? receiptPath,
    DateTime? createdAt,
  }) async {
    final idx = _kasbons.indexWhere((k) => k.id == kasbonId);
    if (idx == -1) return;

    final existing = _kasbons[idx];
    final newCreatedAt = createdAt ?? existing.createdAt;
    final email = memberEmail.trim();
    final name = memberName.trim();
    var returnedAmount = existing.returnedAmount;
    if (existing.status == KasbonStatus.settled) {
      final diff = initialAmount - existing.spentAmount;
      returnedAmount = diff > 0 ? diff : 0;
    }

    _kasbons[idx] = existing.copyWith(
      memberEmail: email,
      memberName: name,
      initialAmount: initialAmount,
      purpose: purpose,
      createdAt: newCreatedAt,
      receiptPath: receiptPath ?? existing.receiptPath,
      returnedAmount: returnedAmount,
    );

    final targetLabel = name.isNotEmpty ? '$name ($email)' : email;
    final txIdx = _transactions.indexWhere(
      (t) => t.kasbonId == kasbonId && t.type == TransactionType.kasbonOut,
    );
    if (txIdx != -1) {
      _transactions[txIdx] = _transactions[txIdx].copyWith(
        amount: initialAmount,
        note: 'Kasbon ke $targetLabel ($purpose)',
        createdAt: newCreatedAt,
        receiptPath: receiptPath ?? _transactions[txIdx].receiptPath,
      );
    }

    _sortAll();
    notifyListeners();
    await _persist();
  }

  Future<void> deleteKasbon(String kasbonId) async {
    _kasbons.removeWhere((k) => k.id == kasbonId);
    _transactions.removeWhere((t) => t.kasbonId == kasbonId);
    _sortAll();
    notifyListeners();
    await _persist();
  }

  Future<void> addKasbonUsage({
    required String kasbonId,
    required KasbonUsageItem item,
  }) async {
    final idx = _kasbons.indexWhere((k) => k.id == kasbonId);
    if (idx == -1) return;
    final existing = _kasbons[idx];
    final updatedUsages = [...existing.usages, item];
    final totalSpent = updatedUsages.fold(0, (sum, u) => sum + u.amount);

    _kasbons[idx] = existing.copyWith(
      usages: updatedUsages,
      spentAmount: totalSpent,
    );
    notifyListeners();
    await _persist();
  }

  Future<void> removeKasbonUsage({
    required String kasbonId,
    required String usageId,
  }) async {
    final idx = _kasbons.indexWhere((k) => k.id == kasbonId);
    if (idx == -1) return;
    final existing = _kasbons[idx];
    final updatedUsages =
        existing.usages.where((u) => u.id != usageId).toList();
    final totalSpent = updatedUsages.fold(0, (sum, u) => sum + u.amount);

    _kasbons[idx] = existing.copyWith(
      usages: updatedUsages,
      spentAmount: totalSpent,
    );
    notifyListeners();
    await _persist();
  }

  Future<void> settleKasbon({
    required String kasbonId,
    required int spentAmount,
    required bool isChangeReturned,
    List<KasbonUsageItem> usages = const [],
    FundingSource shortfallSource = FundingSource.officeCash,
    String? settlementNote,
    String? receiptPath,
  }) async {
    final idx = _kasbons.indexWhere((k) => k.id == kasbonId);
    if (idx == -1) return;

    final existing = _kasbons[idx];
    final now = DateTime.now();
    final diff = existing.initialAmount - spentAmount;
    final returnedAmount = diff > 0 ? diff : 0;

    _kasbons[idx] = existing.copyWith(
      status: KasbonStatus.settled,
      spentAmount: spentAmount,
      returnedAmount: returnedAmount,
      isChangeReturned: returnedAmount == 0 ? true : isChangeReturned,
      settledAt: now,
      settlementNote: settlementNote,
      settlementReceiptPath: receiptPath,
      usages: usages,
    );

    if (returnedAmount > 0 && isChangeReturned) {
      _transactions.add(
        PettyCashTransaction(
          id: _nextId('tx'),
          createdAt: now,
          type: TransactionType.kasbonReturn,
          fundingSource: FundingSource.officeCash,
          amount: returnedAmount,
          category: 'Kembalian Kasbon',
          note: 'Kembalian kasbon dari ${existing.displayTarget}',
          kasbonId: kasbonId,
          receiptPath: receiptPath,
        ),
      );
    } else if (diff < 0) {
      final shortfall = diff.abs();
      _transactions.add(
        PettyCashTransaction(
          id: _nextId('tx'),
          createdAt: now,
          type: TransactionType.expense,
          fundingSource: shortfallSource,
          amount: shortfall,
          category: 'Tambahan Kasbon',
          note:
              'Kurang bayar kasbon ${existing.displayTarget} (${existing.purpose})',
          kasbonId: kasbonId,
          receiptPath: receiptPath,
        ),
      );
    }

    _sortAll();
    notifyListeners();
    await _persist();
  }

  Future<void> markKasbonChangeReturned(String kasbonId) async {
    final idx = _kasbons.indexWhere((k) => k.id == kasbonId);
    if (idx == -1) return;
    final existing = _kasbons[idx];
    if (existing.pendingChange <= 0) return;

    _kasbons[idx] = existing.copyWith(isChangeReturned: true);
    _transactions.add(
      PettyCashTransaction(
        id: _nextId('tx'),
        createdAt: DateTime.now(),
        type: TransactionType.kasbonReturn,
        fundingSource: FundingSource.officeCash,
        amount: existing.pendingChange,
        category: 'Kembalian Kasbon',
        note: 'Kembalian kasbon dari ${existing.displayTarget}',
        kasbonId: kasbonId,
      ),
    );

    _sortAll();
    notifyListeners();
    await _persist();
  }

  Future<void> reimburseAllPersonal({required bool payFromOfficeCash}) async {
    final pending = unreimbursedPersonalExpenses;
    if (pending.isEmpty) return;

    var total = 0;
    for (var i = 0; i < _transactions.length; i++) {
      final tx = _transactions[i];
      if (tx.type == TransactionType.expense &&
          tx.fundingSource == FundingSource.personalCash &&
          !tx.isReimbursed) {
        total += tx.amount;
        _transactions[i] = tx.copyWith(isReimbursed: true);
      }
    }

    if (total > 0) {
      _transactions.add(
        PettyCashTransaction(
          id: _nextId('tx'),
          createdAt: DateTime.now(),
          type: TransactionType.reimbursePersonal,
          fundingSource: payFromOfficeCash
              ? FundingSource.officeCash
              : FundingSource.personalCash,
          amount: total,
          category: 'Ganti Talangan',
          note: payFromOfficeCash
              ? 'Ganti talangan pribadi dari Kas Kantor'
              : 'Talangan pribadi diganti langsung oleh kantor',
          isReimbursed: true,
        ),
      );
    }

    _sortAll();
    notifyListeners();
    await _persist();
  }

  Future<void> seedDemoData() async {
    _transactions.clear();
    _kasbons.clear();
    final now = DateTime.now();

    _transactions.addAll([
      PettyCashTransaction(
        id: 'demo_1',
        createdAt: now.subtract(const Duration(days: 2)),
        type: TransactionType.topUp,
        fundingSource: FundingSource.officeCash,
        amount: 2000000,
        category: 'Dana Kantor',
        receivedFrom: 'Finance Kantor',
        note: 'Drop dana petty cash minggu ini',
      ),
      PettyCashTransaction(
        id: 'demo_2',
        createdAt: now.subtract(const Duration(days: 1, hours: 3)),
        type: TransactionType.expense,
        fundingSource: FundingSource.officeCash,
        amount: 125000,
        category: 'ATK',
        note: 'Beli kertas A4 & tinta printer',
      ),
      PettyCashTransaction(
        id: 'demo_3',
        createdAt: now.subtract(const Duration(hours: 6)),
        type: TransactionType.expense,
        fundingSource: FundingSource.personalCash,
        amount: 65000,
        category: 'Konsumsi',
        note: 'Air mineral & snack rapat (pakai uang pribadi)',
      ),
      PettyCashTransaction(
        id: 'demo_4',
        createdAt: now.subtract(const Duration(hours: 2)),
        type: TransactionType.kasbonOut,
        fundingSource: FundingSource.officeCash,
        amount: 300000,
        category: 'Kasbon Tim',
        note: 'Kasbon ke Budi (budi@kantor.com) (Beli perlengkapan gudang)',
        kasbonId: 'kb_demo_1',
      ),
    ]);

    _kasbons.add(
      KasbonRecord(
        id: 'kb_demo_1',
        createdAt: now.subtract(const Duration(hours: 2)),
        memberEmail: 'budi@kantor.com',
        memberName: 'Budi',
        purpose: 'Beli perlengkapan gudang',
        initialAmount: 300000,
        status: KasbonStatus.active,
      ),
    );

    _sortAll();
    notifyListeners();
    await _persist();
  }

  Future<void> clearAll() async {
    _transactions.clear();
    _kasbons.clear();
    notifyListeners();
    await _persist();
  }
}
