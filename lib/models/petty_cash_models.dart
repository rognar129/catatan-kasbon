enum TransactionType {
  topUp,
  expense,
  kasbonOut,
  kasbonReturn,
  reimbursePersonal,
  transfer,
}

enum FundingSource {
  officeCash,
  personalCash,
}

enum KasbonStatus {
  active,
  settled,
}

enum PocketType {
  cashWallet,
  advance,
  reimbursement,
}

class PocketCard {
  const PocketCard({
    required this.id,
    required this.name,
    required this.type,
    required this.colorValue,
    this.isDefault = false,
  });

  static const defaultOfficeCashId = 'office_cash';
  static const defaultTeamAdvanceId = 'team_advance';
  static const defaultPersonalAdvanceId = 'personal_advance';

  final String id;
  final String name;
  final PocketType type;
  final int colorValue;
  final bool isDefault;

  PocketCard copyWith({
    String? id,
    String? name,
    PocketType? type,
    int? colorValue,
    bool? isDefault,
  }) {
    return PocketCard(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      colorValue: colorValue ?? this.colorValue,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'type': type.name,
      'colorValue': colorValue,
      'isDefault': isDefault,
    };
  }

  factory PocketCard.fromJson(Map<String, dynamic> json) {
    return PocketCard(
      id: json['id'] as String,
      name: json['name'] as String,
      type: PocketType.values.byName(json['type'] as String),
      colorValue: json['colorValue'] as int,
      isDefault: json['isDefault'] as bool? ?? false,
    );
  }
}

class PettyCashTransaction {
  const PettyCashTransaction({
    required this.id,
    required this.createdAt,
    required this.type,
    required this.fundingSource,
    required this.amount,
    required this.category,
    required this.note,
    this.pocketId = PocketCard.defaultOfficeCashId,
    this.toPocketId,
    this.receivedFrom,
    this.receiptPath,
    this.receiptDriveUrl,
    this.isDraft = false,
    this.kasbonId,
    this.isReimbursed = false,
  });

  final String id;
  final DateTime createdAt;
  final TransactionType type;
  final FundingSource fundingSource;
  final int amount;
  final String category;
  final String note;
  final String pocketId;
  final String? toPocketId;
  final String? receivedFrom;
  final String? receiptPath;
  final String? receiptDriveUrl;
  final bool isDraft;
  final String? kasbonId;
  final bool isReimbursed;

  PettyCashTransaction copyWith({
    String? id,
    DateTime? createdAt,
    TransactionType? type,
    FundingSource? fundingSource,
    int? amount,
    String? category,
    String? note,
    String? pocketId,
    String? toPocketId,
    String? receivedFrom,
    String? receiptPath,
    String? receiptDriveUrl,
    bool? isDraft,
    String? kasbonId,
    bool? isReimbursed,
  }) {
    return PettyCashTransaction(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      type: type ?? this.type,
      fundingSource: fundingSource ?? this.fundingSource,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      note: note ?? this.note,
      pocketId: pocketId ?? this.pocketId,
      toPocketId: toPocketId ?? this.toPocketId,
      receivedFrom: receivedFrom ?? this.receivedFrom,
      receiptPath: receiptPath ?? this.receiptPath,
      receiptDriveUrl: receiptDriveUrl ?? this.receiptDriveUrl,
      isDraft: isDraft ?? this.isDraft,
      kasbonId: kasbonId ?? this.kasbonId,
      isReimbursed: isReimbursed ?? this.isReimbursed,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'createdAt': createdAt.toIso8601String(),
      'type': type.name,
      'fundingSource': fundingSource.name,
      'amount': amount,
      'category': category,
      'note': note,
      'pocketId': pocketId,
      'toPocketId': toPocketId,
      'receivedFrom': receivedFrom,
      'receiptPath': receiptPath,
      'receiptDriveUrl': receiptDriveUrl,
      'isDraft': isDraft,
      'kasbonId': kasbonId,
      'isReimbursed': isReimbursed,
    };
  }

  factory PettyCashTransaction.fromJson(Map<String, dynamic> json) {
    final source =
        FundingSource.values.byName(json['fundingSource'] as String);
    final defaultPocket = source == FundingSource.personalCash
        ? PocketCard.defaultPersonalAdvanceId
        : PocketCard.defaultOfficeCashId;
    return PettyCashTransaction(
      id: json['id'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      type: TransactionType.values.byName(json['type'] as String),
      fundingSource: source,
      amount: json['amount'] as int,
      category: json['category'] as String,
      note: json['note'] as String,
      pocketId: json['pocketId'] as String? ?? defaultPocket,
      toPocketId: json['toPocketId'] as String?,
      receivedFrom: json['receivedFrom'] as String?,
      receiptPath: json['receiptPath'] as String?,
      receiptDriveUrl: json['receiptDriveUrl'] as String?,
      isDraft: json['isDraft'] as bool? ?? false,
      kasbonId: json['kasbonId'] as String?,
      isReimbursed: json['isReimbursed'] as bool? ?? false,
    );
  }
}

class KasbonUsageItem {
  const KasbonUsageItem({
    required this.id,
    required this.amount,
    required this.category,
    required this.note,
    required this.usedAt,
    this.receiptPath,
  });

