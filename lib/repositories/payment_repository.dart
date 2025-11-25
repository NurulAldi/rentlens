import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/payment.dart';

class PaymentRepository {
  final SupabaseClient _supabase = Supabase.instance.client;

  // Upload bukti pembayaran
  Future<String> uploadPaymentProof(File imageFile, String bookingId) async {
    try {
      final fileExt = imageFile.path.split('.').last;
      final fileName =
          '${DateTime.now().toIso8601String()}_$bookingId.$fileExt';
      final filePath = 'proofs/$fileName';

      await _supabase.storage
          .from('payment-proofs')
          .upload(
            filePath,
            imageFile,
            fileOptions: const FileOptions(cacheControl: '3600', upsert: false),
          );

      final imageUrl = _supabase.storage
          .from('payment-proofs')
          .getPublicUrl(filePath);
      return imageUrl;
    } catch (e) {
      throw Exception('Gagal mengupload bukti pembayaran: $e');
    }
  }

  // Buat pembayaran baru
  Future<Payment> createPayment({
    required String bookingId,
    required double amount,
    required String proofImageUrl,
    String paymentMethod = 'qris_manual',
  }) async {
    try {
      final userId = _supabase.auth.currentUser!.id;

      final response = await _supabase
          .from('payments')
          .insert({
            'booking_id': bookingId,
            'user_id': userId,
            'amount': amount,
            'payment_method': paymentMethod,
            'proof_image_url': proofImageUrl,
            'status': 'pending',
          })
          .select()
          .single();

      return Payment.fromJson(response);
    } catch (e) {
      throw Exception('Gagal membuat pembayaran: $e');
    }
  }

  // Ambil pembayaran berdasarkan booking ID
  Future<Payment?> getPaymentByBookingId(String bookingId) async {
    try {
      final response = await _supabase
          .from('payments')
          .select()
          .eq('booking_id', bookingId)
          .maybeSingle();

      if (response == null) return null;
      return Payment.fromJson(response);
    } catch (e) {
      throw Exception('Gagal mengambil data pembayaran: $e');
    }
  }

  // Admin: Ambil semua pembayaran yang pending
  Future<List<Map<String, dynamic>>> getPendingPayments() async {
    try {
      // Kita perlu join dengan bookings dan profiles untuk info lebih lengkap
      final response = await _supabase
          .from('payments')
          .select('''
        *,
        bookings:booking_id (
          *,
          equipment:equipment_id (name, price_per_day)
        ),
        profiles:user_id (full_name, email)
      ''')
          .eq('status', 'pending')
          .order('created_at', ascending: true);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      throw Exception('Gagal mengambil daftar pembayaran pending: $e');
    }
  }

  // Admin: Verifikasi pembayaran
  Future<void> verifyPayment(
    String paymentId,
    bool isValid, {
    String? notes,
  }) async {
    try {
      final adminId = _supabase.auth.currentUser!.id;
      final status = isValid ? 'verified' : 'rejected';

      await _supabase
          .from('payments')
          .update({
            'status': status,
            'admin_notes': notes,
            'verified_at': DateTime.now().toIso8601String(),
            'verified_by': adminId,
          })
          .eq('id', paymentId);
    } catch (e) {
      throw Exception('Gagal memverifikasi pembayaran: $e');
    }
  }
}
