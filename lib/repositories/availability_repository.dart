import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/product_availability.dart';
import '../models/blackout_date.dart';

class AvailabilityRepository {
  final _c = Supabase.instance.client;

  /// Check if a product is available for a date range
  Future<bool> checkAvailability(
    String productId,
    DateTime startDate,
    DateTime endDate,
  ) async {
    try {
      debugPrint(
        '🔍 Checking availability for product $productId from $startDate to $endDate',
      );

      // Check for conflicting availability records
      final unavailableDates = await _c
          .from('product_availability')
          .select()
          .eq('product_id', productId)
          .eq('is_available', false)
          .gte('date', startDate.toIso8601String().split('T')[0])
          .lte('date', endDate.toIso8601String().split('T')[0]);

      if (unavailableDates.isNotEmpty) {
        debugPrint('❌ Found ${unavailableDates.length} unavailable dates');
        return false;
      }

      // Check for blackout periods
      final blackouts = await _c
          .from('blackout_dates')
          .select()
          .eq('product_id', productId)
          .lte('start_date', endDate.toIso8601String().split('T')[0])
          .gte('end_date', startDate.toIso8601String().split('T')[0]);

      if (blackouts.isNotEmpty) {
        debugPrint('❌ Found ${blackouts.length} blackout periods');
        return false;
      }

      debugPrint('✅ Product is available for the requested dates');
      return true;
    } catch (e) {
      debugPrint('❌ Error checking availability: $e');
      return false;
    }
  }

  /// Get availability calendar for a product (3 months)
  Future<Map<DateTime, ProductAvailability>> getProductCalendar(
    String productId, {
    int monthsAhead = 3,
  }) async {
    try {
      final now = DateTime.now();
      final startDate = DateTime(now.year, now.month, now.day);
      final endDate = DateTime(now.year, now.month + monthsAhead, now.day);

      debugPrint(
        '📅 Fetching calendar for product $productId from $startDate to $endDate',
      );

      final availabilityData = await _c
          .from('product_availability')
          .select()
          .eq('product_id', productId)
          .gte('date', startDate.toIso8601String().split('T')[0])
          .lte('date', endDate.toIso8601String().split('T')[0]);

      final calendar = <DateTime, ProductAvailability>{};

      for (var data in availabilityData) {
        final avail = ProductAvailability.fromJson(data);
        calendar[avail.date] = avail;
      }

      debugPrint('✅ Fetched calendar with ${calendar.length} entries');
      return calendar;
    } catch (e) {
      debugPrint('❌ Error fetching calendar: $e');
      return {};
    }
  }

  /// Block dates when booking is created
  Future<void> blockDatesForBooking(
    String productId,
    DateTime startDate,
    DateTime endDate,
    String bookingId,
  ) async {
    try {
      debugPrint(
        '🔒 Blocking dates for booking $bookingId from $startDate to $endDate',
      );

      final datesToBlock = <Map<String, dynamic>>[];
      var currentDate = startDate;

      while (currentDate.isBefore(endDate) ||
          currentDate.isAtSameMomentAs(endDate)) {
        datesToBlock.add({
          'product_id': productId,
          'date': currentDate.toIso8601String().split('T')[0],
          'is_available': false,
          'reason': 'booked',
          'booking_id': bookingId,
        });
        currentDate = currentDate.add(const Duration(days: 1));
      }

      if (datesToBlock.isNotEmpty) {
        await _c
            .from('product_availability')
            .upsert(datesToBlock, onConflict: 'product_id,date');
      }

      debugPrint('✅ Blocked ${datesToBlock.length} dates');
    } catch (e) {
      debugPrint('❌ Error blocking dates: $e');
      rethrow;
    }
  }

  /// Unblock dates when booking is cancelled
  Future<void> unblockDatesForBooking(String bookingId) async {
    try {
      debugPrint('🔓 Unblocking dates for booking $bookingId');

      await _c
          .from('product_availability')
          .delete()
          .eq('booking_id', bookingId)
          .eq('reason', 'booked');

      debugPrint('✅ Unblocked dates for booking $bookingId');
    } catch (e) {
      debugPrint('❌ Error unblocking dates: $e');
      rethrow;
    }
  }

