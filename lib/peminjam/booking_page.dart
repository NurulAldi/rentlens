import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import '../models/product.dart';
import '../models/booking.dart';
import '../models/session.dart';
import '../providers/booking_provider.dart';
import '../repositories/availability_repository.dart';
import '../widgets/product_image_widget.dart';
import 'booking_success_page.dart';

class BookingPage extends StatefulWidget {
  final Product product;

  const BookingPage({super.key, required this.product});

  @override
  State<BookingPage> createState() => _BookingPageState();
}

class _BookingPageState extends State<BookingPage> {
  final _availabilityRepo = AvailabilityRepository();

  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now();
  String _selectedPaymentMethod = 'Dana';
  String _selectedDeliveryMethod = 'Ambil langsung di lokasi pemilik';

  final double _serviceFee = 10000;

  int get _rentalDays {
    return _endDate.difference(_startDate).inDays + 1;
  }

  double get _subtotal {
    return widget.product.pricePerDay * _rentalDays;
  }

  double get _totalPrice {
    return _subtotal + _serviceFee;
  }

  Future<void> _selectDate(BuildContext context, bool isStartDate) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: isStartDate ? _startDate : _endDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF5C62F6),
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        if (isStartDate) {
          _startDate = picked;
          // Jika tanggal mulai lebih dari tanggal selesai, update tanggal selesai
          if (_startDate.isAfter(_endDate)) {
            _endDate = _startDate;
          }
        } else {
          // Jika tanggal selesai sebelum tanggal mulai, tidak bisa
          if (picked.isBefore(_startDate)) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Tanggal selesai tidak boleh sebelum tanggal mulai',
                ),
                backgroundColor: Colors.red,
              ),
            );
          } else {
            _endDate = picked;
          }
        }
      });
    }
  }

  void _showConfirmationDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Apakah Anda Yakin ?',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
            textAlign: TextAlign.center,
          ),
          content: const Text(
            'Pastikan anda sudah memilih dengan benar!',
            style: TextStyle(color: Colors.grey),
            textAlign: TextAlign.center,
          ),
          actionsAlignment: MainAxisAlignment.spaceEvenly,
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              style: TextButton.styleFrom(
                backgroundColor: Colors.grey[300],
                foregroundColor: Colors.black87,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text('Tidak'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context); // Close dialog
                _confirmBooking();
              },
              style: TextButton.styleFrom(
                backgroundColor: const Color(0xFF5C62F6),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text('Konfirmasi'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _confirmBooking() async {
    // Show loading indicator
    if (mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );
    }

    try {
      // Step 1: Check availability
      final isAvailable = await _availabilityRepo.checkAvailability(
        widget.product.id,
        _startDate,
        _endDate,
      );

      if (!isAvailable) {
        // Close loading
        if (mounted) Navigator.pop(context);

        // Show error dialog
        if (mounted) {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Row(
                children: [
                  Icon(Icons.error_outline, color: Colors.red[700], size: 28),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Produk Tidak Tersedia',
                      style: TextStyle(fontSize: 18),
                    ),
                  ),
                ],
              ),
              content: const Text(
                'Maaf, produk ini tidak tersedia pada tanggal yang Anda pilih. Silakan pilih tanggal lain atau lihat kalender ketersediaan.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
        }
        return;
      }

      // Step 2: Create booking
      final booking = Booking(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        productId: widget.product.id,
        productName: widget.product.name,
        productImage: widget.product.imageAsset,
        pricePerDay: widget.product.pricePerDay,
        ownerId: widget.product.ownerId, // UUID from product
        ownerName: widget.product.owner, // username
        ownerImage: 'assets/images/profile_image.png', // Dummy
        ownerContact: 'WA : 081282304058', // Dummy
        renterId: Session.username, // In real app, this would be user ID
        renterName: Session.username,
        renterImage: Session.profileImage ?? 'assets/images/profile_image.png',
        startDate: _startDate,
        endDate: _endDate,
        paymentMethod: _selectedPaymentMethod,
        deliveryMethod: _selectedDeliveryMethod,
        subtotal: _subtotal,
        serviceFee: _serviceFee,
        totalPrice: _totalPrice,
        status: _selectedPaymentMethod == 'QRIS'
            ? BookingStatus.unpaid
            : BookingStatus.pending,
      );

      // Step 3: Add to provider (async)
      await context.read<BookingProvider>().addBooking(booking);

      // Step 4: Block dates in availability
      await _availabilityRepo.blockDatesForBooking(
        widget.product.id,
        _startDate,
        _endDate,
        booking.id,
      );

      // Close loading
      if (mounted) Navigator.pop(context);

      // Navigate to success page
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const BookingSuccessPage()),
        );
      }
    } catch (e) {
      // Close loading
      if (mounted) Navigator.pop(context);

      // Show error message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal membuat booking: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: SvgPicture.asset(
            'assets/images/back_button.svg',
            width: 24,
            height: 24,
          ),
        ),
        title: const Text(
          'Booking',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Informasi Pemilik
            _buildOwnerInfoCard(),
            const SizedBox(height: 12),

            // Detail Produk & Durasi
            _buildProductDetailCard(),
            const SizedBox(height: 12),

            // Metode Pembayaran
            _buildPaymentMethodCard(),
            const SizedBox(height: 12),

            // Metode Pengambilan
            _buildDeliveryMethodCard(),
            const SizedBox(height: 12),

            // Rincian Pembayaran
            _buildPaymentSummaryCard(),
            const SizedBox(height: 100), // Space for bottom bar
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  Widget _buildOwnerInfoCard() {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Informasi Pemilik',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundImage: AssetImage(
                    'assets/images/profile_image.png',
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.product.owner,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'WA : 081282304058',
                      style: TextStyle(color: Colors.black54, fontSize: 14),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductDetailCard() {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: ProductImageWidget(
                    imagePath: widget.product.imageAsset,
                    width: 80,
                    height: 80,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.product.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Rp ${widget.product.pricePerDay.toStringAsFixed(0)}/hari',
                        style: const TextStyle(
                          color: Color(0xFF5C62F6),
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'x$_rentalDays',
                        style: const TextStyle(
                          color: Colors.black54,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Dari',
                        style: TextStyle(color: Colors.black54, fontSize: 14),
                      ),
                      const SizedBox(height: 8),
                      _buildDateField(_startDate, true),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.only(top: 28, left: 8, right: 8),
                  child: Text('—', style: TextStyle(fontSize: 18)),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Sampai',
                        style: TextStyle(color: Colors.black54, fontSize: 14),
                      ),
                      const SizedBox(height: 8),
                      _buildDateField(_endDate, false),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDateField(DateTime date, bool isStartDate) {
    return InkWell(
      onTap: () => _selectDate(context, isStartDate),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey[300]!),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            SvgPicture.asset(
              'assets/images/calendar.svg',
              width: 20,
              height: 20,
              colorFilter: const ColorFilter.mode(
                Colors.black54,
                BlendMode.srcIn,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}',
              style: const TextStyle(fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentMethodCard() {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Metode Pembayaran',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            _buildPaymentOption('QRIS', 'assets/images/qris.png'),
            _buildPaymentOption('Dana', 'assets/images/dana.png'),
            _buildPaymentOption('Gopay', 'assets/images/gopay.png'),
            _buildPaymentOption('Ovo', 'assets/images/ovo.png'),
            _buildPaymentOption(
              'Cash',
              '',
            ), // Empty string for cash - will use icon
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentOption(String name, String assetPath) {
    final isSelected = _selectedPaymentMethod == name;

    Widget iconWidget;
    if (assetPath.isEmpty) {
      // Use icon for cash
      iconWidget = const Icon(
        Icons.payments,
        size: 24,
        color: Color(0xFF4CAF50),
      );
    } else {
      final isPng = assetPath.endsWith('.png');
      iconWidget = isPng
          ? Image.asset(assetPath, width: 24, height: 24)
          : SvgPicture.asset(assetPath, width: 24, height: 24);
    }

    return InkWell(
      onTap: () {
        setState(() {
          _selectedPaymentMethod = name;
        });
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Radio<String>(
              value: name,
              groupValue: _selectedPaymentMethod,
              onChanged: (value) {
                setState(() {
                  _selectedPaymentMethod = value!;
                });
              },
              activeColor: const Color(0xFF5C62F6),
            ),
            const SizedBox(width: 8),
            iconWidget,
            const SizedBox(width: 12),
            Text(
              name,
              style: TextStyle(
                fontSize: 15,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeliveryMethodCard() {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Metode Pengambilan',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            _buildDeliveryOption(
              'Ambil langsung di lokasi pemilik',
              'assets/images/lokasipemilik.svg',
            ),
            _buildDeliveryOption(
              'Dikirim ke alamat saya',
              'assets/images/alamatsaya.svg',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeliveryOption(String name, String iconPath) {
    final isSelected = _selectedDeliveryMethod == name;

    return InkWell(
      onTap: () {
        setState(() {
          _selectedDeliveryMethod = name;
        });
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Radio<String>(
              value: name,
              groupValue: _selectedDeliveryMethod,
              onChanged: (value) {
                setState(() {
                  _selectedDeliveryMethod = value!;
                });
              },
              activeColor: const Color(0xFF5C62F6),
            ),
            const SizedBox(width: 8),
            SvgPicture.asset(iconPath, width: 24, height: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                name,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentSummaryCard() {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Rincian Pembayaran',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            _buildPriceRow(
              'Subtotal Pesanan',
              'Rp ${_subtotal.toStringAsFixed(0)}',
              isSubtitle: true,
            ),
            const SizedBox(height: 8),
            _buildPriceRow(
              'Biaya Layanan',
              'Rp ${_serviceFee.toStringAsFixed(0)}',
              isSubtitle: true,
            ),
            const Divider(height: 24),
            _buildPriceRow(
              'Total Bayar',
              'Rp ${_totalPrice.toStringAsFixed(0)}',
              isTotal: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPriceRow(
    String label,
    String value, {
    bool isSubtitle = false,
    bool isTotal = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: isTotal ? 16 : 14,
            fontWeight: isTotal ? FontWeight.w600 : FontWeight.normal,
            color: isSubtitle ? Colors.black54 : Colors.black,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: isTotal ? 16 : 14,
            fontWeight: isTotal ? FontWeight.w700 : FontWeight.w600,
            color: Colors.black,
          ),
        ),
      ],
    );
  }

  Widget _buildBottomBar() {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: const BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Color(0x14000000),
              blurRadius: 10,
              offset: Offset(0, -2),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Total',
                    style: TextStyle(color: Colors.black54, fontSize: 14),
                  ),
                  Text(
                    'Rp ${_totalPrice.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 20,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF5C62F6),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                  elevation: 0,
                ),
                onPressed: _showConfirmationDialog,
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    'Konfirmasi',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
