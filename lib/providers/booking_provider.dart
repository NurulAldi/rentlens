import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/booking.dart';
import '../models/session.dart' as app_session;

class BookingProvider with ChangeNotifier {
  final List<Booking> _bookings = [];
  final _supabase = Supabase.instance.client;
  bool _isLoading = false;

  List<Booking> get bookings => [..._bookings];
  bool get isLoading => _isLoading;

  // Load bookings from Supabase
  Future<void> fetchBookings() async {
    try {
      _isLoading = true;
      notifyListeners();

      // Get current user ID from Supabase Auth
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) {
        _isLoading = false;
        notifyListeners();
        return;
      }

      // Load bookings dengan JOIN products untuk mendapatkan detail produk
      final response = await _supabase
          .from('bookings')
          .select('*, products:product_id(name, image_url, price_per_day)')
          .or('owner_id.eq.$userId,renter_id.eq.$userId');

      _bookings.clear();
      for (var json in response) {
        // Get product details from joined data
        final productData = json['products'];

        // Merge booking data with product data
        final mergedData = {
          ...json,
          'product_name': productData?['name'] ?? '',
          'product_image': productData?['image'] ?? '',
          'price_per_day': productData?['price'] ?? 0,
        };

        _bookings.add(Booking.fromJson(mergedData));
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      debugPrint('Error loading bookings: $e');
      rethrow;
    }
  }

  // Get pending bookings for a specific product (untuk pemilik)
  List<Booking> getPendingBookingsForProduct(String productId) {
    return _bookings
        .where(
          (b) => b.productId == productId && b.status == BookingStatus.pending,
        )
        .toList();
  }

  // Get all bookings for a product (untuk pemilik)
  List<Booking> getBookingsForProduct(String productId) {
    return _bookings.where((b) => b.productId == productId).toList();
  }

  // Get user's bookings (untuk peminjam)
  List<Booking> getUserBookings() {
    return _bookings
        .where((b) => b.renterName == app_session.Session.username)
        .toList();
  }

  // Get approved booking for a product (untuk mengecek apakah produk sedang dipinjam)
  Booking? getApprovedBookingForProduct(String productId) {
    try {
      return _bookings.firstWhere(
        (b) => b.productId == productId && b.status == BookingStatus.approved,
      );
    } catch (e) {
      return null;
    }
  }

  // Add new booking
  Future<void> addBooking(Booking booking) async {
    try {
      final uid = _supabase.auth.currentUser?.id;
      if (uid == null) throw Exception('User not logged in');

      bool isUuid(String s) => RegExp(
        r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[1-5][0-9a-fA-F]{3}-[89abAB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$',
      ).hasMatch(s);
      if (!isUuid(booking.ownerId) || !isUuid(booking.productId)) {
        throw Exception(
          'owner_id dan product_id harus UUID (ambil dari product.owner_id dan product.id).',
        );
      }

      // Calculate total days from date difference
      final totalDays =
          booking.endDate.difference(booking.startDate).inDays + 1;

      final payload = <String, dynamic>{
        'id': booking.id, // jika kolom id text, ini boleh string custom
        'product_id': booking.productId, // UUID string
        'owner_id': booking.ownerId, // UUID string (dari products.owner_id)
        'owner_name': booking.ownerName, // username/text
        'renter_id': uid, // UUID dari auth.uid()
        'renter_name': booking.renterName, // username/text
        'renter_image': booking.renterImage,
        'renter_phone':
            '', // TODO: Add phone to Booking model or get from user profile
        'start_date': booking.startDate.toIso8601String(),
        'end_date': booking.endDate.toIso8601String(),
        'total_days': totalDays,
        'price_per_day': booking.pricePerDay,
        'total_price': booking.totalPrice,
        'payment_method': booking.paymentMethod,
        'delivery_method': booking.deliveryMethod,
        'delivery_address': null, // Nullable field
        'status': booking.status.name,
        'owner_contact': booking.ownerContact,
        'owner_image': booking.ownerImage,
        'service_fee': booking.serviceFee,
        'subtotal': booking.subtotal,
      };

      // Save to Supabase
      await _supabase.from('bookings').insert(payload);

      // Add to local list
      _bookings.add(booking.copyWith(renterId: uid));
      notifyListeners();
    } catch (e) {
      debugPrint('Error adding booking: $e');
      rethrow;
    }
  }

  // Approve booking
  Future<void> approveBooking(String bookingId) async {
    try {
      final index = _bookings.indexWhere((b) => b.id == bookingId);
      if (index == -1) return;

      final booking = _bookings[index];

      // Update to Supabase
      await _supabase
          .from('bookings')
          .update({'status': 'approved'})
          .eq('id', bookingId);

      // Update local
      _bookings[index] = booking.copyWith(status: BookingStatus.approved);

      // Reject other pending bookings for the same product
      final pendingBookings = _bookings
          .where(
            (b) =>
                b.productId == booking.productId &&
                b.id != bookingId &&
                b.status == BookingStatus.pending,
          )
          .toList();

      for (var pendingBooking in pendingBookings) {
        await _supabase
            .from('bookings')
            .update({'status': 'rejected'})
            .eq('id', pendingBooking.id);

        final idx = _bookings.indexWhere((b) => b.id == pendingBooking.id);
        if (idx != -1) {
          _bookings[idx] = _bookings[idx].copyWith(
            status: BookingStatus.rejected,
          );
        }
      }

      notifyListeners();
    } catch (e) {
      debugPrint('Error approving booking: $e');
      rethrow;
    }
  }

  // Reject booking
  Future<void> rejectBooking(String bookingId) async {
    try {
      // Update to Supabase
      await _supabase
          .from('bookings')
          .update({'status': 'rejected'})
          .eq('id', bookingId);

      // Update local
      final index = _bookings.indexWhere((b) => b.id == bookingId);
      if (index != -1) {
        _bookings[index] = _bookings[index].copyWith(
          status: BookingStatus.rejected,
        );
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error rejecting booking: $e');
      rethrow;
    }
  }

  // Complete booking
  Future<void> completeBooking(String bookingId) async {
    try {
      // Update to Supabase
      await _supabase
          .from('bookings')
          .update({'status': 'completed'})
          .eq('id', bookingId);

      // Update local
      final index = _bookings.indexWhere((b) => b.id == bookingId);
      if (index != -1) {
        _bookings[index] = _bookings[index].copyWith(
          status: BookingStatus.completed,
        );
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error completing booking: $e');
      rethrow;
    }
  }

  // Clear bookings (untuk logout)
  void clear() {
    _bookings.clear();
    notifyListeners();
  }
}