  /// Get all blackout dates for a product
  Future<List<BlackoutDate>> getBlackoutDates(String productId) async {
    try {
      debugPrint('🔍 Fetching blackout dates for product $productId');

      final rows = await _c
          .from('blackout_dates')
          .select()
          .eq('product_id', productId)
          .order('start_date', ascending: true);

      final blackouts = rows
          .map<BlackoutDate>((r) => BlackoutDate.fromJson(r))
          .toList();

      debugPrint('✅ Fetched ${blackouts.length} blackout periods');
      return blackouts;
    } catch (e) {
      debugPrint('❌ Error fetching blackout dates: $e');
      return [];
    }
  }

  /// Add blackout period (owner only)
  Future<BlackoutDate> addBlackoutDate({
    required String productId,
    required DateTime startDate,
    required DateTime endDate,
    required String reason,
  }) async {
    try {
      debugPrint(
        '➕ Adding blackout period for product $productId from $startDate to $endDate',
      );

      final data = {
        'product_id': productId,
        'start_date': startDate.toIso8601String().split('T')[0],
        'end_date': endDate.toIso8601String().split('T')[0],
        'reason': reason,
      };

      final row = await _c
          .from('blackout_dates')
          .insert(data)
          .select()
          .single();

      // Also update product_availability
      final datesToBlock = <Map<String, dynamic>>[];
      var currentDate = startDate;

      while (currentDate.isBefore(endDate) ||
          currentDate.isAtSameMomentAs(endDate)) {
        datesToBlock.add({
          'product_id': productId,
          'date': currentDate.toIso8601String().split('T')[0],
          'is_available': false,
          'reason': 'maintenance',
        });
        currentDate = currentDate.add(const Duration(days: 1));
      }

      if (datesToBlock.isNotEmpty) {
        await _c
            .from('product_availability')
            .upsert(datesToBlock, onConflict: 'product_id,date');
      }

      debugPrint('✅ Added blackout period');
      return BlackoutDate.fromJson(row);
    } catch (e) {
      debugPrint('❌ Error adding blackout period: $e');
      rethrow;
    }
  }

  /// Delete blackout period
  Future<void> deleteBlackoutDate(String blackoutId, String productId) async {
    try {
      debugPrint('🗑️ Deleting blackout period $blackoutId');

      // Get the blackout date first to know which dates to unblock
      final blackoutData = await _c
          .from('blackout_dates')
          .select()
          .eq('id', blackoutId)
          .single();

      final blackout = BlackoutDate.fromJson(blackoutData);

      // Delete the blackout
      await _c.from('blackout_dates').delete().eq('id', blackoutId);

      // Unblock the dates in product_availability
      var currentDate = blackout.startDate;
      while (currentDate.isBefore(blackout.endDate) ||
          currentDate.isAtSameMomentAs(blackout.endDate)) {
        await _c
            .from('product_availability')
            .delete()
            .eq('product_id', productId)
            .eq('date', currentDate.toIso8601String().split('T')[0])
            .eq('reason', 'maintenance');

        currentDate = currentDate.add(const Duration(days: 1));
      }

      debugPrint('✅ Deleted blackout period');
    } catch (e) {
      debugPrint('❌ Error deleting blackout period: $e');
      rethrow;
    }
  }

  /// Get unavailable dates for display (returns list of dates with reasons)
  Future<Map<String, String>> getUnavailableDatesWithReasons(
    String productId,
    DateTime startDate,
    DateTime endDate,
  ) async {
    try {
      final unavailableDates = await _c
          .from('product_availability')
          .select()
          .eq('product_id', productId)
          .eq('is_available', false)
          .gte('date', startDate.toIso8601String().split('T')[0])
          .lte('date', endDate.toIso8601String().split('T')[0]);

      final result = <String, String>{};
      for (var data in unavailableDates) {
        final date = data['date'] as String;
        final reason = data['reason'] as String? ?? 'unavailable';
        result[date] = reason;
      }

      return result;
    } catch (e) {
      debugPrint('❌ Error fetching unavailable dates: $e');
      return {};
    }
  }
}
