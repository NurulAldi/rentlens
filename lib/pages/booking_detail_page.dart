import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/booking.dart';
import 'payment_page.dart';

class BookingDetailPage extends StatelessWidget {
  final Booking booking;

  const BookingDetailPage({super.key, required this.booking});

  @override
  Widget build(BuildContext context) {
    final currencyFormatter = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    final dateFormat = DateFormat('dd MMM yyyy');

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Pesanan')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status Banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _getStatusColor(booking.status).withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _getStatusColor(booking.status)),
              ),
              child: Row(
                children: [
                  Icon(
                    _getStatusIcon(booking.status),
                    color: _getStatusColor(booking.status),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _getStatusText(booking.status),
                      style: TextStyle(
                        color: _getStatusColor(booking.status),
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Product Info
            const Text(
              'Produk',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.asset(
                    booking.productImage.isNotEmpty
                        ? booking.productImage
                        : 'assets/images/placeholder.png',
                    width: 60,
                    height: 60,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        const Icon(Icons.image, size: 60, color: Colors.grey),
                  ),
                ),
                title: Text(booking.productName),
                subtitle: Text(
                  '${dateFormat.format(booking.startDate)} - ${dateFormat.format(booking.endDate)}',
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Payment Info
            const Text(
              'Rincian Pembayaran',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    _buildRow(
                      'Harga Sewa',
                      currencyFormatter.format(booking.subtotal),
                    ),
                    const SizedBox(height: 8),
                    _buildRow(
                      'Biaya Layanan',
                      currencyFormatter.format(booking.serviceFee),
                    ),
                    const Divider(height: 24),
                    _buildRow(
                      'Total',
                      currencyFormatter.format(booking.totalPrice),
                      isBold: true,
                      color: Colors.blue,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),

            // Action Button
            if (booking.status == BookingStatus.unpaid ||
                booking.status == BookingStatus.payment_rejected)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    final result = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => PaymentPage(
                          bookingId: booking.id,
                          amount: booking.totalPrice,
                        ),
                      ),
                    );

                    if (result == true && context.mounted) {
                      // Refresh page or show success message
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Status pembayaran diperbarui'),
                        ),
                      );
                      Navigator.pop(context); // Go back to refresh list
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Bayar Sekarang'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildRow(
    String label,
    String value, {
    bool isBold = false,
    Color? color,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 16,
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            color: color,
          ),
        ),
      ],
    );
  }

  Color _getStatusColor(BookingStatus status) {
    switch (status) {
      case BookingStatus.paid:
      case BookingStatus.completed:
      case BookingStatus.approved:
        return Colors.green;
      case BookingStatus.pending:
      case BookingStatus.waiting_verification:
        return Colors.orange;
      case BookingStatus.cancelled:
      case BookingStatus.rejected:
      case BookingStatus.payment_rejected:
        return Colors.red;
      case BookingStatus.unpaid:
        return Colors.blue;
    }
  }

  IconData _getStatusIcon(BookingStatus status) {
    switch (status) {
      case BookingStatus.paid:
      case BookingStatus.completed:
      case BookingStatus.approved:
        return Icons.check_circle;
      case BookingStatus.pending:
      case BookingStatus.waiting_verification:
        return Icons.access_time;
      case BookingStatus.cancelled:
      case BookingStatus.rejected:
      case BookingStatus.payment_rejected:
        return Icons.cancel;
      case BookingStatus.unpaid:
        return Icons.payment;
    }
  }

  String _getStatusText(BookingStatus status) {
    switch (status) {
      case BookingStatus.pending:
        return 'Menunggu Persetujuan';
      case BookingStatus.approved:
        return 'Disetujui';
      case BookingStatus.rejected:
        return 'Ditolak';
      case BookingStatus.completed:
        return 'Selesai';
      case BookingStatus.cancelled:
        return 'Dibatalkan';
      case BookingStatus.unpaid:
        return 'Belum Dibayar';
      case BookingStatus.waiting_verification:
        return 'Menunggu Verifikasi Pembayaran';
      case BookingStatus.paid:
        return 'Pembayaran Berhasil';
      case BookingStatus.payment_rejected:
        return 'Pembayaran Ditolak';
    }
  }
}