  final String id;
  final int amount;
  final String category;
  final String note;
  final DateTime usedAt;
  final String? receiptPath;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'amount': amount,
      'category': category,
      'note': note,
      'usedAt': usedAt.toIso8601String(),
      'receiptPath': receiptPath,
    };
  }

  factory KasbonUsageItem.fromJson(Map<String, dynamic> json) {
    return KasbonUsageItem(
      id: json['id'] as String,
      amount: json['amount'] as int,
      category: json['category'] as String,
      note: json['note'] as String,
      usedAt: DateTime.parse(json['usedAt'] as String),
      receiptPath: json['receiptPath'] as String?,
    );
  }
}

class KasbonRecord {
  const KasbonRecord({
    required this.id,
    required this.createdAt,
    required this.memberEmail,
    required this.memberName,
    required this.purpose,
    required this.initialAmount,
    required this.status,
    this.sourcePocketId = PocketCard.defaultOfficeCashId,
    this.advancePocketId = PocketCard.defaultTeamAdvanceId,
    this.spentAmount = 0,
    this.returnedAmount = 0,
    this.isChangeReturned = false,
    this.settledAt,
    this.settlementNote,
    this.receiptPath,
    this.settlementReceiptPath,
    this.usages = const [],
  });

  final String id;
  final DateTime createdAt;
  final String memberEmail;
  final String memberName;
  final String purpose;
  final int initialAmount;
  final KasbonStatus status;
  final String sourcePocketId;
  final String advancePocketId;
  final int spentAmount;
  final int returnedAmount;
  final bool isChangeReturned;
  final DateTime? settledAt;
  final String? settlementNote;
  final String? receiptPath;
  final String? settlementReceiptPath;
  final List<KasbonUsageItem> usages;

  String get displayTarget =>
      memberName.isNotEmpty && memberName != memberEmail
          ? '$memberName ($memberEmail)'
          : memberEmail;

  int get totalUsed =>
      usages.isNotEmpty ? usages.fold(0, (sum, u) => sum + u.amount) : spentAmount;

  int get remainingWithMember {
    final rem = initialAmount - totalUsed;
    return rem > 0 ? rem : 0;
  }

  int get pendingChange =>
      status == KasbonStatus.settled && returnedAmount > 0 && !isChangeReturned
          ? returnedAmount
          : 0;

  KasbonRecord copyWith({
    String? id,
    DateTime? createdAt,
    String? memberEmail,
    String? memberName,
    String? purpose,
    int? initialAmount,
    KasbonStatus? status,
    String? sourcePocketId,
    String? advancePocketId,
    int? spentAmount,
    int? returnedAmount,
    bool? isChangeReturned,
    DateTime? settledAt,
    String? settlementNote,
    String? receiptPath,
    String? settlementReceiptPath,
    List<KasbonUsageItem>? usages,
  }) {
    return KasbonRecord(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      memberEmail: memberEmail ?? this.memberEmail,
      memberName: memberName ?? this.memberName,
      purpose: purpose ?? this.purpose,
      initialAmount: initialAmount ?? this.initialAmount,
      status: status ?? this.status,
      sourcePocketId: sourcePocketId ?? this.sourcePocketId,
      advancePocketId: advancePocketId ?? this.advancePocketId,
      spentAmount: spentAmount ?? this.spentAmount,
      returnedAmount: returnedAmount ?? this.returnedAmount,
      isChangeReturned: isChangeReturned ?? this.isChangeReturned,
      settledAt: settledAt ?? this.settledAt,
      settlementNote: settlementNote ?? this.settlementNote,
      receiptPath: receiptPath ?? this.receiptPath,
      settlementReceiptPath:
          settlementReceiptPath ?? this.settlementReceiptPath,
      usages: usages ?? this.usages,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'createdAt': createdAt.toIso8601String(),
      'memberEmail': memberEmail,
      'memberName': memberName,
      'purpose': purpose,
      'initialAmount': initialAmount,
      'status': status.name,
      'sourcePocketId': sourcePocketId,
      'advancePocketId': advancePocketId,
      'spentAmount': spentAmount,
      'returnedAmount': returnedAmount,
      'isChangeReturned': isChangeReturned,
      'settledAt': settledAt?.toIso8601String(),
      'settlementNote': settlementNote,
      'receiptPath': receiptPath,
      'settlementReceiptPath': settlementReceiptPath,
      'usages': usages.map((u) => u.toJson()).toList(),
    };
  }

  factory KasbonRecord.fromJson(Map<String, dynamic> json) {
    final rawName = json['memberName'] as String? ?? '';
    final rawEmail = json['memberEmail'] as String? ?? rawName;
    final rawUsages = json['usages'] as List<dynamic>? ?? const [];
    return KasbonRecord(
      id: json['id'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      memberEmail: rawEmail,
      memberName: rawName,
      purpose: json['purpose'] as String,
      initialAmount: json['initialAmount'] as int,
      status: KasbonStatus.values.byName(json['status'] as String),
      sourcePocketId:
          json['sourcePocketId'] as String? ?? PocketCard.defaultOfficeCashId,
      advancePocketId:
          json['advancePocketId'] as String? ?? PocketCard.defaultTeamAdvanceId,
      spentAmount: json['spentAmount'] as int? ?? 0,
      returnedAmount: json['returnedAmount'] as int? ?? 0,
      isChangeReturned: json['isChangeReturned'] as bool? ?? false,
      settledAt: json['settledAt'] != null
          ? DateTime.parse(json['settledAt'] as String)
          : null,
      settlementNote: json['settlementNote'] as String?,
      receiptPath: json['receiptPath'] as String?,
      settlementReceiptPath: json['settlementReceiptPath'] as String?,
      usages: rawUsages
          .map((e) => KasbonUsageItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
