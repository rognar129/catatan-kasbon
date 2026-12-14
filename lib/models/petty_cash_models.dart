enum TransactionType {
  topUp,
  expense,
  kasbonOut,
  kasbonReturn,
  reimbursePersonal,
}

enum FundingSource {
  officeCash,
  personalCash,
}

enum KasbonStatus {
  active,
  settled,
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
      'receiptPath': receiptPath,
      'receiptDriveUrl': receiptDriveUrl,
      'isDraft': isDraft,
      'kasbonId': kasbonId,
      'isReimbursed': isReimbursed,
    };
  }

  factory PettyCashTransaction.fromJson(Map<String, dynamic> json) {
    return PettyCashTransaction(
      id: json['id'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      type: TransactionType.values.byName(json['type'] as String),
      fundingSource: FundingSource.values.byName(json['fundingSource'] as String),
      amount: json['amount'] as int,
      category: json['category'] as String,
      note: json['note'] as String,
      receiptPath: json['receiptPath'] as String?,
      receiptDriveUrl: json['receiptDriveUrl'] as String?,
      isDraft: json['isDraft'] as bool? ?? false,
      kasbonId: json['kasbonId'] as String?,
      isReimbursed: json['isReimbursed'] as bool? ?? false,
    );
  }
}

class KasbonRecord {
  const KasbonRecord({
    required this.id,
    required this.createdAt,
    required this.memberName,
    required this.purpose,
    required this.initialAmount,
    required this.status,
    this.spentAmount = 0,
    this.returnedAmount = 0,
    this.isChangeReturned = false,
    this.settledAt,
    this.settlementNote,
    this.receiptPath,
  });

  final String id;
  final DateTime createdAt;
  final String memberName;
  final String purpose;
  final int initialAmount;
  final KasbonStatus status;
  final int spentAmount;
  final int returnedAmount;
  final bool isChangeReturned;
  final DateTime? settledAt;
  final String? settlementNote;
  final String? receiptPath;

  int get pendingChange =>
      status == KasbonStatus.settled && returnedAmount > 0 && !isChangeReturned
          ? returnedAmount
          : 0;

  KasbonRecord copyWith({
    String? id,
    DateTime? createdAt,
    String? memberName,
    String? purpose,
    int? initialAmount,
    KasbonStatus? status,
    int? spentAmount,
    int? returnedAmount,
    bool? isChangeReturned,
    DateTime? settledAt,
    String? settlementNote,
    String? receiptPath,
  }) {
    return KasbonRecord(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      memberName: memberName ?? this.memberName,
      purpose: purpose ?? this.purpose,
      initialAmount: initialAmount ?? this.initialAmount,
      status: status ?? this.status,
      spentAmount: spentAmount ?? this.spentAmount,
      returnedAmount: returnedAmount ?? this.returnedAmount,
      isChangeReturned: isChangeReturned ?? this.isChangeReturned,
      settledAt: settledAt ?? this.settledAt,
      settlementNote: settlementNote ?? this.settlementNote,
      receiptPath: receiptPath ?? this.receiptPath,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'createdAt': createdAt.toIso8601String(),
      'memberName': memberName,
      'purpose': purpose,
      'initialAmount': initialAmount,
      'status': status.name,
      'spentAmount': spentAmount,
      'returnedAmount': returnedAmount,
      'isChangeReturned': isChangeReturned,
      'settledAt': settledAt?.toIso8601String(),
      'settlementNote': settlementNote,
      'receiptPath': receiptPath,
    };
  }

  factory KasbonRecord.fromJson(Map<String, dynamic> json) {
    return KasbonRecord(
      id: json['id'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      memberName: json['memberName'] as String,
      purpose: json['purpose'] as String,
      initialAmount: json['initialAmount'] as int,
      status: KasbonStatus.values.byName(json['status'] as String),
      spentAmount: json['spentAmount'] as int? ?? 0,
      returnedAmount: json['returnedAmount'] as int? ?? 0,
      isChangeReturned: json['isChangeReturned'] as bool? ?? false,
      settledAt: json['settledAt'] != null
          ? DateTime.parse(json['settledAt'] as String)
          : null,
      settlementNote: json['settlementNote'] as String?,
      receiptPath: json['receiptPath'] as String?,
    );
  }
}
