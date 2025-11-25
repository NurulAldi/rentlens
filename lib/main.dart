import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';
import 'login_page.dart';
import 'register_page.dart';
import 'splash_page.dart';
import 'peminjam/home_page.dart';
import 'peminjam/notification_page.dart';
import 'peminjam/profile_page.dart';
import 'pemilik/produk_page.dart';
import 'pemilik/dashboard_page.dart';
import 'pemilik/pemilik_profile_page.dart';
import 'providers/product_provider.dart';
import 'providers/profile_provider.dart';
import 'providers/peminjam_profile_provider.dart';
import 'providers/booking_provider.dart';
import 'pages/inbox_page.dart';
import 'pages/kyc_status_page.dart';
import 'pages/admin_kyc_page.dart';
import 'pages/admin_login_page.dart';
import 'pages/admin_reports_page.dart';
import 'pages/report_detail_page.dart';
import 'pages/user_reports_list_page.dart';
import 'pages/admin_payment_verification_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load environment variables
  String? url;
  String? anonKey;

  try {
    await dotenv.load(fileName: '.env');
    url = dotenv.env['SUPABASE_URL'];
    anonKey = dotenv.env['SUPABASE_ANON_KEY'];
  } catch (e) {
    // If .env is missing or invalid, continue without Supabase
    debugPrint('Could not load .env file: $e');
  }

  // Initialize Supabase only if credentials are available
  if (url != null && url.isNotEmpty && anonKey != null && anonKey.isNotEmpty) {
    try {
      await Supabase.initialize(url: url, anonKey: anonKey);
      debugPrint('Supabase initialized successfully');
    } catch (e) {
      debugPrint('Failed to initialize Supabase: $e');
    }
  } else {
    debugPrint('Supabase credentials not found in .env file');
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ProductProvider()),
        ChangeNotifierProvider(create: (_) => ProfileProvider()),
        ChangeNotifierProvider(create: (_) => PeminjamProfileProvider()),
        ChangeNotifierProvider(create: (_) => BookingProvider()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Rent Lens',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF5C62F6)),
          useMaterial3: true,
        ),
        home: const SplashPage(),
        routes: {
          '/login': (context) => const LoginPage(),
          '/register': (context) => const RegisterPage(),
          '/home': (context) => const HomePage(),
          '/notifications': (context) => const NotificationPage(),
          '/inbox': (context) => const InboxPage(),
          '/profile': (context) => const ProfilePage(),
          '/pemilik/profile': (context) => const PemilikProfilePage(),
          '/pemilik/produk': (context) => const PemilikProdukPage(),
          '/pemilik/dashboard': (context) => const PemilikDashboardPage(),
          '/kyc/status': (context) => const KycStatusPage(),
          '/admin/kyc': (context) => const AdminKycPage(),
          '/admin/login': (context) => const AdminLoginPage(),
          '/admin/reports': (context) => const AdminReportsPage(),
          '/admin/user-reports': (context) => const UserReportsListPage(),
          '/admin/payments': (context) => const AdminPaymentVerificationPage(),
        },
        onGenerateRoute: (settings) {
          // Handle dynamic routes
          if (settings.name == '/admin/reports/detail') {
            final reportId = settings.arguments as String;
            return MaterialPageRoute(
              builder: (context) => ReportDetailPage(reportId: reportId),
            );
          }
          return null;
        },
      ),
    );
  }
}
