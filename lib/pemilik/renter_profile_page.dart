import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../models/booking.dart';
import '../models/user_review.dart';
import '../models/session.dart';
import '../repositories/user_review_repository.dart';
import '../pages/add_user_review_page.dart';
import '../pages/report_user_page.dart';

class RenterProfilePage extends StatefulWidget {
  final Booking booking;

  const RenterProfilePage({super.key, required this.booking});

  @override
  State<RenterProfilePage> createState() => _RenterProfilePageState();
}

class _RenterProfilePageState extends State<RenterProfilePage> {
  final _userReviewRepo = UserReviewRepository();

  List<UserReview> _reviews = [];
  bool _isLoadingReviews = true;
  bool _hasReviewed = false;
  double _averageRating = 0.0;
  int _reviewCount = 0;

  @override
  void initState() {
    super.initState();
    _loadReviews();
  }

  Future<void> _loadReviews() async {
    try {
      setState(() => _isLoadingReviews = true);

      final reviews = await _userReviewRepo.getUserReviews(
        widget.booking.renterId,
      );
      final avgRating = await _userReviewRepo.getAverageRating(
        widget.booking.renterId,
      );
      final reviewCount = await _userReviewRepo.getReviewCount(
        widget.booking.renterId,
      );
      final hasReviewed = await _userReviewRepo.hasReviewedUser(
        widget.booking.renterId,
      );

      setState(() {
        _reviews = reviews;
        _averageRating = avgRating;
        _reviewCount = reviewCount;
        _hasReviewed = hasReviewed;
        _isLoadingReviews = false;
      });
    } catch (e) {
      debugPrint('Error loading reviews: $e');
      setState(() => _isLoadingReviews = false);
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
          'Profil Calon Peminjam',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ReportUserPage(
                    reportedUserId: widget.booking.renterId,
                    reportedUsername: widget.booking.renterName,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.flag, color: Colors.red),
            tooltip: 'Laporkan Pengguna',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Profile Card
            Card(
              elevation: 0,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 50,
                      backgroundImage:
                          widget.booking.renterImage.startsWith('http')
                          ? NetworkImage(widget.booking.renterImage)
                                as ImageProvider
                          : AssetImage(widget.booking.renterImage),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      widget.booking.renterName,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.verified, size: 18, color: Colors.blue[600]),
                        const SizedBox(width: 4),
                        Text(
                          'Akun Terverifikasi',
                          style: TextStyle(
                            color: Colors.blue[600],
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.star,
                          color: Color(0xFFFFC107),
                          size: 18,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${_averageRating.toStringAsFixed(1)} Rating  •  $_reviewCount Review',
                          style: const TextStyle(
                            color: Colors.black54,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Rental Details Card
            Card(
              elevation: 0,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Detail Pengajuan Rental',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildDetailRow(
                      Icons.calendar_today,
                      'Durasi',
                      '${_formatDate(widget.booking.startDate)} - ${_formatDate(widget.booking.endDate)} (${widget.booking.rentalDays} hari)',
                    ),
                    const Divider(height: 24),
                    _buildDetailRow(
                      Icons.payment,
                      'Metode Pembayaran',
                      widget.booking.paymentMethod,
                    ),
                    const Divider(height: 24),
                    _buildDetailRow(
                      Icons.local_shipping,
                      'Metode Pengambilan',
                      widget.booking.deliveryMethod,
                    ),
                    const Divider(height: 24),
                    _buildDetailRow(
                      Icons.attach_money,
                      'Total Pembayaran',
                      'Rp ${widget.booking.totalPrice.toStringAsFixed(0)}',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Product Card
            Card(
              elevation: 0,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Produk yang Diajukan',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.asset(
                            widget.booking.productImage,
                            width: 60,
                            height: 60,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                width: 60,
                                height: 60,
                                color: Colors.grey[300],
                                child: const Icon(Icons.image),
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.booking.productName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Rp ${widget.booking.pricePerDay.toStringAsFixed(0)}/hari',
                                style: const TextStyle(
                                  color: Color(0xFF5C62F6),
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Reviews Section
            Card(
              elevation: 0,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Review dari Pemilik',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildReviewsSection(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      // FAB untuk pemilik menambahkan review
      floatingActionButton: Session.isPemilik && !_hasReviewed
          ? FloatingActionButton.extended(
              onPressed: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => AddUserReviewPage(
                      reviewedUserId: widget.booking.renterId,
                      reviewedUsername: widget.booking.renterName,
                      reviewedUserProfileImage: widget.booking.renterImage,
                    ),
                  ),
                );
                if (result == true) {
                  _loadReviews();
                }
              },
              backgroundColor: const Color(0xFF5C62F6),
              icon: const Icon(Icons.rate_review),
              label: const Text('Tulis Review'),
            )
          : null,
    );
  }

  Widget _buildReviewsSection() {
    if (_isLoadingReviews) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_reviews.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(8),
        child: Center(
          child: Text(
            'Belum ada review',
            style: TextStyle(color: Colors.black54),
          ),
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _reviews.length,
      separatorBuilder: (context, index) => const Divider(height: 24),
      itemBuilder: (context, index) {
        final review = _reviews[index];
        return _buildReviewItem(review);
      },
    );
  }

  Widget _buildReviewItem(UserReview review) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: Colors.grey[300],
              backgroundImage:
                  review.reviewerProfileImage != null &&
                      review.reviewerProfileImage!.isNotEmpty
                  ? NetworkImage(review.reviewerProfileImage!)
                  : null,
              child:
                  review.reviewerProfileImage == null ||
                      review.reviewerProfileImage!.isEmpty
                  ? Text(
                      review.reviewerUsername[0].toUpperCase(),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    review.reviewerUsername,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  Row(
                    children: [
                      ...List.generate(5, (index) {
                        return Icon(
                          index < review.rating
                              ? Icons.star
                              : Icons.star_border,
                          color: const Color(0xFFFFC107),
                          size: 14,
                        );
                      }),
                      const SizedBox(width: 8),
                      Text(
                        _formatReviewDate(review.createdAt),
                        style: TextStyle(color: Colors.grey[600], fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(review.comment, style: const TextStyle(fontSize: 14)),
      ],
    );
  }

  String _formatReviewDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      if (difference.inHours == 0) {
        return '${difference.inMinutes} menit yang lalu';
      }
      return '${difference.inHours} jam yang lalu';
    } else if (difference.inDays < 30) {
      return '${difference.inDays} hari yang lalu';
    } else if (difference.inDays < 365) {
      return '${(difference.inDays / 30).floor()} bulan yang lalu';
    }
    return '${(difference.inDays / 365).floor()} tahun yang lalu';
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: Colors.black54),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 13, color: Colors.black54),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }
}
