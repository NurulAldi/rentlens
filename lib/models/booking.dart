class Booking {
  final String id;
  final String productId;
  final String productName;
  final String productImage;
  final double pricePerDay;
  final String ownerId;
  final String ownerName;
  final String ownerImage;
  final String ownerContact;
  final String renterId;
  final String renterName;
  final String renterImage;
  final DateTime startDate;
  final DateTime endDate;
  final String paymentMethod;
  final String deliveryMethod;
  final double subtotal;
  final double serviceFee;
  final double totalPrice;
  final BookingStatus status;
  final DateTime createdAt;

  Booking({
    required this.id,
    required this.productId,
    required this.productName,
    required this.productImage,
    required this.pricePerDay,
    required this.ownerId,
    required this.ownerName,
    required this.ownerImage,
    required this.ownerContact,
    required this.renterId,
    required this.renterName,
    required this.renterImage,
    required this.startDate,
    required this.endDate,
    required this.paymentMethod,
    required this.deliveryMethod,
    required this.subtotal,
    required this.serviceFee,
    required this.totalPrice,
    this.status = BookingStatus.pending,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  int get rentalDays {
    return endDate.difference(startDate).inDays + 1;
  }

  Booking copyWith({
    String? id,
    String? productId,
    String? productName,
    String? productImage,
    double? pricePerDay,
    String? ownerId,
    String? ownerName,
    String? ownerImage,
    String? ownerContact,
    String? renterId,
    String? renterName,
    String? renterImage,
    DateTime? startDate,
    DateTime? endDate,
    String? paymentMethod,
    String? deliveryMethod,
    double? subtotal,
    double? serviceFee,
    double? totalPrice,
    BookingStatus? status,
    DateTime? createdAt,
  }) {
    return Booking(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      productImage: productImage ?? this.productImage,
      pricePerDay: pricePerDay ?? this.pricePerDay,
      ownerId: ownerId ?? this.ownerId,
      ownerName: ownerName ?? this.ownerName,
      ownerImage: ownerImage ?? this.ownerImage,
      ownerContact: ownerContact ?? this.ownerContact,
      renterId: renterId ?? this.renterId,
      renterName: renterName ?? this.renterName,
      renterImage: renterImage ?? this.renterImage,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      deliveryMethod: deliveryMethod ?? this.deliveryMethod,
      subtotal: subtotal ?? this.subtotal,
      serviceFee: serviceFee ?? this.serviceFee,
      totalPrice: totalPrice ?? this.totalPrice,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  // Convert to JSON for Supabase (minimal fields only)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'product_id': productId,
      'owner_id': ownerId,
      'owner_name': ownerName,
      'owner_contact': ownerContact,
      'renter_id': renterId,
      'renter_name': renterName,
      'renter_image': renterImage,
      'start_date': startDate.toIso8601String(),
      'end_date': endDate.toIso8601String(),
      'payment_method': paymentMethod,
      'delivery_method': deliveryMethod,
      'subtotal': subtotal,
      'service_fee': serviceFee,
      'total_price': totalPrice,
      'status': status.toString().split('.').last,
      'created_at': createdAt.toIso8601String(),
    };
  }

  // Convert from JSON (Supabase response with joined product data)
  factory Booking.fromJson(Map<String, dynamic> json) {
    return Booking(
      id: json['id'] as String,
      productId: json['product_id'] as String,
      productName: json['product_name'] as String? ?? '',
      productImage: json['product_image'] as String? ?? '',
      pricePerDay: (json['price_per_day'] as num?)?.toDouble() ?? 0,
      ownerId: json['owner_id'] as String,
      ownerName: json['owner_name'] as String,
      ownerImage: json['owner_image'] as String? ?? '',
      ownerContact: json['owner_contact'] as String? ?? '',
      renterId: json['renter_id'] as String,
      renterName: json['renter_name'] as String,
      renterImage: json['renter_image'] as String? ?? '',
      startDate: DateTime.parse(json['start_date'] as String),
      endDate: DateTime.parse(json['end_date'] as String),
      paymentMethod: json['payment_method'] as String,
      deliveryMethod: json['delivery_method'] as String,
      subtotal: (json['subtotal'] as num).toDouble(),
      serviceFee: (json['service_fee'] as num).toDouble(),
      totalPrice: (json['total_price'] as num).toDouble(),
      status: BookingStatus.values.firstWhere(
        (e) => e.toString().split('.').last == json['status'],
        orElse: () => BookingStatus.pending,
      ),
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}

enum BookingStatus {
  pending, // Menunggu persetujuan pemilik
  approved, // Disetujui pemilik (sedang dipinjam)
  rejected, // Ditolak pemilik
  completed, // Selesai dipinjam
  cancelled, // Dibatalkan
  unpaid, // Menunggu pembayaran
  waiting_verification, // Menunggu verifikasi pembayaran
  paid, // Pembayaran berhasil
  payment_rejected, // Pembayaran ditolak
}
