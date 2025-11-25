class BlackoutDate {
  final String id;
  final String productId;
  final DateTime startDate;
  final DateTime endDate;
  final String reason;
  final DateTime createdAt;

  const BlackoutDate({
    required this.id,
    required this.productId,
    required this.startDate,
    required this.endDate,
    required this.reason,
    required this.createdAt,
  });

  factory BlackoutDate.fromJson(Map<String, dynamic> json) {
    return BlackoutDate(
      id: json['id'] as String,
      productId: json['product_id'] as String,
      startDate: DateTime.parse(json['start_date'] as String),
      endDate: DateTime.parse(json['end_date'] as String),
      reason: json['reason'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'product_id': productId,
      'start_date': startDate.toIso8601String().split('T')[0],
      'end_date': endDate.toIso8601String().split('T')[0],
      'reason': reason,
      'created_at': createdAt.toIso8601String(),
    };
  }

  int get days => endDate.difference(startDate).inDays + 1;
}
