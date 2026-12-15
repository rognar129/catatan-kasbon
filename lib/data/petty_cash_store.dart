import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/petty_cash_models.dart';

class PettyCashStore extends ChangeNotifier {
  static const _txKey = 'petty_cash_transactions_v1';
  static const _kasbonKey = 'petty_cash_kasbons_v1';

  final List<PettyCashTransaction> _transactions = [];
  final List<KasbonRecord> _kasbons = [];
  bool _isLoaded = false;

  bool get isLoaded => _isLoaded;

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

  /// Saldo Kas Kantor yang seharusnya ada di tangan saat ini.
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

  /// Total uang kantor yang sedang dipegang anggota tim (belum LPJ).
  int get activeKasbonTotal =>
      activeKasbons.fold(0, (sum, item) => sum + item.initialAmount);

  /// Total sisa uang kasbon yang sudah dilaporkan tapi belum dikembalikan ke tanganmu.
  int get pendingKasbonChangeTotal =>
      pendingReturnKasbons.fold(0, (sum, item) => sum + item.pendingChange);

  /// Total uang pribadimu yang terpakai untuk kantor dan belum diganti.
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
  }

  void _sortAll() {
    _transactions.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    _kasbons.sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<void> addTopUp({
    required int amount,
    required String note,
    String? receiptPath,
    DateTime? createdAt,
  }) async {
    _transactions.add(
      PettyCashTransaction(
        id: _nextId('tx'),
        createdAt: createdAt ?? DateTime.now(),
        type: TransactionType.topUp,
        fundingSource: FundingSource.officeCash,
        amount: amount,
        category: 'Dana Kantor',
        note: note.isEmpty ? 'Terima dana petty cash dari kantor' : note,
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

  /// Mencocokkan uang fisik dengan saldo aplikasi dan mencatat selisihnya.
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
    buf.writeln('RINGKASAN PETTY CASH');
    buf.writeln('Kas Kantor di Tangan,$officeCashBalance');
    buf.writeln('Uang di Tim (Kasbon Aktif),$activeKasbonTotal');
    buf.writeln('Talangan Pribadi Belum Diganti,$unreimbursedPersonalTotal');
    buf.writeln('');
    buf.writeln(
      'ID,Tanggal,Jenis,Sumber Dana,Kategori,Nominal,Keterangan,Status,Link Nota',
    );
    for (final tx in _transactions) {
      buf.writeln([
        esc(tx.id),
        esc(tx.createdAt.toIso8601String()),
        esc(tx.type.name),
        esc(tx.fundingSource == FundingSource.officeCash
            ? 'Kas Kantor'
            : 'Uang Pribadi'),
        esc(tx.category),
        tx.amount.toString(),
        esc(tx.note),
        esc(tx.isDraft ? 'Draft' : 'Selesai'),
        esc(tx.receiptDriveUrl ?? ''),
      ].join(','));
    }
    buf.writeln('');
    buf.writeln(
      'ID Kasbon,Tanggal Beri,Anggota Tim,Keperluan,Nominal Awal,Status,Total Belanja,Sisa,Kembalian Diterima',
    );
    for (final kb in _kasbons) {
      buf.writeln([
        esc(kb.id),
        esc(kb.createdAt.toIso8601String()),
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

  String buildWhatsAppSummary() {
    final buf = StringBuffer();
    buf.writeln('*LAPORAN PETTY CASH KANTOR*');
    buf.writeln('Kas Kantor di Tangan: $officeCashBalance');
    buf.writeln('Uang di Tim (Kasbon): $activeKasbonTotal');
    buf.writeln('Talangan Pribadi: $unreimbursedPersonalTotal');
    if (activeKasbons.isNotEmpty) {
      buf.writeln('');
      buf.writeln('*Kasbon Berjalan:*');
      for (final kb in activeKasbons) {
        buf.writeln('- ${kb.memberName}: ${kb.initialAmount} (${kb.purpose})');
      }
    }
    return buf.toString();
  }

  Future<void> addKasbon({
    required String memberName,
    required int amount,
    required String purpose,
    DateTime? createdAt,
  }) async {
    final kasbonId = _nextId('kb');
    final now = createdAt ?? DateTime.now();

    _kasbons.add(
      KasbonRecord(
        id: kasbonId,
        createdAt: now,
        memberName: memberName,
        purpose: purpose,
        initialAmount: amount,
        status: KasbonStatus.active,
      ),
    );

    _transactions.add(
      PettyCashTransaction(
        id: _nextId('tx'),
        createdAt: now,
        type: TransactionType.kasbonOut,
        fundingSource: FundingSource.officeCash,
        amount: amount,
        category: 'Kasbon Tim',
        note: 'Kasbon ke $memberName ($purpose)',
        kasbonId: kasbonId,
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
    required String memberName,
    required int initialAmount,
    required String purpose,
    DateTime? createdAt,
  }) async {
    final idx = _kasbons.indexWhere((k) => k.id == kasbonId);
    if (idx == -1) return;

    final existing = _kasbons[idx];
    final newCreatedAt = createdAt ?? existing.createdAt;
    var returnedAmount = existing.returnedAmount;
    if (existing.status == KasbonStatus.settled) {
      final diff = initialAmount - existing.spentAmount;
      returnedAmount = diff > 0 ? diff : 0;
    }

    _kasbons[idx] = existing.copyWith(
      memberName: memberName,
      initialAmount: initialAmount,
      purpose: purpose,
      createdAt: newCreatedAt,
      returnedAmount: returnedAmount,
    );

    final txIdx = _transactions.indexWhere(
      (t) => t.kasbonId == kasbonId && t.type == TransactionType.kasbonOut,
    );
    if (txIdx != -1) {
      _transactions[txIdx] = _transactions[txIdx].copyWith(
        amount: initialAmount,
        note: 'Kasbon ke $memberName ($purpose)',
        createdAt: newCreatedAt,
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

  Future<void> settleKasbon({
    required String kasbonId,
    required int spentAmount,
    required bool isChangeReturned,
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
      receiptPath: receiptPath,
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
          note: 'Kembalian kasbon dari ${existing.memberName}',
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
              'Kurang bayar kasbon ${existing.memberName} (${existing.purpose})',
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
        note: 'Kembalian kasbon dari ${existing.memberName}',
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
        note: 'Kasbon ke Budi (Beli perlengkapan gudang)',
        kasbonId: 'kb_demo_1',
      ),
    ]);

    _kasbons.add(
      KasbonRecord(
        id: 'kb_demo_1',
        createdAt: now.subtract(const Duration(hours: 2)),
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
