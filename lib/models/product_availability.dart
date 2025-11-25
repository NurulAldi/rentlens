class ProductAvailability {
  final String id;
  final String productId;
  final DateTime date;
  final bool isAvailable;
  final String? reason; // 'booked', 'maintenance', 'owner_blocked'
  final String? bookingId;
  final DateTime createdAt;

  const ProductAvailability({
    required this.id,
    required this.productId,
    required this.date,
    required this.isAvailable,
    this.reason,
    this.bookingId,
    required this.createdAt,
  });

  factory ProductAvailability.fromJson(Map<String, dynamic> json) {
    return ProductAvailability(
      id: json['id'] as String,
      productId: json['product_id'] as String,
      date: DateTime.parse(json['date'] as String),
      isAvailable: json['is_available'] as bool,
      reason: json['reason'] as String?,
      bookingId: json['booking_id'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'product_id': productId,
      'date': date.toIso8601String().split('T')[0], // Date only
      'is_available': isAvailable,
      'reason': reason,
      'booking_id': bookingId,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
