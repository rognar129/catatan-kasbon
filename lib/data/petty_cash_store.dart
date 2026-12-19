import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n/app_strings.dart';
import '../models/petty_cash_models.dart';

class PettyCashStore extends ChangeNotifier {
  static const _txKey = 'petty_cash_transactions_v1';
  static const _kasbonKey = 'petty_cash_kasbons_v1';
  static const _pocketsKey = 'petty_cash_pockets_v1';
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

  static const List<PocketCard> defaultPockets = [
    PocketCard(
      id: PocketCard.defaultOfficeCashId,
      name: 'Cash on Hand',
      type: PocketType.cashWallet,
      colorValue: 0xFF00796B,
      isDefault: true,
    ),
    PocketCard(
      id: PocketCard.defaultTeamAdvanceId,
      name: 'Uang di Tim',
      type: PocketType.advance,
      colorValue: 0xFF3949AB,
      isDefault: true,
    ),
    PocketCard(
      id: PocketCard.defaultPersonalAdvanceId,
      name: 'Talangan Pribadi',
      type: PocketType.reimbursement,
      colorValue: 0xFFD84315,
      isDefault: true,
    ),
  ];

  final List<PettyCashTransaction> _transactions = [];
  final List<KasbonRecord> _kasbons = [];
  final List<PocketCard> _pockets = List.of(defaultPockets);
  final List<String> _categories = List.of(defaultCategories);
  AppLanguage _language = AppLanguage.id;
  bool _isLoaded = false;

  bool get isLoaded => _isLoaded;
  AppLanguage get language => _language;
  AppStrings get s => AppStrings(_language);

  List<String> get categories => List.unmodifiable(_categories);
  List<PocketCard> get pockets => List.unmodifiable(_pockets);

  List<PocketCard> get cashWalletPockets =>
      _pockets.where((p) => p.type == PocketType.cashWallet).toList();

  List<PocketCard> get advancePockets =>
      _pockets.where((p) => p.type == PocketType.advance).toList();

  List<PocketCard> get reimbursementPockets =>
      _pockets.where((p) => p.type == PocketType.reimbursement).toList();

  List<PocketCard> get expenseSelectablePockets => _pockets
      .where(
        (p) =>
            p.type == PocketType.cashWallet ||
            p.type == PocketType.reimbursement,
      )
      .toList();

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

  PocketCard? getPocketById(String id) {
    final idx = _pockets.indexWhere((p) => p.id == id);
    return idx == -1 ? null : _pockets[idx];
  }

  String pocketName(String id) => getPocketById(id)?.name ?? id;

  int getPocketBalance(PocketCard pocket) {
    switch (pocket.type) {
      case PocketType.cashWallet:
        var balance = 0;
        for (final tx in _transactions) {
          if (tx.type == TransactionType.transfer) {
            if (tx.pocketId == pocket.id) balance -= tx.amount;
            if (tx.toPocketId == pocket.id) balance += tx.amount;
            continue;
          }
          if (tx.pocketId != pocket.id) continue;
          switch (tx.type) {
            case TransactionType.topUp:
            case TransactionType.kasbonReturn:
              balance += tx.amount;
            case TransactionType.expense:
            case TransactionType.kasbonOut:
            case TransactionType.reimbursePersonal:
              balance -= tx.amount;
            case TransactionType.transfer:
              break;
          }
        }
        return balance;
      case PocketType.advance:
        return activeKasbons
            .where((k) => k.advancePocketId == pocket.id)
            .fold(0, (sum, item) => sum + item.remainingWithMember);
      case PocketType.reimbursement:
        return _transactions
            .where(
              (t) =>
                  t.type == TransactionType.expense &&
                  t.pocketId == pocket.id &&
                  !t.isReimbursed,
            )
            .fold(0, (sum, item) => sum + item.amount);
    }
  }

  int get officeCashBalance {
    final p = getPocketById(PocketCard.defaultOfficeCashId);
    if (p != null) return getPocketBalance(p);
    return totalAllCashWallets;
  }

  int get totalAllCashWallets =>
      cashWalletPockets.fold(0, (sum, p) => sum + getPocketBalance(p));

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

  List<PettyCashTransaction> transactionsForPocket(String? pocketId) {
    if (pocketId == null || pocketId.isEmpty) return _transactions;
    return _transactions
        .where((t) => t.pocketId == pocketId || t.toPocketId == pocketId)
        .toList();
  }

  List<KasbonRecord> kasbonsForPocket(String? pocketId) {
    if (pocketId == null || pocketId.isEmpty) return _kasbons;
    return _kasbons
        .where(
          (k) =>
              k.sourcePocketId == pocketId || k.advancePocketId == pocketId,
        )
        .toList();
  }

