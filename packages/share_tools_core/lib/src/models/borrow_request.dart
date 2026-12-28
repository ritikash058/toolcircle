enum BorrowStatus {
  pending,
  approved,
  declined,
  returned,
  cancelled;

  static BorrowStatus fromString(String value) {
    return BorrowStatus.values.firstWhere(
      (s) => s.name == value,
      orElse: () => BorrowStatus.pending,
    );
  }

  String get label {
    switch (this) {
      case BorrowStatus.pending:
        return 'Pending';
      case BorrowStatus.approved:
        return 'Borrowed';
      case BorrowStatus.declined:
        return 'Declined';
      case BorrowStatus.returned:
        return 'Returned';
      case BorrowStatus.cancelled:
        return 'Cancelled';
    }
  }
}

class BorrowRequest {
  const BorrowRequest({
    required this.id,
    required this.toolId,
    required this.borrowerId,
    required this.ownerId,
    required this.requestedDays,
    required this.status,
    required this.createdAt,
    this.dueDate,
    this.note,
    this.respondedAt,
    this.returnedAt,
    this.toolTitle,
    this.toolImageUrl,
    this.toolCategory,
    this.borrowerName,
    this.borrowerContactNote,
    this.ownerName,
    this.ownerContactNote,
  });

  final String id;
  final String toolId;
  final String borrowerId;
  final String ownerId;
  final int requestedDays;
  final BorrowStatus status;
  final DateTime createdAt;
  final DateTime? dueDate;
  final String? note;
  final DateTime? respondedAt;
  final DateTime? returnedAt;

  final String? toolTitle;
  final String? toolImageUrl;
  final String? toolCategory;
  final String? borrowerName;
  final String? borrowerContactNote;
  final String? ownerName;
  final String? ownerContactNote;

  bool get isOverdue {
    if (status != BorrowStatus.approved || dueDate == null) return false;
    final now = DateTime.now();
    final localDue = dueDate!.toLocal();
    final today = DateTime(now.year, now.month, now.day);
    final dueDay = DateTime(localDue.year, localDue.month, localDue.day);
    return dueDay.isBefore(today);
  }

  factory BorrowRequest.fromJson(Map<String, dynamic> json) {
    final tool = json['tool'] as Map<String, dynamic>?;
    final borrower = json['borrower'] as Map<String, dynamic>?;
    final owner = json['owner'] as Map<String, dynamic>?;

    return BorrowRequest(
      id: json['id'] as String,
      toolId: json['tool_id'] as String,
      borrowerId: json['borrower_id'] as String,
      ownerId: json['owner_id'] as String,
      requestedDays: (json['requested_days'] as num?)?.toInt() ?? 1,
      status: BorrowStatus.fromString((json['status'] as String?) ?? 'pending'),
      createdAt: DateTime.tryParse((json['created_at'] as String?) ?? '') ??
          DateTime.now(),
      dueDate: json['due_date'] != null
          ? DateTime.tryParse(json['due_date'] as String)
          : null,
      note: json['note'] as String?,
      respondedAt: json['responded_at'] != null
          ? DateTime.tryParse(json['responded_at'] as String)
          : null,
      returnedAt: json['returned_at'] != null
          ? DateTime.tryParse(json['returned_at'] as String)
          : null,
      toolTitle: tool?['title'] as String?,
      toolImageUrl: tool?['image_url'] as String?,
      toolCategory: tool?['category'] as String?,
      borrowerName: borrower?['full_name'] as String?,
      borrowerContactNote: borrower?['contact_note'] as String?,
      ownerName: owner?['full_name'] as String?,
      ownerContactNote: owner?['contact_note'] as String?,
    );
  }
}
