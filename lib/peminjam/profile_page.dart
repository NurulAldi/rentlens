// Pindahan dari lib/profile_page.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import '../widgets/app_drawer.dart';
import '../utils/drawer_navigator.dart';
import '../models/session.dart';
import '../providers/peminjam_profile_provider.dart';
import 'peminjam_edit_profile_page.dart';
import '../pages/my_bookings_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  DrawerMenu activeDrawerMenu = DrawerMenu.profil;

  String _formatDate(DateTime date) {
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${months[date.month - 1]} ${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<PeminjamProfileProvider>(
      builder: (context, profileProvider, child) {
        return Scaffold(
          key: _scaffoldKey,
          backgroundColor: Colors.grey[100],
          drawerScrimColor: Colors.black.withOpacity(0.4),
          drawer: AppDrawer(
            activeMenu: activeDrawerMenu,
            role: 'peminjam',
            onMenuTap: (m) => DrawerNavigator.go(context, m),
          ),
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              onPressed: () => _scaffoldKey.currentState?.openDrawer(),
              icon: SvgPicture.asset(
                'assets/images/sidebar_ham.svg',
                width: 24,
                height: 24,
              ),
            ),
            actions: [
              PopupMenuButton<String>(
                icon: SvgPicture.asset(
                  'assets/images/setting.svg',
                  width: 24,
                  height: 24,
                ),
                offset: const Offset(0, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit, size: 20),
                        SizedBox(width: 12),
                        Text('Edit Profil'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'logout',
                    child: Row(
                      children: [
                        Icon(Icons.logout, size: 20, color: Colors.red),
                        SizedBox(width: 12),
                        Text('Logout', style: TextStyle(color: Colors.red)),
                      ],
                    ),
                  ),
                ],
                onSelected: (value) {
                  if (value == 'edit') {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const PeminjamEditProfilePage(),
                      ),
                    );
                  } else if (value == 'logout') {
                    Session.logout();
                    Navigator.pushNamedAndRemoveUntil(
                      context,
                      '/login',
                      (_) => false,
                    );
                  }
                },
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header profile
                Center(
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 48,
                        backgroundColor: Colors.grey.shade300,
                        backgroundImage: profileProvider.imagePath != null
                            ? FileImage(File(profileProvider.imagePath!))
                            : profileProvider.imageAsset != null
                            ? (profileProvider.imageAsset!.startsWith(
                                        'http://',
                                      ) ||
                                      profileProvider.imageAsset!.startsWith(
                                        'https://',
                                      ))
                                  ? NetworkImage(profileProvider.imageAsset!)
                                        as ImageProvider
                                  : AssetImage(profileProvider.imageAsset!)
                                        as ImageProvider
                            : null,
                        child:
                            profileProvider.imagePath == null &&
                                profileProvider.imageAsset == null
                            ? const Icon(
                                Icons.person,
                                size: 48,
                                color: Colors.grey,
                              )
                            : null,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            profileProvider.name,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (profileProvider.isVerified) ...[
                            const SizedBox(width: 6),
                            Image.asset(
                              'assets/images/verified.png',
                              width: 20,
                              height: 20,
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Info Card without title
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x14000000),
                        blurRadius: 10,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Info row with icons (responsive wrap)
                      Wrap(
                        spacing: 16,
                        runSpacing: 8,
                        children: [
                          if (profileProvider.joinDate != null)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.calendar_today,
                                  size: 16,
                                  color: Colors.grey,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Bergabung ${_formatDate(profileProvider.joinDate!)}',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Colors.black87,
                                  ),
                                ),
                              ],
                            ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.phone,
                                size: 16,
                                color: Colors.grey,
                              ),
                              const SizedBox(width: 6),
                              const Text(
                                '08123456789',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.location_on,
                                size: 16,
                                color: Colors.grey,
                              ),
                              const SizedBox(width: 6),
                              const Text(
                                'Murai 22B',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      // Bio section
                      if (profileProvider.bio.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        const Divider(),
                        const SizedBox(height: 8),
                        Text(
                          profileProvider.bio,
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.black87,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // History Peminjaman Card
                _SectionCard(
                  title: 'History Peminjaman',
                  trailing: GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const MyBookingsPage(),
                        ),
                      );
                    },
                    child: const Text(
                      'Lihat Semua >',
                      style: TextStyle(color: Colors.blue),
                    ),
                  ),
                  child: profileProvider.name == 'Mas Rusdi'
                      ? Column(
                          children: const [
                            _HistoryItem(
                              image: 'assets/images/gambar_produk.png',
                              name: 'Nikon Z6 III',
                              price: 'Rp 199.000/hari',
                              date: 'Tanggal: 09/10/2025 - 13/10/2025',
                            ),
                            SizedBox(height: 12),
                            _HistoryItem(
                              image: 'assets/images/gambar_produk.png',
                              name: 'Nikon Z6 III',
                              price: 'Rp 199.000/hari',
                              date: 'Tanggal: 08/10/2025 - 12/10/2025',
                            ),
                          ],
                        )
                      : Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24.0),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.history,
                                  size: 48,
                                  color: Colors.grey.shade400,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Belum ada riwayat peminjaman',
                                  style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                ),

                const SizedBox(height: 16),

                // Rating dan Ulasan
                const Text(
                  'Rating dan Ulasan',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                if (profileProvider.name == 'Mas Rusdi') ...[
                  Row(
                    children: const [
                      Icon(Icons.star, color: Color(0xFFFFC107), size: 32),
                      SizedBox(width: 8),
                      Text(
                        '4,0',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    '123.456',
                    style: TextStyle(color: Colors.black54),
                  ),
                  const SizedBox(height: 12),
                  const _ReviewCard(),
                ] else ...[
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        children: [
                          Icon(
                            Icons.star_outline,
                            size: 48,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Belum ada ulasan',
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Berikan ulasan setelah menyewa produk',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, this.trailing, required this.child});
  final String title;
  final Widget? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _HistoryItem extends StatelessWidget {
  const _HistoryItem({
    required this.image,
    required this.name,
    required this.price,
    required this.date,
  });
  final String image;
  final String name;
  final String price;
  final String date;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.asset(image, width: 52, height: 52, fit: BoxFit.cover),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(
                price,
                style: const TextStyle(
                  color: Color(0xFFEA7A00),
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                date,
                style: const TextStyle(color: Colors.black54, fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(
                radius: 16,
                backgroundImage: AssetImage(
                  'assets/images/profile_image2.jpeg',
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'Mas Amba',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  SizedBox(height: 2),
                  Text(
                    '09/10/2025',
                    style: TextStyle(color: Colors.black54, fontSize: 12),
                  ),
                ],
              ),
              const Spacer(),
              Row(
                children: const [
                  Icon(Icons.star, color: Color(0xFFFFC107), size: 16),
                  Icon(Icons.star, color: Color(0xFFFFC107), size: 16),
                  Icon(Icons.star, color: Color(0xFFFFC107), size: 16),
                  Icon(Icons.star, color: Color(0xFFFFC107), size: 16),
                  Icon(Icons.star_border, color: Color(0xFFFFC107), size: 16),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Mas Rusdi loh rek, jujur banget kalau soal minjam barang, dibilang sama sistem durasi pinjamannya 7 hari eh baru juga sehari udah dikembalikan, baik banget loh ya',
          ),
        ],
      ),
    );
  }
}
