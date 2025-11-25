import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../repositories/payment_repository.dart';

class AdminPaymentVerificationPage extends StatefulWidget {
  const AdminPaymentVerificationPage({super.key});

  @override
  State<AdminPaymentVerificationPage> createState() =>
      _AdminPaymentVerificationPageState();
}

class _AdminPaymentVerificationPageState
    extends State<AdminPaymentVerificationPage> {
  final PaymentRepository _paymentRepository = PaymentRepository();
  List<Map<String, dynamic>> _pendingPayments = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPendingPayments();
  }

  Future<void> _loadPendingPayments() async {
    setState(() => _isLoading = true);
    try {
      final payments = await _paymentRepository.getPendingPayments();
      setState(() {
        _pendingPayments = payments;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _verifyPayment(String paymentId, bool isValid) async {
    try {
      await _paymentRepository.verifyPayment(paymentId, isValid);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isValid ? 'Pembayaran diverifikasi' : 'Pembayaran ditolak',
            ),
            backgroundColor: isValid ? Colors.green : Colors.red,
          ),
        );
        _loadPendingPayments(); // Refresh list
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  void _showProofDialog(String imageUrl, String paymentId) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppBar(
              title: const Text('Bukti Pembayaran'),
              leading: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ),
            InteractiveViewer(
              child: Image.network(
                imageUrl,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return const Center(child: CircularProgressIndicator());
                },
                errorBuilder: (context, error, stackTrace) =>
                    const Center(child: Icon(Icons.broken_image, size: 50)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _verifyPayment(paymentId, false);
                    },
                    icon: const Icon(Icons.close),
                    label: const Text('Tolak'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _verifyPayment(paymentId, true);
                    },
                    icon: const Icon(Icons.check),
                    label: const Text('Terima'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currencyFormatter = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Verifikasi Pembayaran')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _pendingPayments.isEmpty
          ? const Center(
              child: Text('Tidak ada pembayaran yang perlu diverifikasi'),
            )
          : ListView.builder(
              itemCount: _pendingPayments.length,
              itemBuilder: (context, index) {
                final payment = _pendingPayments[index];
                final booking = payment['bookings'] ?? {};
                final profile = payment['profiles'] ?? {};
                final equipment = booking['equipment'] ?? {};
                final amount = (payment['amount'] as num).toDouble();
                final date = DateTime.parse(payment['created_at']);

                return Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: ListTile(
                    title: Text(equipment['name'] ?? 'Unknown Item'),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Penyewa: ${profile['full_name'] ?? 'Unknown'}'),
                        Text('Total: ${currencyFormatter.format(amount)}'),
                        Text(
                          'Tanggal: ${DateFormat('dd MMM yyyy HH:mm').format(date)}',
                        ),
                      ],
                    ),
                    trailing: ElevatedButton(
                      onPressed: () => _showProofDialog(
                        payment['proof_image_url'],
                        payment['id'],
                      ),
                      child: const Text('Lihat Bukti'),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
