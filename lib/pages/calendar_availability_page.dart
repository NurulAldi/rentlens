import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import '../models/product.dart';
import '../repositories/availability_repository.dart';

class CalendarAvailabilityPage extends StatefulWidget {
  final Product product;

  const CalendarAvailabilityPage({super.key, required this.product});

  @override
  State<CalendarAvailabilityPage> createState() =>
      _CalendarAvailabilityPageState();
}

class _CalendarAvailabilityPageState extends State<CalendarAvailabilityPage> {
  final _availabilityRepo = AvailabilityRepository();

  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  Map<String, String> _unavailableDates = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAvailability();
  }

  Future<void> _loadAvailability() async {
    setState(() => _isLoading = true);

    try {
      final now = DateTime.now();
      final startDate = DateTime(now.year, now.month, 1);
      final endDate = DateTime(now.year, now.month + 3, 0);

      final unavailable = await _availabilityRepo
          .getUnavailableDatesWithReasons(
            widget.product.id,
            startDate,
            endDate,
          );

      setState(() {
        _unavailableDates = unavailable;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading availability: $e');
      setState(() => _isLoading = false);
    }
  }

  bool _isDayUnavailable(DateTime day) {
    final dateStr = DateFormat('yyyy-MM-dd').format(day);
    return _unavailableDates.containsKey(dateStr);
  }

  String? _getReasonForDay(DateTime day) {
    final dateStr = DateFormat('yyyy-MM-dd').format(day);
    return _unavailableDates[dateStr];
  }

  Color _getDayColor(DateTime day) {
    if (_isDayUnavailable(day)) {
      final reason = _getReasonForDay(day);
      switch (reason) {
        case 'booked':
          return Colors.red.shade100;
        case 'maintenance':
          return Colors.orange.shade100;
        case 'owner_blocked':
          return Colors.grey.shade300;
        default:
          return Colors.red.shade100;
      }
    }
    return Colors.green.shade50;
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
          'Kalender Ketersediaan',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Product Info Card
                  Card(
                    elevation: 0,
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.network(
                              widget.product.imageAsset,
                              width: 60,
                              height: 60,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return Container(
                                  width: 60,
                                  height: 60,
                                  color: Colors.grey[300],
                                  child: const Icon(Icons.camera_alt),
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
                                  widget.product.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Rp ${widget.product.pricePerDay.toStringAsFixed(0)}/hari',
                                  style: const TextStyle(
                                    color: Color(0xFF5C62F6),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Legend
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
                            'Keterangan',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _buildLegendItem(
                            Colors.green.shade50,
                            'Tersedia',
                            Icons.check_circle,
                            Colors.green,
                          ),
                          const SizedBox(height: 8),
                          _buildLegendItem(
                            Colors.red.shade100,
                            'Sudah Dirental',
                            Icons.event_busy,
                            Colors.red,
                          ),
                          const SizedBox(height: 8),
                          _buildLegendItem(
                            Colors.orange.shade100,
                            'Maintenance',
                            Icons.build,
                            Colors.orange,
                          ),
                          const SizedBox(height: 8),
                          _buildLegendItem(
                            Colors.grey.shade300,
                            'Diblokir Pemilik',
                            Icons.block,
                            Colors.grey,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Calendar
                  Card(
                    elevation: 0,
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: TableCalendar(
                        firstDay: DateTime.now(),
                        lastDay: DateTime.now().add(const Duration(days: 90)),
                        focusedDay: _focusedDay,
                        calendarFormat: _calendarFormat,
                        selectedDayPredicate: (day) {
                          return isSameDay(_selectedDay, day);
                        },
                        onDaySelected: (selectedDay, focusedDay) {
                          if (selectedDay.isBefore(DateTime.now()) &&
                              !isSameDay(selectedDay, DateTime.now())) {
                            return;
                          }

                          setState(() {
                            _selectedDay = selectedDay;
                            _focusedDay = focusedDay;
                          });

                          // Show detail dialog
                          _showDayDetailDialog(selectedDay);
                        },
                        onFormatChanged: (format) {
                          setState(() {
                            _calendarFormat = format;
                          });
                        },
                        onPageChanged: (focusedDay) {
                          _focusedDay = focusedDay;
                          _loadAvailability();
                        },
                        calendarStyle: CalendarStyle(
                          todayDecoration: BoxDecoration(
                            color: const Color(0xFF5C62F6).withOpacity(0.3),
                            shape: BoxShape.circle,
                          ),
                          selectedDecoration: const BoxDecoration(
                            color: Color(0xFF5C62F6),
                            shape: BoxShape.circle,
                          ),
                          outsideDaysVisible: false,
                          defaultTextStyle: const TextStyle(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        calendarBuilders: CalendarBuilders(
                          defaultBuilder: (context, day, focusedDay) {
                            return Container(
                              margin: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: _getDayColor(day),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: _isDayUnavailable(day)
                                      ? Colors.red.shade300
                                      : Colors.green.shade200,
                                  width: 1,
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  '${day.day}',
                                  style: TextStyle(
                                    color: _isDayUnavailable(day)
                                        ? Colors.red.shade900
                                        : Colors.green.shade900,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            );
                          },
                          todayBuilder: (context, day, focusedDay) {
                            return Container(
                              margin: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: _getDayColor(day),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0xFF5C62F6),
                                  width: 2,
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  '${day.day}',
                                  style: TextStyle(
                                    color: _isDayUnavailable(day)
                                        ? Colors.red.shade900
                                        : Colors.green.shade900,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                        headerStyle: const HeaderStyle(
                          formatButtonVisible: false,
                          titleCentered: true,
                          titleTextStyle: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Info text
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline, color: Colors.blue.shade700),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Tap pada tanggal untuk melihat detail ketersediaan',
                            style: TextStyle(
                              color: Colors.blue.shade900,
                              fontSize: 13,
                            ),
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

  Widget _buildLegendItem(
    Color color,
    String text,
    IconData icon,
    Color iconColor,
  ) {
    return Row(
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: iconColor.withOpacity(0.3)),
          ),
        ),
        const SizedBox(width: 12),
        Icon(icon, size: 18, color: iconColor),
        const SizedBox(width: 8),
        Text(text, style: const TextStyle(fontSize: 13)),
      ],
    );
  }

  void _showDayDetailDialog(DateTime day) {
    final dateStr = DateFormat('EEEE, d MMMM yyyy').format(day);
    final isAvailable = !_isDayUnavailable(day);
    final reason = _getReasonForDay(day);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          dateStr,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isAvailable ? Icons.check_circle : Icons.cancel,
                  color: isAvailable ? Colors.green : Colors.red,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  isAvailable ? 'Tersedia' : 'Tidak Tersedia',
                  style: TextStyle(
                    color: isAvailable ? Colors.green : Colors.red,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
            if (!isAvailable) ...[
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 12),
              const Text(
                'Alasan:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              const SizedBox(height: 4),
              Text(
                _getReasonText(reason),
                style: const TextStyle(fontSize: 13),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  String _getReasonText(String? reason) {
    switch (reason) {
      case 'booked':
        return 'Produk sudah dirental oleh peminjam lain pada tanggal ini.';
      case 'maintenance':
        return 'Produk sedang dalam maintenance atau perbaikan.';
      case 'owner_blocked':
        return 'Pemilik memblokir tanggal ini untuk keperluan pribadi.';
      default:
        return 'Produk tidak tersedia pada tanggal ini.';
    }
  }
}
