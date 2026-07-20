import 'package:flutter/material.dart';
import 'monitoring_page.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<Map<String, String>> onboardingData = [
    {
      "title": "Selamat Datang",
      "description":
          "Aplikasi ini memonitor kualitas air genangan yang berpotensi menjadi sarang nyamuk malaria.",
      "image": "assets/images/habiiTech.png", 
    },
    {
      "title": "Faktor & Klasifikasi",
      "description":
          "Sistem mengklasifikasikan air menjadi POTENSI atau TIDAK POTENSI berdasarkan batas Suhu (26.0 - 30.0 °C) dan pH (6.5 - 8.0) ideal untuk nyamuk.", 
      "image": "assets/images/KualitasAir.png",
    },
    {
      "title": "Deteksi Dini", 
      "description":
          "Klasifikasi Potensi/Tidak Potensi membantu mengidentifikasi area genangan air yang berisiko, memungkinkan tindakan pencegahan yang cepat.",
      "image": "assets/images/DeteksiDini.png",
    },
  ];
// ... (Sisa kode tidak berubah)
// ...
  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              itemCount: onboardingData.length,
              onPageChanged: (index) {
                setState(() {
                  _currentPage = index;
                });
              },
              // *imagePath* diteruskan ke OnboardingContent
              itemBuilder: (context, index) => OnboardingContent(
                title: onboardingData[index]["title"]!,
                description: onboardingData[index]["description"]!,
                imagePath: onboardingData[index]["image"]!, 
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: List.generate(
                    onboardingData.length,
                    (index) => buildDot(index),
                  ),
                ),
                ElevatedButton(
                  onPressed: () {
                    if (_currentPage < onboardingData.length - 1) {
                      _pageController.nextPage(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeIn);
                    } else {
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(
                          builder: (context) => const MonitoringPage(),
                        ),
                      );
                    }
                  },
                  child: Text(
                      _currentPage == onboardingData.length - 1 ? "LANJUT" : "NEXT"),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Container buildDot(int index) {
    return Container(
      margin: const EdgeInsets.only(right: 5),
      height: 6,
      width: _currentPage == index ? 20 : 6,
      decoration: BoxDecoration(
        color: _currentPage == index ? const Color(0xFF1A237E) : Colors.grey, 
        borderRadius: BorderRadius.circular(3),
      ),
    );
  }
}

class OnboardingContent extends StatelessWidget {
  final String title;
  final String description;
  final String imagePath;

  const OnboardingContent({
    super.key,
    required this.title,
    required this.description,
    required this.imagePath,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Gambar/Logo
        Image.asset(
          imagePath, 
          height: 250, // Ukuran disepakati
          errorBuilder: (context, error, stackTrace) {
            // Fallback jika asset tidak ditemukan (untuk debugging)
            return const Icon(Icons.error, size: 100, color: Colors.red);
          },
        ),
          
        const SizedBox(height: 0),
        
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40.0),
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1A237E), // Deep Indigo
            ),
            textAlign: TextAlign.center,
          ),
        ),
        
        const SizedBox(height: 0),
        
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40.0),
          child: Text(
            description,
            style: const TextStyle(
              fontSize: 15,
              color: Colors.black54,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}