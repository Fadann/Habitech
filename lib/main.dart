import 'package:flutter/material.dart'; 
import 'package:firebase_core/firebase_core.dart';
// MonitoringPage diimpor karena OnboardingPage akan menavigasi ke sana
// Import halaman baru untuk Onboarding
import 'onboarding_page.dart'; 

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Pastikan inisialisasi Firebase berjalan sebelum runApp
  try {
    await Firebase.initializeApp();
  } catch (e) {
    // Handle error jika inisialisasi gagal
    print("Error initializing Firebase: $e");
  }
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HabiTech',
      theme: ThemeData(
        // Tema utama
        primarySwatch: Colors.indigo,
        // Latar belakang utama aplikasi
        scaffoldBackgroundColor: const Color(0xFFF2F4F8), 
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0D47A1), // Deep Blue (Sesuai MonitoringPage)
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF1A237E), // Deep Indigo (Sesuai MonitoringPage)
            foregroundColor: Colors.white,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(12)),
            ),
          ),
        ),
      ),
      debugShowCheckedModeBanner: false,
      // Mulai dengan OnboardingPage
      home: const OnboardingPage(), 
    );
  }
}