import 'package:flutter/material.dart';
import '../repositories/kyc_repository.dart';
import '../models/kyc_submission.dart';
import 'kyc_submit_page.dart';

class KycStatusPage extends StatefulWidget {
  const KycStatusPage({super.key});

  @override
  State<KycStatusPage> createState() => _KycStatusPageState();
}

class _KycStatusPageState extends State<KycStatusPage> {
  final _kycRepo = KycRepository();
  KycSubmission? _submission;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSubmission();
  }

  Future<void> _loadSubmission() async {
    setState(() => _isLoading = true);

    try {
      final submission = await _kycRepo.getUserKycSubmission();
      setState(() {
        _submission = submission;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal memuat data: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _navigateToSubmit() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => const KycSubmitPage(),
      ),
    );

    if (result == true) {
      _loadSubmission();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Status Verifikasi KYC'),
        backgroundColor: const Color(0xFF6A5AE0),
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadSubmission,
              child: _submission == null
                  ? _buildNoSubmission()
                  : _buildSubmissionStatus(),
            ),
    );
  }

  Widget _buildNoSubmission() {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: SizedBox(
        height: MediaQuery.of(context).size.height - 100,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.verified_user_outlined,
                  size: 120,
                  color: Colors.grey.shade300,
                ),
                const SizedBox(height: 24),
                const Text(
                  'Belum Terverifikasi',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Verifikasi identitas Anda untuk meningkatkan kepercayaan dan membuka lebih banyak fitur.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 32),
                Card(
                  color: Colors.blue.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        _buildBenefit(
                          Icons.verified,
                          'Badge Terverifikasi',
                          'Dapatkan badge verifikasi di profil Anda',
                        ),
                        const SizedBox(height: 12),
                        _buildBenefit(
                          Icons.security,
                          'Lebih Terpercaya',
                          'Tingkatkan kepercayaan dengan pengguna lain',
                        ),
                        const SizedBox(height: 12),
                        _buildBenefit(
                          Icons.star,
                          'Akses Premium',
                          'Buka fitur-fitur eksklusif platform',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: _navigateToSubmit,
                    icon: const Icon(Icons.upload),
                    label: const Text(
                      'Ajukan Verifikasi',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6A5AE0),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBenefit(IconData icon, String title, String description) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFF6A5AE0).withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: const Color(0xFF6A5AE0)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                description,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSubmissionStatus() {
    final submission = _submission!;

    Color statusColor;
    IconData statusIcon;
    String statusText;
    String statusDescription;

    switch (submission.status) {
      case 'pending':
        statusColor = Colors.orange;
        statusIcon = Icons.pending;
        statusText = 'Menunggu Review';
        statusDescription =
            'Pengajuan verifikasi Anda sedang dalam proses review oleh admin. Harap tunggu 1-3 hari kerja.';
        break;
      case 'approved':
        statusColor = Colors.green;
        statusIcon = Icons.check_circle;
        statusText = 'Terverifikasi';
        statusDescription =
            'Selamat! Identitas Anda telah diverifikasi. Badge verifikasi akan muncul di profil Anda.';
        break;
      case 'rejected':
        statusColor = Colors.red;
        statusIcon = Icons.cancel;
        statusText = 'Ditolak';
        statusDescription =
            'Pengajuan verifikasi Anda ditolak. Silakan perbaiki dan ajukan ulang.';
        break;
      default:
        statusColor = Colors.grey;
        statusIcon = Icons.help;
        statusText = submission.status;
        statusDescription = 'Status tidak diketahui';
    }

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Status Card
          Card(
            elevation: 4,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Icon(
                    statusIcon,
                    size: 80,
                    color: statusColor,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    statusText,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    statusDescription,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Rejection Reason (if rejected)
          if (submission.rejectionReason != null) ...[
            Card(
              color: Colors.red.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.info, color: Colors.red.shade700),
                        const SizedBox(width: 8),
                        Text(
                          'Alasan Penolakan',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.red.shade900,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      submission.rejectionReason!,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.red.shade900,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Submission Details
          const Text(
            'Detail Pengajuan',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _buildDetailRow('Nama Lengkap', submission.fullName),
                  const Divider(height: 24),
                  _buildDetailRow('Nomor KTP', submission.ktpNumber),
                  const Divider(height: 24),
                  _buildDetailRow('Alamat', submission.address),
                  const Divider(height: 24),
                  _buildDetailRow(
                    'Tanggal Pengajuan',
                    _formatDate(submission.submittedAt),
                  ),
                  if (submission.reviewedAt != null) ...[
                    const Divider(height: 24),
                    _buildDetailRow(
                      'Tanggal Review',
                      _formatDate(submission.reviewedAt!),
                    ),
                  ],
                  if (submission.reviewedBy != null) ...[
                    const Divider(height: 24),
                    _buildDetailRow('Direview oleh', submission.reviewedBy!),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Resubmit button (if rejected)
          if (submission.isRejected) ...[
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _navigateToSubmit,
                icon: const Icon(Icons.refresh),
                label: const Text(
                  'Ajukan Ulang',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6A5AE0),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey.shade600,
            ),
          ),
        ),
        const Text(': '),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}
