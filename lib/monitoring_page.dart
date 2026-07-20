import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:geolocator/geolocator.dart';
import 'riwayat_page.dart';

class MonitoringPage extends StatefulWidget {
  const MonitoringPage({super.key});

  @override
  State<MonitoringPage> createState() => _MonitoringPageState();
}

class _MonitoringPageState extends State<MonitoringPage>
    with TickerProviderStateMixin {
  bool isDarkMode = false;
  LatLng _currentLocation = const LatLng(5.1041, 117.6576);
  bool _isLoadingLocation = true;
  late AnimationController _pulseController;
  late AnimationController _fadeController;

  @override
  void initState() {
    super.initState();
    _determinePosition();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..forward();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  // --- FUNGSI GPS HP (Geolocator) ---
  Future<void> _determinePosition() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() => _isLoadingLocation = false);
      _showSnackBar("Layanan Lokasi dinonaktifkan. Mohon aktifkan GPS Anda.");
      return;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        setState(() => _isLoadingLocation = false);
        _showSnackBar(
            "Izin lokasi ditolak. Map akan menggunakan lokasi default.");
        return;
      }
    }

    try {
      Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);
      if (mounted) {
        setState(() {
          _currentLocation = LatLng(position.latitude, position.longitude);
          _isLoadingLocation = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingLocation = false);
        _showSnackBar("Gagal mendapatkan lokasi HP: $e");
      }
    }
  }

  void _showSnackBar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.info_outline, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(child: Text(message)),
            ],
          ),
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          backgroundColor: Colors.black87,
          margin: const EdgeInsets.all(16),
        ),
      );
    }
  }

  // --- LOGIKA STATUS ---
  String _getWaterCondition(double suhu, double ph) {
    if (suhu == 0 && ph == 0) {
      return "Tunggu Data... ";
    }

    final bool isIdealTemp = suhu >= 26.0 && suhu <= 30.0;
    final bool isIdealPh = ph >= 6.5 && ph <= 8.0;

    if (isIdealTemp && isIdealPh) {
      return "Potensi 🔴";
    } else {
      return "Tidak Potensi 🟢";
    }
  }

  // --- SIMPAN PENGUKURAN ---
  Future<void> _saveMeasurement(Map<String, dynamic>? dataLatest) async {
    if (_isLoadingLocation) {
      _showSnackBar("Gagal menyimpan. Lokasi HP belum siap. Coba lagi.");
      return;
    }

    final double suhu = dataLatest?['suhu']?.toDouble() ?? 0;
    final double ph = dataLatest?['ph']?.toDouble() ?? 0;

    await FirebaseFirestore.instance.collection('data_sensor').add({
      'latitude': _currentLocation.latitude,
      'longitude': _currentLocation.longitude,
      'suhu': suhu,
      'ph': ph,
      'status': _getWaterCondition(suhu, ph),
      'timestamp': DateTime.now(),
    });

    _showSnackBar("✓ Pengukuran berhasil disimpan!");
  }

  // --- DETAIL MARKER ---
  void _showMarkerDetails(BuildContext context, Map<String, dynamic> data) {
    Timestamp? timestamp = data['timestamp'] as Timestamp?;
    final String timestampStr = timestamp != null
        ? DateFormat('dd MMM yyyy, HH:mm:ss')
            .format(timestamp.toDate().toLocal())
        : 'N/A';

    final double suhu = data['suhu']?.toDouble() ?? 0;
    final double ph = data['ph']?.toDouble() ?? 0;
    final String status = data['status'] ?? _getWaterCondition(suhu, ph);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: isDarkMode ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 50,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: status.contains("Potensi")
                          ? [const Color(0xFFFF6B6B), const Color(0xFFFF8E53)]
                          : [const Color(0xFF51CF66), const Color(0xFF37B24D)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    status.contains("Potensi")
                        ? Icons.warning_rounded
                        : Icons.check_circle_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Detail Pengukuran",
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: isDarkMode ? Colors.white : Colors.black87,
                        ),
                      ),
                      Text(
                        status,
                        style: TextStyle(
                          fontSize: 14,
                          color: status.contains("Potensi")
                              ? Colors.red
                              : Colors.green,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            _buildDetailRow(Icons.access_time_rounded, "Waktu", timestampStr),
            _buildDetailRow(Icons.thermostat_rounded, "Suhu",
                "${data['suhu'] ?? 'N/A'} °C"),
            _buildDetailRow(
                Icons.water_drop_rounded, "pH", "${data['ph'] ?? 'N/A'}"),
            _buildDetailRow(Icons.location_on_rounded, "Koordinat",
                "${data['latitude']?.toStringAsFixed(4) ?? 'N/A'}, ${data['longitude']?.toStringAsFixed(4) ?? 'N/A'}"),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF667eea),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
                onPressed: () => Navigator.pop(context),
                child: const Text("Tutup",
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF667eea).withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: const Color(0xFF667eea)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: isDarkMode ? Colors.white : Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- BUILD MAP ---
  Widget _buildMapWithMarkers(double mapLat, double mapLon, Color bgColor,
      List<DocumentSnapshot> allHistoryDocs) {
    final List<Marker> historyMarkers = allHistoryDocs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      final double lat = data['latitude']?.toDouble() ?? 0;
      final double lon = data['longitude']?.toDouble() ?? 0;
      final double suhu = data['suhu']?.toDouble() ?? 0;
      final double ph = data['ph']?.toDouble() ?? 0;
      final String condition = data['status'] ?? _getWaterCondition(suhu, ph);

      Color markerColor = condition.contains("Potensi")
          ? const Color(0xFFFF6B6B)
          : const Color(0xFF51CF66);

      return Marker(
        point: LatLng(lat, lon),
        width: 50,
        height: 50,
        child: GestureDetector(
          onTap: () => _showMarkerDetails(context, data),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: markerColor.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
              ),
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: markerColor,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: markerColor.withOpacity(0.5),
                      blurRadius: 12,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child:
                    const Icon(Icons.water_drop, color: Colors.white, size: 20),
              ),
            ],
          ),
        ),
      );
    }).toList();

    historyMarkers.add(Marker(
      point: LatLng(mapLat, mapLon),
      width: 70,
      height: 70,
      child: AnimatedBuilder(
        animation: _pulseController,
        builder: (context, child) {
          return Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  color: Colors.blue
                      .withOpacity(0.1 + _pulseController.value * 0.2),
                  shape: BoxShape.circle,
                ),
              ),
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.blue.withOpacity(0.6),
                      blurRadius: 16,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: const Icon(Icons.my_location_rounded,
                    color: Colors.white, size: 28),
              ),
            ],
          );
        },
      ),
    ));

    return Container(
      margin: const EdgeInsets.all(16),
      height: MediaQuery.of(context).size.height * 0.38,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          children: [
            FlutterMap(
              options: MapOptions(
                initialCenter: LatLng(mapLat, mapLon),
                initialZoom: 16,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.malaria2025',
                ),
                MarkerLayer(markers: historyMarkers),
              ],
            ),
            if (_isLoadingLocation)
              Container(
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        strokeWidth: 3,
                      ),
                      SizedBox(height: 16),
                      Text(
                        "Mendapatkan lokasi...",
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // Widget Builder Utama
  Widget _buildMonitoringLayout(
      double mapLat,
      double mapLon,
      Color bgColor,
      Color cardColor,
      Color subTextColor,
      Color textColor,
      double suhu,
      double ph,
      String waterCondition,
      String timestamp,
      List<DocumentSnapshot> allDocs) {
    return FadeTransition(
      opacity: _fadeController,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildMapWithMarkers(mapLat, mapLon, bgColor, allDocs),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Column(
                children: [
                  _buildPremiumStatusCard(
                      waterCondition, cardColor, textColor, subTextColor),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _buildNeumorphicSensorCard(
                          "Suhu",
                          "$suhu",
                          "°C",
                          Icons.thermostat_rounded,
                          const Color(0xFFFF6B6B),
                          const Color(0xFFFFE66D),
                          cardColor,
                          textColor,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: _buildNeumorphicSensorCard(
                          "pH Level",
                          ph.toStringAsFixed(1),
                          "",
                          Icons.water_drop_rounded,
                          const Color(0xFF4ECDC4),
                          const Color(0xFF44A08D),
                          cardColor,
                          textColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildFloatingActionCard(mapLat, mapLon, timestamp, cardColor,
                      textColor, subTextColor, allDocs),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _buildGradientButton(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const RiwayatPage()),
                );
              },
              icon: Icons.history_rounded,
              label: "Lihat Riwayat Pengukuran",
              colors: const [Color(0xFF667eea), Color(0xFF764ba2)],
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Color bgColor =
        isDarkMode ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
    final Color cardColor = isDarkMode ? const Color(0xFF1E293B) : Colors.white;
    final Color textColor = isDarkMode ? Colors.white : const Color(0xFF0F172A);
    final Color subTextColor =
        isDarkMode ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    final double mapLat = _currentLocation.latitude;
    final double mapLon = _currentLocation.longitude;

    return Scaffold(
      backgroundColor: bgColor,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF667eea), Color(0xFF764ba2)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF667eea).withOpacity(0.3),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
        ),
        title: const Text(
          "Water Quality Monitor",
          style: TextStyle(
              fontWeight: FontWeight.w700, fontSize: 20, letterSpacing: 0.5),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 12, top: 8, bottom: 8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.25),
              borderRadius: BorderRadius.circular(14),
              border:
                  Border.all(color: Colors.white.withOpacity(0.3), width: 1.5),
            ),
            child: IconButton(
              icon: Icon(
                isDarkMode ? Icons.wb_sunny_rounded : Icons.nights_stay_rounded,
                size: 22,
              ),
              onPressed: () => setState(() => isDarkMode = !isDarkMode),
            ),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('data_sensor')
            .orderBy('timestamp', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        strokeWidth: 3,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    "Memuat data...",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            );
          }
          if (!snapshot.hasData ||
              snapshot.data == null ||
              snapshot.data!.docs.isEmpty) {
            const String timestamp = 'N/A';
            return _buildMonitoringLayout(mapLat, mapLon, bgColor, cardColor,
                subTextColor, textColor, 0, 0, 'Tunggu Data...', timestamp, []);
          }

          final allDocs = snapshot.data!.docs;
          final dataLatest = allDocs.isNotEmpty
              ? allDocs.first.data() as Map<String, dynamic>
              : null;

          final double suhu = dataLatest?['suhu']?.toDouble() ?? 0;
          final double ph = dataLatest?['ph']?.toDouble() ?? 0;
          final String waterCondition = _getWaterCondition(suhu, ph);

          final Timestamp? rawTimestamp =
              dataLatest?['timestamp'] as Timestamp?;
          final String timestamp = rawTimestamp != null
              ? DateFormat('dd MMM yyyy, HH:mm')
                  .format(rawTimestamp.toDate().toLocal())
              : 'N/A';

          return _buildMonitoringLayout(
              mapLat,
              mapLon,
              bgColor,
              cardColor,
              subTextColor,
              textColor,
              suhu,
              ph,
              waterCondition,
              timestamp,
              allDocs);
        },
      ),
    );
  }

  // --- WIDGET HELPER PREMIUM ---

  Widget _buildPremiumStatusCard(
      String condition, Color cardColor, Color textColor, Color subTextColor) {
    Color gradientStart, gradientEnd;
    IconData icon;
    String title, statusText;
    Color shadowColor;

    if (condition.contains("Potensi")) {
      gradientStart = const Color(0xFFFF6B6B);
      gradientEnd = const Color(0xFFFF8E53);
      icon = Icons.warning_amber_rounded;
      title = "Potensi Tinggi";
      statusText = "Kondisi ideal untuk perkembangan nyamuk terdeteksi";
      shadowColor = const Color(0xFFFF6B6B);
    } else if (condition.contains("Tidak Potensi")) {
      gradientStart = const Color(0xFF51CF66);
      gradientEnd = const Color(0xFF37B24D);
      icon = Icons.verified_rounded;
      title = "Kondisi Aman";
      statusText = "Parameter air tidak mendukung perkembangan nyamuk";
      shadowColor = const Color(0xFF51CF66);
    } else {
      gradientStart = const Color(0xFF748FFC);
      gradientEnd = const Color(0xFF5C7CFA);
      icon = Icons.hourglass_empty_rounded;
      title = "Menunggu Data";
      statusText = "Sistem sedang mengumpulkan data dari sensor";
      shadowColor = const Color(0xFF748FFC);
    }

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [gradientStart, gradientEnd],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: shadowColor.withOpacity(0.4),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -30,
            top: -30,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.25),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(icon, size: 32, color: Colors.white),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Status Klasifikasi",
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.9),
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: Colors.white.withOpacity(0.3), width: 1),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline_rounded,
                          color: Colors.white, size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          statusText,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            height: 1.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNeumorphicSensorCard(
    String title,
    String value,
    String unit,
    IconData icon,
    Color color1,
    Color color2,
    Color cardColor,
    Color textColor,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: isDarkMode
                ? Colors.black.withOpacity(0.3)
                : Colors.grey.withOpacity(0.15),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: isDarkMode
                ? Colors.white.withOpacity(0.02)
                : Colors.white.withOpacity(0.9),
            blurRadius: 15,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: textColor.withOpacity(0.6),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [color1, color2]),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: color1.withOpacity(0.4),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(icon, size: 22, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w800,
                  color: textColor,
                  height: 1,
                  letterSpacing: -1,
                ),
              ),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  unit,
                  style: TextStyle(
                    fontSize: 18,
                    color: textColor.withOpacity(0.5),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            height: 8,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [color1.withOpacity(0.2), color2],
              ),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFloatingActionCard(
    double mapLat,
    double mapLon,
    String timestamp,
    Color cardColor,
    Color textColor,
    Color subTextColor,
    List<DocumentSnapshot> allDocs,
  ) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: isDarkMode
                ? Colors.black.withOpacity(0.3)
                : Colors.grey.withOpacity(0.15),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF667eea).withOpacity(0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.location_on_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Lokasi Monitoring",
                      style: TextStyle(
                        color: textColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 17,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "Data real-time sensor",
                      style: TextStyle(
                        color: subTextColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _buildInfoRow(Icons.access_time_rounded, "Update Terakhir", timestamp,
              subTextColor, textColor),
          const SizedBox(height: 12),
          _buildInfoRow(
            Icons.my_location_rounded,
            "Koordinat HP",
            "(${mapLat.toStringAsFixed(4)}, ${mapLon.toStringAsFixed(4)})",
            subTextColor,
            textColor,
          ),
          const SizedBox(height: 20),
          _buildGradientButton(
            onTap: () {
              final dataLatest = allDocs.isNotEmpty
                  ? allDocs.first.data() as Map<String, dynamic>
                  : null;
              _saveMeasurement(dataLatest);
            },
            icon: Icons.save_rounded,
            label: "Simpan Pengukuran (Scan)",
            colors: const [Color(0xFF11998e), Color(0xFF38ef7d)],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value,
      Color subTextColor, Color textColor) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDarkMode
            ? Colors.white.withOpacity(0.05)
            : Colors.grey.withOpacity(0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDarkMode
              ? Colors.white.withOpacity(0.1)
              : Colors.grey.withOpacity(0.1),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF667eea).withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: const Color(0xFF667eea)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: subTextColor,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                    letterSpacing: 0.2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGradientButton({
    required VoidCallback onTap,
    required IconData icon,
    required String label,
    required List<Color> colors,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: colors),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: colors.first.withOpacity(0.4),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 28),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: Colors.white, size: 20),
                ),
                const SizedBox(width: 14),
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
