import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../models/session.dart';

enum DrawerMenu {
  home,
  dashboard,
  produk,
  notifikasi,
  inbox,
  profil,
  kyc,
  adminKyc,
  adminReports,
  adminUserReports,
  adminPayments,
}

class AppDrawer extends StatelessWidget {
  final DrawerMenu activeMenu;
  final void Function(DrawerMenu) onMenuTap;
  final String role; // 'peminjam' or 'pemilik'

  const AppDrawer({
    super.key,
    required this.activeMenu,
    required this.onMenuTap,
    required this.role,
  });

  @override
  Widget build(BuildContext context) {
    // Gunakan role dari Session agar tidak mismatch
    final bool isPeminjam = Session.isPeminjam;

    Widget item({
      required DrawerMenu menu,
      required String label,
      required String iconAsset,
      bool isLogout = false,
    }) {
      final active = menu == activeMenu;
      return InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () async {
          // Tutup drawer dulu → lalu navigasi (hindari race)
          Navigator.pop(context);
          await Future.delayed(const Duration(milliseconds: 160));

          if (isLogout) {
            Session.logout();
            if (context.mounted) {
              Navigator.pushNamedAndRemoveUntil(
                context,
                '/login',
                (_) => false,
              );
            }
          } else {
            onMenuTap(menu);
          }
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: active && !isLogout
                ? Colors.grey.shade200
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              SvgPicture.asset(iconAsset, width: 20, height: 20),
              const SizedBox(width: 12),
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  color: isLogout ? Colors.red : null,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Drawer(
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconButton(
                icon: SvgPicture.asset(
                  'assets/images/back_button.svg',
                  width: 24,
                  height: 24,
                ),
                onPressed: () => Navigator.pop(context),
              ),
              const SizedBox(height: 8),
              // Menu untuk peminjam
              if (isPeminjam) ...[
                item(
                  menu: DrawerMenu.home,
                  label: 'Home',
                  iconAsset: 'assets/images/home.svg',
                ),
                const SizedBox(height: 8),
              ],
              // Menu untuk pemilik
              if (!isPeminjam) ...[
                item(
                  menu: DrawerMenu.dashboard,
                  label: 'Dashboard',
                  iconAsset: 'assets/images/dashboard.svg',
                ),
                const SizedBox(height: 8),
                item(
                  menu: DrawerMenu.produk,
                  label: 'Produk',
                  iconAsset: 'assets/images/produk.svg',
                ),
                const SizedBox(height: 8),
              ],
              // Menu untuk semua role
              item(
                menu: DrawerMenu.notifikasi,
                label: 'Notifikasi',
                iconAsset: 'assets/images/notif.svg',
              ),
              const SizedBox(height: 8),
              item(
                menu: DrawerMenu.inbox,
                label: 'Chat',
                iconAsset:
                    'assets/images/store.svg', // Using store icon temporarily for chat
              ),
              const SizedBox(height: 8),
              item(
                menu: DrawerMenu.profil,
                label: 'Profil',
                iconAsset: 'assets/images/profile.svg',
              ),
              // KYC menu for peminjam and pemilik (not admin)
              if (!Session.isAdmin) ...[
                const SizedBox(height: 8),
                item(
                  menu: DrawerMenu.kyc,
                  label: 'Verifikasi KYC',
                  iconAsset:
                      'assets/images/notif.svg', // TODO: add proper KYC icon
                ),
              ],
              // Admin KYC menu (only for admin)
              if (Session.isAdmin) ...[
                const SizedBox(height: 8),
                item(
                  menu: DrawerMenu.adminKyc,
                  label: 'Review KYC',
                  iconAsset: 'assets/images/notif.svg', // TODO: add proper icon
                ),
                const SizedBox(height: 8),
                item(
                  menu: DrawerMenu.adminReports,
                  label: 'Laporan Produk',
                  iconAsset: 'assets/images/notif.svg', // TODO: add proper icon
                ),
                const SizedBox(height: 8),
                item(
                  menu: DrawerMenu.adminUserReports,
                  label: 'Laporan Pengguna',
                  iconAsset: 'assets/images/notif.svg', // TODO: add proper icon
                ),
                const SizedBox(height: 8),
                item(
                  menu: DrawerMenu.adminPayments,
                  label: 'Verifikasi Pembayaran',
                  iconAsset: 'assets/images/notif.svg', // TODO: add proper icon
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
