import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../models/report.dart';
import '../repositories/report_repository.dart';
import '../widgets/app_drawer.dart';
import '../utils/drawer_navigator.dart';

class AdminReportsPage extends StatefulWidget {
  const AdminReportsPage({super.key});

  @override
  State<AdminReportsPage> createState() => _AdminReportsPageState();
}

class _AdminReportsPageState extends State<AdminReportsPage>
    with SingleTickerProviderStateMixin {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final _reportRepository = ReportRepository();

  late TabController _tabController;
  bool _isLoading = true;
  List<Report> _allReports = [];
  ReportStatistics? _statistics;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadReports();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadReports() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final reports = await _reportRepository.getAllReports();
      final stats = await _reportRepository.getReportStatistics();

      setState(() {
        _allReports = reports;
        _statistics = stats;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  List<Report> get _filteredReports {
    switch (_tabController.index) {
      case 0: // Pending
        return _allReports.where((r) => r.isPending).toList();
      case 1: // In Review
        return _allReports.where((r) => r.isInReview).toList();
      case 2: // Resolved
        return _allReports.where((r) => r.isResolved).toList();
      case 3: // All
      default:
        return _allReports;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Colors.grey[100],
      drawer: AppDrawer(
        activeMenu: DrawerMenu.adminReports,
        role: 'admin',
        onMenuTap: (m) => DrawerNavigator.go(context, m),
      ),
      appBar: AppBar(
        backgroundColor: const Color(0xFF6A5AE0),
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
          icon: SvgPicture.asset(
            'assets/images/sidebar_ham.svg',
            width: 24,
            height: 24,
            colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
          ),
        ),
        title: const Text(
          'Laporan Pengguna',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _loadReports,
            icon: const Icon(Icons.refresh, color: Colors.black87),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Container(
            color: Colors.white,
            child: TabBar(
              controller: _tabController,
              onTap: (_) => setState(() {}),
              labelColor: const Color(0xFF5C62F6),
              unselectedLabelColor: Colors.grey,
              indicatorColor: const Color(0xFF5C62F6),
              indicatorWeight: 3,
              tabs: [
                Tab(
                  child: _buildTabLabel('Pending', _statistics?.pending ?? 0),
                ),
                Tab(
                  child: _buildTabLabel('Review', _statistics?.inReview ?? 0),
                ),
                Tab(
                  child: _buildTabLabel('Selesai', _statistics?.resolved ?? 0),
                ),
                Tab(child: _buildTabLabel('Semua', _statistics?.total ?? 0)),
              ],
            ),
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  Text(_errorMessage!),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _loadReports,
                    child: const Text('Coba Lagi'),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadReports,
              child: _filteredReports.isEmpty
                  ? _buildEmptyState()
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: _filteredReports.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final report = _filteredReports[index];
                        return _ReportCard(
                          report: report,
                          onTap: () => _navigateToDetail(report),
                        );
                      },
                    ),
            ),
    );
  }

  Widget _buildTabLabel(String label, int count) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label),
        if (count > 0) ...[
          const SizedBox(width: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFF5C62F6),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              count.toString(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildEmptyState() {
    String message;
    switch (_tabController.index) {
      case 0:
        message = 'Tidak ada laporan yang menunggu';
        break;
      case 1:
        message = 'Tidak ada laporan dalam review';
        break;
      case 2:
        message = 'Belum ada laporan yang diselesaikan';
        break;
      default:
        message = 'Belum ada laporan dari pengguna';
    }

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Icon(Icons.report_outlined, size: 80, color: Colors.grey[400]),
        const SizedBox(height: 16),
        Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 16,
            color: Colors.grey[600],
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  void _navigateToDetail(Report report) {
    Navigator.pushNamed(
      context,
      '/admin/reports/detail',
      arguments: report.id,
    ).then((_) => _loadReports());
  }
}

class _ReportCard extends StatelessWidget {
  final Report report;
  final VoidCallback onTap;

  const _ReportCard({required this.report, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with user and status
              Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundImage: report.userProfileImage != null
                        ? AssetImage(report.userProfileImage!)
                        : null,
                    child: report.userProfileImage == null
                        ? Text(
                            report.username[0].toUpperCase(),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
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
                          report.username,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          _formatDate(report.createdAt),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                  _StatusBadge(status: report.status),
                ],
              ),
              const SizedBox(height: 12),

              // Category badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _getCategoryColor(report.category).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  report.category.label,
                  style: TextStyle(
                    fontSize: 12,
                    color: _getCategoryColor(report.category),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // Subject
              Text(
                report.subject,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),

              // Description preview
              Text(
                report.description,
                style: TextStyle(fontSize: 14, color: Colors.grey[700]),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),

              // Priority indicator
              if (report.priority != ReportPriority.normal) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.flag,
                      size: 14,
                      color: _getPriorityColor(report.priority),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      report.priority.label,
                      style: TextStyle(
                        fontSize: 12,
                        color: _getPriorityColor(report.priority),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],

              // Attachment indicator
              if (report.hasAttachments) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.attach_file, size: 14, color: Colors.grey[600]),
                    const SizedBox(width: 4),
                    Text(
                      '${report.attachmentUrls.length} lampiran',
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inDays > 0) {
      return '${diff.inDays} hari lalu';
    } else if (diff.inHours > 0) {
      return '${diff.inHours} jam lalu';
    } else if (diff.inMinutes > 0) {
      return '${diff.inMinutes} menit lalu';
    } else {
      return 'Baru saja';
    }
  }

  Color _getCategoryColor(ReportCategory category) {
    switch (category) {
      case ReportCategory.product:
        return Colors.blue;
      case ReportCategory.user:
        return Colors.orange;
      case ReportCategory.transaction:
        return Colors.green;
      case ReportCategory.technical:
        return Colors.purple;
      case ReportCategory.other:
        return Colors.grey;
    }
  }

  Color _getPriorityColor(ReportPriority priority) {
    switch (priority) {
      case ReportPriority.low:
        return Colors.green;
      case ReportPriority.normal:
        return Colors.blue;
      case ReportPriority.high:
        return Colors.orange;
      case ReportPriority.urgent:
        return Colors.red;
    }
  }
}

class _StatusBadge extends StatelessWidget {
  final ReportStatus status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    Color bgColor;
    Color textColor;

    switch (status) {
      case ReportStatus.pending:
        bgColor = Colors.orange.shade50;
        textColor = Colors.orange.shade700;
        break;
      case ReportStatus.inReview:
        bgColor = Colors.blue.shade50;
        textColor = Colors.blue.shade700;
        break;
      case ReportStatus.resolved:
        bgColor = Colors.green.shade50;
        textColor = Colors.green.shade700;
        break;
      case ReportStatus.rejected:
        bgColor = Colors.red.shade50;
        textColor = Colors.red.shade700;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          fontSize: 12,
          color: textColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
