import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart'; 

class RiwayatPage extends StatelessWidget {
  const RiwayatPage({super.key});
  
  // --- LOGIKA STATUS (SIMULASI CONFUSION MATRIX BINARY) ---
  // Batasan Baru: Suhu [26.0 - 30.0] dan pH [6.5 - 8.0]
  String _getWaterCondition(double suhu, double ph) {
    // Threshold Ideal Nyamuk (Diperbarui):
    final bool isIdealTemp = suhu >= 26.0 && suhu <= 30.0; 
    final bool isIdealPh = ph >= 6.5 && ph <= 8.0;

    // Potensi = Jika Keduanya Ideal
    if (isIdealTemp && isIdealPh) {
      return "Potensi";
    } 
    // Tidak Potensi = Jika Salah Satu atau Keduanya Tidak Ideal
    else {
      return "Tidak Potensi";
    }
  }

  // --- FUNGSI BARU: HAPUS DOKUMEN ---
  Future<void> _deleteMeasurement(BuildContext context, String docId) async {
    try {
      await FirebaseFirestore.instance
          .collection('data_sensor')
          .doc(docId)
          .delete();
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Riwayat berhasil dihapus.')),
      );

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menghapus riwayat: $e')),
      );
    }
  }

  // --- FUNGSI BARU: KONFIRMASI HAPUS ---
  void _confirmDelete(BuildContext context, String docId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Hapus Riwayat"),
        content: const Text("Apakah Anda yakin ingin menghapus pengukuran ini dari riwayat?"),
        actions: <Widget>[
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop(); // Tutup dialog
            },
            child: const Text("Batal"),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop(); // Tutup dialog
              _deleteMeasurement(context, docId); // Panggil fungsi hapus
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("Hapus", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    final isDarkMode = (Theme.of(context).brightness == Brightness.dark);
    final bgColor = isDarkMode ? const Color(0xFF0B1221) : const Color(0xFFF2F4F8); 
    final cardColor = isDarkMode ? const Color(0xFF161C2D) : Colors.white;
    final subTextColor = isDarkMode ? Colors.white70 : Colors.black54;
    final textColor = isDarkMode ? Colors.white : Colors.black;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: const Text("Riwayat Pengukuran"),
        backgroundColor: const Color(0xFF0D47A1),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('data_sensor')
            .orderBy('timestamp', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData || snapshot.data == null) { 
            return const Center(child: CircularProgressIndicator());
          }

          final data = snapshot.data!.docs;
          
          if (data.isEmpty) {
            return Center(
              child: Text("Tidak ada riwayat pengukuran.", style: TextStyle(color: subTextColor)),
            );
          }

          return ListView.builder(
            itemCount: data.length,
            itemBuilder: (context, i) {
              final docId = data[i].id; // Ambil ID dokumen
              final d = data[i].data() as Map<String, dynamic>;
              
              final double suhu = d['suhu']?.toDouble() ?? 0;
              final double ph = d['ph']?.toDouble() ?? 0;
              
              final String condition = d.containsKey('status') ? d['status'] : _getWaterCondition(suhu, ph);
              
              Color indicatorColor = condition.contains("Potensi") ? Colors.red : Colors.green;

              return Card(
                color: cardColor,
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: ListTile(
                  leading: Icon(Icons.location_on, color: indicatorColor),
                  title: Text(
                      "Lat: ${d['latitude']?.toStringAsFixed(4) ?? 'N/A'} | Lon: ${d['longitude']?.toStringAsFixed(4) ?? 'N/A'} (${condition})", style: TextStyle(color: textColor)),
                  // Subtitle hanya Suhu dan pH
                  subtitle: Text(
                      "Suhu: ${d['suhu'] ?? 'N/A'}°C | pH: ${d['ph'] ?? 'N/A'}", style: TextStyle(color: subTextColor)), 
                  
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Mengamankan akses timestamp agar tidak crash jika null
                      Text(
                        d['timestamp'] is Timestamp
                            ? DateFormat('HH:mm:ss \n dd/MM/yy').format((d['timestamp'] as Timestamp).toDate().toLocal())
                            : 'N/A',
                        style: TextStyle(fontSize: 10, color: subTextColor),
                        textAlign: TextAlign.right,
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _confirmDelete(context, docId), // Panggil konfirmasi
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}