  String _nextId(String prefix) =>
      '${prefix}_${DateTime.now().microsecondsSinceEpoch}';

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final txRaw = prefs.getString(_txKey);
    final kasbonRaw = prefs.getString(_kasbonKey);
    final pocketsRaw = prefs.getString(_pocketsKey);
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

    _pockets.clear();
    if (pocketsRaw != null && pocketsRaw.isNotEmpty) {
      final decoded = jsonDecode(pocketsRaw) as List<dynamic>;
      _pockets.addAll(
        decoded.map((e) => PocketCard.fromJson(e as Map<String, dynamic>)),
      );
    }
    if (_pockets.isEmpty) {
      _pockets.addAll(defaultPockets);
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
    await prefs.setString(
      _pocketsKey,
      jsonEncode(_pockets.map((e) => e.toJson()).toList()),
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

  Future<PocketCard> addPocket({
    required String name,
    required PocketType type,
    required int colorValue,
  }) async {
    final card = PocketCard(
      id: _nextId('pkt'),
      name: name.trim(),
      type: type,
      colorValue: colorValue,
      isDefault: false,
    );
    _pockets.add(card);
    notifyListeners();
    await _persist();
    return card;
  }

  Future<void> updatePocket({
    required String id,
    required String name,
    required int colorValue,
  }) async {
    final idx = _pockets.indexWhere((p) => p.id == id);
    if (idx == -1) return;
    _pockets[idx] = _pockets[idx].copyWith(
      name: name.trim(),
      colorValue: colorValue,
    );
    notifyListeners();
    await _persist();
  }

  bool canDeletePocket(String id) {
    final p = getPocketById(id);
    if (p == null || _pockets.length <= 1) return false;
    final usedInTx = _transactions.any(
      (t) => t.pocketId == id || t.toPocketId == id,
    );
    final usedInKasbon = _kasbons.any(
      (k) => k.sourcePocketId == id || k.advancePocketId == id,
    );
    return !usedInTx && !usedInKasbon;
  }

  Future<bool> deletePocket(String id) async {
    if (!canDeletePocket(id)) return false;
    _pockets.removeWhere((p) => p.id == id);
    notifyListeners();
    await _persist();
    return true;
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
    String pocketId = PocketCard.defaultOfficeCashId,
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
        pocketId: pocketId,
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

  Future<void> addTransfer({
    required String fromPocketId,
    required String toPocketId,
    required int amount,
    required String note,
    DateTime? createdAt,
  }) async {
    if (fromPocketId == toPocketId || amount <= 0) return;
    final fromName = pocketName(fromPocketId);
    final toName = pocketName(toPocketId);
    _transactions.add(
      PettyCashTransaction(
        id: _nextId('tx'),
        createdAt: createdAt ?? DateTime.now(),
        type: TransactionType.transfer,
        fundingSource: FundingSource.officeCash,
        pocketId: fromPocketId,
        toPocketId: toPocketId,
        amount: amount,
        category: 'Transfer Kas',
        note: note.isEmpty ? '$fromName → $toName' : note,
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
    String? pocketId,
    String? receiptPath,
    bool isDraft = false,
    DateTime? createdAt,
  }) async {
    final resolvedPocketId = pocketId ??
        (fundingSource == FundingSource.personalCash
            ? PocketCard.defaultPersonalAdvanceId
            : PocketCard.defaultOfficeCashId);
    final pocket = getPocketById(resolvedPocketId);
    final resolvedSource = pocket?.type == PocketType.reimbursement
        ? FundingSource.personalCash
        : fundingSource;

    _transactions.add(
      PettyCashTransaction(
        id: _nextId('tx'),
        createdAt: createdAt ?? DateTime.now(),
        type: TransactionType.expense,
        fundingSource: resolvedSource,
        pocketId: resolvedPocketId,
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
    String? pocketId,
    String? receivedFrom,
    DateTime? createdAt,
    String? receiptPath,
    bool? isDraft,
  }) async {
    final idx = _transactions.indexWhere((t) => t.id == txId);
    if (idx == -1) return;
    final resolvedPocketId = pocketId ?? _transactions[idx].pocketId;
    final pocket = getPocketById(resolvedPocketId);
    final resolvedSource = pocket?.type == PocketType.reimbursement
        ? FundingSource.personalCash
        : fundingSource;

    _transactions[idx] = _transactions[idx].copyWith(
      amount: amount,
      category: category,
      note: note.isEmpty ? '-' : note,
      receivedFrom: receivedFrom ?? _transactions[idx].receivedFrom,
      fundingSource: resolvedSource,
      pocketId: resolvedPocketId,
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
    String? pocketId,
    String? receiptPath,
    DateTime? createdAt,
  }) {
    return updateTransaction(
      txId: txId,
      amount: amount,
      category: category,
      note: note,
      fundingSource: fundingSource,
      pocketId: pocketId,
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
    String pocketId = PocketCard.defaultOfficeCashId,
    bool asDraft = false,
  }) async {
    final pocket = getPocketById(pocketId);
    final current = pocket == null ? officeCashBalance : getPocketBalance(pocket);
    final diff = physicalAmount - current;
    if (diff == 0) return;

    if (diff < 0) {
      _transactions.add(
        PettyCashTransaction(
          id: _nextId('tx'),
          createdAt: DateTime.now(),
          type: TransactionType.expense,
          fundingSource: FundingSource.officeCash,
          pocketId: pocketId,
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
          pocketId: pocketId,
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

  String buildCsvReport({
    List<PettyCashTransaction>? txList,
    List<KasbonRecord>? kasbonList,
  }) {
    final txs = txList ?? _transactions;
    final kbs = kasbonList ?? _kasbons;
    String esc(String v) => '"${v.replaceAll('"', '""')}"';
    final buf = StringBuffer();
    buf.writeln('PETTY CASH MANAGEMENT REPORT');
    for (final p in _pockets) {
      buf.writeln('${esc(p.name)},${getPocketBalance(p)}');
    }
    buf.writeln('');
    buf.writeln(
      'ID,Time,Type,Card,From,Category,Amount,Note,Status,Receipt Link',
    );
    for (final tx in txs) {
      buf.writeln([
        esc(tx.id),
        esc(tx.createdAt.toIso8601String()),
        esc(tx.type.name),
        esc(pocketName(tx.pocketId)),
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
    for (final kb in kbs) {
      buf.writeln([
        esc(kb.id),
        esc(kb.createdAt.toIso8601String()),
        esc(kb.memberEmail),
        esc(kb.memberName),
        esc(kb.purpose),
        kb.initialAmount.toString(),
        esc(kb.status == KasbonStatus.active ? 'Berjalan' : 'Selesai'),
        kb.totalUsed.toString(),
        kb.remainingWithMember.toString(),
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
    for (final p in _pockets) {
      buf.writeln('${clean(p.name)}\t${getPocketBalance(p)}');
    }
    buf.writeln('');
    buf.writeln(
      'ID\tWaktu\tJenis\tKartu\tDari\tKategori\tNominal\tKeterangan\tStatus',
    );
    for (final tx in txs) {
      buf.writeln([
        clean(tx.id),
        clean(tx.createdAt.toIso8601String()),
        clean(tx.type.name),
        clean(pocketName(tx.pocketId)),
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
    for (final p in _pockets) {
      buf.writeln('${p.name}: ${getPocketBalance(p)}');
    }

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
    String sourcePocketId = PocketCard.defaultOfficeCashId,
    String advancePocketId = PocketCard.defaultTeamAdvanceId,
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
        sourcePocketId: sourcePocketId,
        advancePocketId: advancePocketId,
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
        pocketId: sourcePocketId,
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
          pocketId: existing.sourcePocketId,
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
          pocketId: shortfallSource == FundingSource.personalCash
              ? PocketCard.defaultPersonalAdvanceId
              : existing.sourcePocketId,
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
        pocketId: existing.sourcePocketId,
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

  Future<void> reimburseAllPersonal({
    required bool payFromOfficeCash,
    String sourcePocketId = PocketCard.defaultOfficeCashId,
  }) async {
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
          pocketId: payFromOfficeCash
              ? sourcePocketId
              : PocketCard.defaultPersonalAdvanceId,
          amount: total,
          category: 'Ganti Talangan',
          note: payFromOfficeCash
              ? 'Ganti talangan pribadi dari ${pocketName(sourcePocketId)}'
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
        pocketId: PocketCard.defaultOfficeCashId,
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
        pocketId: PocketCard.defaultOfficeCashId,
        amount: 125000,
        category: 'ATK',
        note: 'Beli kertas A4 & tinta printer',
      ),
      PettyCashTransaction(
        id: 'demo_3',
        createdAt: now.subtract(const Duration(hours: 6)),
        type: TransactionType.expense,
        fundingSource: FundingSource.personalCash,
        pocketId: PocketCard.defaultPersonalAdvanceId,
        amount: 65000,
        category: 'Konsumsi',
        note: 'Air mineral & snack rapat (pakai uang pribadi)',
      ),
      PettyCashTransaction(
        id: 'demo_4',
        createdAt: now.subtract(const Duration(hours: 2)),
        type: TransactionType.kasbonOut,
        fundingSource: FundingSource.officeCash,
        pocketId: PocketCard.defaultOfficeCashId,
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
        sourcePocketId: PocketCard.defaultOfficeCashId,
        advancePocketId: PocketCard.defaultTeamAdvanceId,
      ),
    );

    _sortAll();
    notifyListeners();
    await _persist();
  }

  Future<void> clearAll() async {
    _transactions.clear();
    _kasbons.clear();
    _pockets
      ..clear()
      ..addAll(defaultPockets);
    notifyListeners();
    await _persist();
  }
}
