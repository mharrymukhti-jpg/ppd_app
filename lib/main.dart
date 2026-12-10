import 'dart:io';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';

import 'services/api_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  String? token;
  Map<String, dynamic>? user;

  final prefs = await SharedPreferences.getInstance();
  token = prefs.getString('token');

  if (token != null) {
    try {
      user = await ApiService.getProfile(token);
    } catch (e) {
      await prefs.remove('token');
      token = null;
      user = null;
    }
  }

  runApp(PPDApp(initialUser: user, initialToken: token));
}

// ======================================================
// KONFIGURASI APLIKASI
// ======================================================

class PPDApp extends StatelessWidget {
  final Map<String, dynamic>? initialUser;
  final String? initialToken;

  const PPDApp({super.key, this.initialUser, this.initialToken});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Jadwal Dinas PPD',
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Roboto',
        scaffoldBackgroundColor: const Color(0xFFF8F7FC),
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF4930A5)),
      ),
      home: initialUser != null && initialToken != null
          ? MainPage(user: initialUser!, token: initialToken!)
          : const LoginPage(),
    );
  }
}

// ======================================================
// DATA SEMENTARA
// ======================================================

final Color warnaUtama = const Color(0xFF4930A5);
final Color warnaMuda = const Color(0xFFF0ECFC);

final List<String> daftarDivisi = [
  'Protokoler',
  'Ambassador',
  'Paduan Suara',
  'Seni Budaya',
];

final List<Map<String, dynamic>> dataAwalKegiatan = [
  {
    'nama': 'Acara Dies Natalis',
    'divisi': 'Protokoler',
    'tanggal': '10 Desember 2026',
    'waktu': '08.00 WIB',
    'lokasi': 'Aula Kampus',
    'deskripsi': 'Kegiatan ini merupakan acara tahunan universitas yang melibatkan seluruh civitas akademika.',
    'anggota': ['Anggota 1', 'Anggota 2', 'Anggota 3'],
    'pembaruan': 'Jadwal kegiatan telah diperbarui.',
  },
  {
    'nama': 'Latihan Paduan Suara',
    'divisi': 'Paduan Suara',
    'tanggal': '12 Desember 2026',
    'waktu': '15.00 WIB',
    'lokasi': 'Ruang Musik',
    'deskripsi': 'Latihan rutin untuk persiapan penampilan.',
    'anggota': ['Anggota 1', 'Anggota 2'],
    'pembaruan': 'Jadwal awal.',
  },
  {
    'nama': 'Promosi Kampus',
    'divisi': 'Ambassador',
    'tanggal': '15 Desember 2026',
    'waktu': '09.00 WIB',
    'lokasi': 'Gedung Utama',
    'deskripsi': 'Kegiatan promosi dan pengenalan lingkungan kampus.',
    'anggota': ['Anggota 1', 'Anggota 2'],
    'pembaruan': 'Jadwal awal.',
  },
];

final List<Map<String, dynamic>> dataAwalPrestasi = [
  {
    'nama': 'Juara 1 Lomba Paduan Suara Tingkat Universitas',
    'divisi': 'Paduan Suara',
    'tanggal': '20 Mei 2026',
    'ikon': Icons.emoji_events,
  },
];

// ======================================================
// HALAMAN UTAMA DAN NAVIGASI
// ======================================================

class MainPage extends StatefulWidget {
  final Map<String, dynamic> user;
  final String token;

  const MainPage({super.key, required this.user, required this.token});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int halamanAktif = 0;

  List<Map<String, dynamic>> daftarKegiatan = [];
  List<Map<String, dynamic>> daftarPrestasi = [];

  bool sedangMemuatJadwal = true;
  String? errorJadwal;

  bool sedangMemuatPrestasi = true;
  String? errorPrestasi;

  @override
  void initState() {
    super.initState();

    muatJadwal();
    muatPrestasi();
  }

  // Mengambil jadwal dari Laravel API
  Future<void> muatJadwal() async {
    setState(() {
      sedangMemuatJadwal = true;
      errorJadwal = null;
    });

    try {
      final hasil = await ApiService.getEvents(widget.token);

      final List<Map<String, dynamic>> data = hasil.map((item) {
        final event = Map<String, dynamic>.from(item);

        final tanggalMulai = DateTime.parse(event['start_at'].toString())
            .toLocal();

        final tanggalSelesai = DateTime.parse(event['end_at'].toString())
            .toLocal();

        final division = event['division'];

        return {
          'id': event['id'],
          'nama': event['title'] ?? '-',
          'divisi': division is Map ? division['name'] ?? '-' : '-',
          'tanggal':
              '${tanggalMulai.day} ${namaBulan(tanggalMulai.month)} ${tanggalMulai.year}',
          'waktu':
              '${formatWaktu(tanggalMulai)} - ${formatWaktu(tanggalSelesai)} WIB',
          'lokasi': event['location'] ?? '-',
          'deskripsi': event['description'] ?? '-',
          'anggota': <String>[],
          'pembaruan': 'Jadwal dari database PPD.',
          'start_at': event['start_at'],
          'end_at': event['end_at'],
          'division_id': event['division_id'],
        };
      }).toList();

      if (!mounted) return;

      setState(() {
        daftarKegiatan = data;
        sedangMemuatJadwal = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        sedangMemuatJadwal = false;
        errorJadwal = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  // Mengambil daftar prestasi dari Laravel API
  Future<void> muatPrestasi() async {
    setState(() {
      sedangMemuatPrestasi = true;
      errorPrestasi = null;
    });

    try {
      final hasil = await ApiService.getAchievements(widget.token);

      final List<Map<String, dynamic>> data = hasil.map((item) {
        final prestasi = Map<String, dynamic>.from(item);

        final division = prestasi['division'];
        final tanggal = DateTime.parse(prestasi['achievement_date'].toString());

        return {
          'id': prestasi['id'],
          'nama': prestasi['title'] ?? '-',
          'divisi': division is Map ? division['name'] ?? '-' : '-',
          'tanggal':
              '${tanggal.day} ${namaBulan(tanggal.month)} ${tanggal.year}',
          'keterangan': prestasi['description'] ?? '-',
          'ikon': Icons.emoji_events,
          'division_id': prestasi['division_id'],
          'user_id': prestasi['user_id'],
          'pemilik': prestasi['user'] is Map
              ? prestasi['user']['name'] ?? '-'
              : '-',
          'status': prestasi['status'] ?? '-',
          'proof': prestasi['proof'],
          'achievement_date': prestasi['achievement_date'],
        };
      }).toList();

      if (!mounted) return;

      setState(() {
        daftarPrestasi = data;
        sedangMemuatPrestasi = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        sedangMemuatPrestasi = false;
        errorPrestasi = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  String namaBulan(int bulan) {
    const daftarBulan = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];

    return daftarBulan[bulan - 1];
  }

  String formatWaktu(DateTime waktu) {
    return '${waktu.hour.toString().padLeft(2, '0')}:'
        '${waktu.minute.toString().padLeft(2, '0')}';
  }

  Future<void> simpanKeApi(Map<String, dynamic> data, {int? eventId}) async {
    if (eventId == null) {
      await ApiService.createEvent(
        token: widget.token,
        title: data['nama'],
        description: data['deskripsi'],
        location: data['lokasi'],
        startAt: data['start_at'],
        endAt: data['end_at'],
        divisionId: data['division_id'],
      );
    } else {
      await ApiService.updateEvent(
        token: widget.token,
        eventId: eventId,
        title: data['nama'],
        description: data['deskripsi'],
        location: data['lokasi'],
        startAt: data['start_at'],
        endAt: data['end_at'],
        divisionId: data['division_id'],
      );
    }

    await muatJadwal();
  }

  Future<void> hapusJadwal(int id) async {
    final role = widget.user['role']?.toString();

    final kegiatan = daftarKegiatan.firstWhere(
      (item) => int.tryParse(item['id'].toString()) == id,
      orElse: () => <String, dynamic>{},
    );

    final divisiPengguna = int.tryParse(widget.user['division_id'].toString());
    final divisiKegiatan = int.tryParse(kegiatan['division_id'].toString());

    final bolehHapus =
        role == 'admin' ||
        (role == 'pengurus' &&
            divisiPengguna != null &&
            divisiPengguna == divisiKegiatan);

    if (!bolehHapus) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kamu tidak memiliki akses menghapus kegiatan ini.'),
        ),
      );
      return;
    }

    try {
      await ApiService.deleteEvent(token: widget.token, eventId: id);

      await muatJadwal();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kegiatan berhasil dihapus.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menghapus kegiatan: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void bukaEditJadwal(Map<String, dynamic> kegiatan) {
    final role = widget.user['role']?.toString();
    final divisiPengguna = int.tryParse(widget.user['division_id'].toString());
    final divisiKegiatan = int.tryParse(kegiatan['division_id'].toString());

    final bolehEdit =
        role == 'admin' ||
        (role == 'pengurus' &&
            divisiPengguna != null &&
            divisiPengguna == divisiKegiatan);

    if (!bolehEdit) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kamu tidak memiliki akses mengedit kegiatan ini.'),
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => KelolaJadwalPage(
          kegiatanAwal: kegiatan,
          saatSimpan: (data) async {
            await simpanKeApi(data, eventId: kegiatan['id']);
          },
        ),
      ),
    );
  }

  // Menyimpan perubahan prestasi ke Laravel API
  Future<void> simpanPerubahanPrestasi(
    int id,
    Map<String, dynamic> data,
  ) async {
    try {
      await ApiService.updateAchievement(
        token: widget.token,
        achievementId: id,
        title: data['nama'],
        description: data['keterangan'],
        achievementDate: data['achievement_date'],
        proofFile: data['proof_file'] as XFile?,
      );

      await muatPrestasi();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Prestasi berhasil diperbarui.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memperbarui prestasi: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Menghapus prestasi dari Laravel API
  Future<void> hapusPrestasi(int id) async {
    final role = widget.user['role']?.toString();

    final prestasi = daftarPrestasi.firstWhere(
      (item) => int.tryParse(item['id'].toString()) == id,
      orElse: () => <String, dynamic>{},
    );

    final divisiPengguna = int.tryParse(widget.user['division_id'].toString());

    final divisiPrestasi = int.tryParse(prestasi['division_id'].toString());

    final bolehHapus =
        role == 'admin' ||
        (role == 'pengurus' &&
            divisiPengguna != null &&
            divisiPengguna == divisiPrestasi);

    if (!bolehHapus) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kamu tidak memiliki akses menghapus prestasi ini.'),
        ),
      );
      return;
    }

    try {
      await ApiService.deleteAchievement(
        token: widget.token,
        achievementId: id,
      );

      await muatPrestasi();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Prestasi berhasil dihapus.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menghapus prestasi: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Membuka halaman edit prestasi
  void bukaEditPrestasi(Map<String, dynamic> prestasi) {
    final id = int.tryParse(prestasi['id'].toString());

    if (id == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('ID prestasi tidak valid.')));
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EditPrestasiPage(
          prestasi: prestasi,
          saatSimpan: (data) async {
            await simpanPerubahanPrestasi(id, data);
          },
        ),
      ),
    );
  }

  // Membuka halaman detail prestasi
  void bukaDetailPrestasi(Map<String, dynamic> prestasi) {
    final id = int.tryParse(prestasi['id'].toString());

    if (id == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('ID prestasi tidak valid.')));
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            DetailPrestasiPage(token: widget.token, achievementId: id),
      ),
    );
  }

  // Menyimpan prestasi ke Laravel API
  Future<void> tambahPrestasi(Map<String, dynamic> prestasi) async {
    try {
      await ApiService.createAchievement(
        token: widget.token,
        userId: prestasi['user_id'],
        title: prestasi['nama'],
        description: prestasi['keterangan'],
        achievementDate: prestasi['achievement_date'],
        proofFile: prestasi['proof_file'] as XFile?,
      );

      await muatPrestasi();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Prestasi berhasil disimpan.')),
      );
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> halaman = [
      BerandaPage(
        daftarKegiatan: daftarKegiatan,
        saatKegiatanDitekan: bukaDetail,
      ),
      JadwalPage(
        daftarKegiatan: daftarKegiatan,
        saatKegiatanDitekan: bukaDetail,
        saatKelolaDitekan: bukaKelolaJadwal,
        saatEditDitekan: bukaEditJadwal,
        saatHapusDitekan: hapusJadwal,
        bolehKelola:
            widget.user['role'] == 'admin' || widget.user['role'] == 'pengurus',
      ),
      PrestasiPage(
        daftarPrestasi: daftarPrestasi,
        saatTambahDitekan: bukaTambahPrestasi,
        saatEditDitekan: bukaEditPrestasi,
        saatHapusDitekan: hapusPrestasi,
        saatDetailDitekan: bukaDetailPrestasi,
        bolehKelola:
            widget.user['role'] == 'admin' || widget.user['role'] == 'pengurus',
      ),
      ProfilPage(user: widget.user, token: widget.token),
    ];

    return Scaffold(
      body: halaman[halamanAktif],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: halamanAktif,
        onTap: (index) {
          setState(() {
            halamanAktif = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: warnaUtama,
        unselectedItemColor: Colors.grey,
        selectedFontSize: 11,
        unselectedFontSize: 10,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Beranda',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_month_outlined),
            activeIcon: Icon(Icons.calendar_month),
            label: 'Jadwal',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.emoji_events_outlined),
            activeIcon: Icon(Icons.emoji_events),
            label: 'Prestasi',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }

  void bukaDetail(Map<String, dynamic> kegiatan) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DetailKegiatanPage(kegiatan: kegiatan),
      ),
    );
  }

  void bukaKelolaJadwal() {
    final role = widget.user['role']?.toString();

    if (role != 'admin' && role != 'pengurus') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kamu tidak memiliki akses menambahkan kegiatan.'),
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => KelolaJadwalPage(
          saatSimpan: (kegiatan) async {
            await simpanKeApi(kegiatan);
          },
        ),
      ),
    );
  }

  void bukaTambahPrestasi() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            TambahPrestasiPage(token: widget.token, saatSimpan: tambahPrestasi),
      ),
    );
  }
}

// ======================================================
// HEADER APLIKASI
// ======================================================

PreferredSizeWidget headerPPD(String judul, {bool tampilNotifikasi = false}) {
  return AppBar(
    backgroundColor: Colors.white,
    elevation: 0,
    titleSpacing: 16,
    title: Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: warnaUtama,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(
            Icons.account_balance,
            color: Colors.white,
            size: 20,
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            judul,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Color(0xFF25213A),
            ),
          ),
        ),
      ],
    ),
    actions: tampilNotifikasi
        ? [
            IconButton(
              onPressed: () {},
              icon: const Icon(
                Icons.notifications_none,
                color: Color(0xFF25213A),
              ),
            ),
          ]
        : null,
  );
}

// ======================================================
// HALAMAN 1: BERANDA
// ======================================================

class BerandaPage extends StatefulWidget {
  final List<Map<String, dynamic>> daftarKegiatan;
  final Function(Map<String, dynamic>) saatKegiatanDitekan;

  const BerandaPage({
    super.key,
    required this.daftarKegiatan,
    required this.saatKegiatanDitekan,
  });

  @override
  State<BerandaPage> createState() => _BerandaPageState();
}

class _BerandaPageState extends State<BerandaPage> {
  String divisiTerpilih = 'Semua Divisi';

  @override
  Widget build(BuildContext context) {
    // Filter kegiatan berdasarkan divisi yang dipilih.
    final kegiatanTersaring = divisiTerpilih == 'Semua Divisi'
        ? widget.daftarKegiatan
        : widget.daftarKegiatan.where((kegiatan) {
            return (kegiatan['divisi'] ?? '').toString().trim().toLowerCase() ==
                divisiTerpilih.trim().toLowerCase();
          }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8F7FC),
      appBar: headerPPD('Jadwal Dinas PPD', tampilNotifikasi: true),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Banner sambutan
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFF0ECFC), Color(0xFFE4DDFC)],
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Selamat datang,',
                          style: TextStyle(
                            fontSize: 14,
                            color: Color(0xFF38304F),
                          ),
                        ),
                        const SizedBox(height: 3),
                        const Text(
                          'Anggota PPD!',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF4930A5),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Lihat informasi kegiatan dan jadwal dinas kamu.',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade700,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.calendar_month,
                    size: 65,
                    color: Color(0xFF7661C7),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              'Pilih Divisi',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 12),

            // Empat kartu divisi
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 2.5,
              children: [
                KartuDivisi(
                  nama: 'Protokoler',
                  ikon: Icons.mic,
                  terpilih: divisiTerpilih == 'Protokoler',
                  saatDitekan: () {
                    setState(() {
                      divisiTerpilih = 'Protokoler';
                    });
                  },
                ),
                KartuDivisi(
                  nama: 'Ambassador',
                  ikon: Icons.star,
                  terpilih: divisiTerpilih == 'Ambassador',
                  saatDitekan: () {
                    setState(() {
                      divisiTerpilih = 'Ambassador';
                    });
                  },
                ),
                KartuDivisi(
                  nama: 'Paduan Suara',
                  ikon: Icons.music_note,
                  terpilih: divisiTerpilih == 'Paduan Suara',
                  saatDitekan: () {
                    setState(() {
                      divisiTerpilih = 'Paduan Suara';
                    });
                  },
                ),
                KartuDivisi(
                  nama: 'Seni Budaya',
                  ikon: Icons.theater_comedy,
                  terpilih: divisiTerpilih == 'Seni Budaya',
                  saatDitekan: () {
                    setState(() {
                      divisiTerpilih = 'Seni Budaya';
                    });
                  },
                ),
              ],
            ),

            // Tombol untuk menghapus filter
            if (divisiTerpilih != 'Semua Divisi')
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () {
                    setState(() {
                      divisiTerpilih = 'Semua Divisi';
                    });
                  },
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text(
                    'Tampilkan Semua Divisi',
                    style: TextStyle(fontSize: 11),
                  ),
                  style: TextButton.styleFrom(foregroundColor: warnaUtama),
                ),
              ),

            const SizedBox(height: 10),

            // Judul daftar kegiatan
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    divisiTerpilih == 'Semua Divisi'
                        ? 'Jadwal Kegiatan Terbaru'
                        : 'Kegiatan $divisiTerpilih',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    // Navigasi ke menu Jadwal melalui BottomNavigationBar.
                  },
                  child: const Text(
                    'Lihat Semua >',
                    style: TextStyle(fontSize: 11, color: Color(0xFF4930A5)),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 5),

            if (kegiatanTersaring.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    widget.daftarKegiatan.isEmpty
                        ? 'Belum ada jadwal kegiatan.'
                        : 'Belum ada kegiatan untuk divisi $divisiTerpilih.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ),
              ),

            ...kegiatanTersaring
                .take(3)
                .map(
                  (kegiatan) => KartuJadwal(
                    kegiatan: kegiatan,
                    saatDitekan: () {
                      widget.saatKegiatanDitekan(kegiatan);
                    },
                    bolehKelola: false,
                    saatEdit: () {},
                    saatHapus: () {},
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

// ======================================================
// KARTU DIVISI
// ======================================================

class KartuDivisi extends StatelessWidget {
  final String nama;
  final IconData ikon;
  final bool terpilih;
  final VoidCallback saatDitekan;

  const KartuDivisi({
    super.key,
    required this.nama,
    required this.ikon,
    this.terpilih = false,
    required this.saatDitekan,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: saatDitekan,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        decoration: BoxDecoration(
          color: terpilih ? warnaUtama : warnaMuda,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: terpilih ? warnaUtama : Colors.transparent),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(ikon, color: terpilih ? Colors.white : warnaUtama, size: 21),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                nama,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: terpilih ? Colors.white : const Color(0xFF34265F),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ======================================================
// KARTU JADWAL KEGIATAN
// ======================================================

class KartuJadwal extends StatelessWidget {
  final Map<String, dynamic> kegiatan;
  final VoidCallback saatDitekan;
  final VoidCallback saatEdit;
  final VoidCallback saatHapus;
  final bool bolehKelola;

  const KartuJadwal({
    super.key,
    required this.kegiatan,
    required this.saatDitekan,
    required this.saatEdit,
    required this.saatHapus,
    required this.bolehKelola,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 1,
      margin: const EdgeInsets.only(bottom: 11),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: InkWell(
        onTap: saatDitekan,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: warnaMuda,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  kegiatan['divisi'] ?? '-',
                  style: TextStyle(
                    fontSize: 9,
                    color: warnaUtama,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 7),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      kegiatan['nama'] ?? '-',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Icon(Icons.arrow_circle_right, color: warnaUtama, size: 23),
                ],
              ),
              const SizedBox(height: 7),
              Row(
                children: [
                  const Icon(
                    Icons.calendar_today,
                    size: 12,
                    color: Color(0xFF655A86),
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      '${kegiatan['tanggal']}  •  ${kegiatan['waktu']}',
                      style: const TextStyle(fontSize: 10),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Row(
                children: [
                  const Icon(
                    Icons.location_on,
                    size: 12,
                    color: Color(0xFF655A86),
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      kegiatan['lokasi'] ?? '-',
                      style: const TextStyle(fontSize: 10),
                    ),
                  ),
                ],
              ),

              if (bolehKelola) ...[
                const SizedBox(height: 10),
                const Divider(height: 1),
                const SizedBox(height: 7),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(
                      onPressed: saatEdit,
                      icon: const Icon(Icons.edit, size: 15),
                      label: const Text('Edit'),
                      style: TextButton.styleFrom(foregroundColor: warnaUtama),
                    ),
                    const SizedBox(width: 5),
                    TextButton.icon(
                      onPressed: () async {
                        final konfirmasi = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Hapus Kegiatan'),
                            content: const Text(
                              'Apakah kamu yakin ingin menghapus kegiatan ini?',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () {
                                  Navigator.pop(context, false);
                                },
                                child: const Text('Batal'),
                              ),
                              FilledButton(
                                onPressed: () {
                                  Navigator.pop(context, true);
                                },
                                style: FilledButton.styleFrom(
                                  backgroundColor: Colors.red,
                                ),
                                child: const Text('Hapus'),
                              ),
                            ],
                          ),
                        );

                        if (konfirmasi == true) {
                          saatHapus();
                        }
                      },
                      icon: const Icon(Icons.delete_outline, size: 15),
                      label: const Text('Hapus'),
                      style: TextButton.styleFrom(foregroundColor: Colors.red),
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
}

// ======================================================
// HALAMAN 2: DETAIL KEGIATAN
// ======================================================

class DetailKegiatanPage extends StatelessWidget {
  final Map<String, dynamic> kegiatan;

  const DetailKegiatanPage({super.key, required this.kegiatan});

  @override
  Widget build(BuildContext context) {
    final List anggota = kegiatan['anggota'] as List? ?? [];

    return Scaffold(
      backgroundColor: const Color(0xFFF8F7FC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Detail Kegiatan',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Label divisi
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: warnaMuda,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                kegiatan['divisi'] ?? '-',
                style: TextStyle(
                  color: warnaUtama,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            const SizedBox(height: 10),

            Text(
              kegiatan['nama'] ?? '-',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            Text(
              kegiatan['deskripsi'] ?? '-',
              style: const TextStyle(
                fontSize: 12,
                height: 1.5,
                color: Colors.black87,
              ),
            ),

            const SizedBox(height: 20),

            // Informasi kegiatan
            _judulBagian('Informasi Kegiatan'),

            _informasiBaris(
              Icons.calendar_month,
              'Tanggal',
              kegiatan['tanggal'] ?? '-',
            ),
            _informasiBaris(
              Icons.access_time,
              'Waktu',
              kegiatan['waktu'] ?? '-',
            ),
            _informasiBaris(
              Icons.location_on,
              'Lokasi',
              kegiatan['lokasi'] ?? '-',
            ),

            const SizedBox(height: 15),

            _judulBagian('Anggota yang Dilibatkan'),

            Wrap(
              spacing: 9,
              children: [
                ...anggota
                    .take(3)
                    .map(
                      (nama) => CircleAvatar(
                        radius: 19,
                        backgroundColor: warnaMuda,
                        child: Icon(Icons.person, color: warnaUtama),
                      ),
                    ),
                if (anggota.length > 3)
                  CircleAvatar(
                    radius: 19,
                    backgroundColor: warnaMuda,
                    child: Text(
                      '+${anggota.length - 3}',
                      style: TextStyle(color: warnaUtama, fontSize: 11),
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 8),

            Text(
              anggota.isEmpty
                  ? 'Belum ada anggota yang ditentukan.'
                  : anggota.join(', '),
              style: const TextStyle(fontSize: 11),
            ),

            const SizedBox(height: 20),

            _judulBagian('Deskripsi Kegiatan'),

            Text(
              kegiatan['deskripsi'] ?? '-',
              style: const TextStyle(fontSize: 12, height: 1.6),
            ),

            const SizedBox(height: 20),

            _judulBagian('Informasi Pembaruan'),

            Text(
              kegiatan['pembaruan'] ?? 'Belum ada pembaruan.',
              style: const TextStyle(fontSize: 12, height: 1.5),
            ),

            const SizedBox(height: 25),

            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: warnaUtama,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () => Navigator.pop(context),
                child: const Text('Kembali'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget _judulBagian(String judul) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 11),
    child: Text(
      judul,
      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
    ),
  );
}

Widget _informasiBaris(IconData ikon, String label, String nilai) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 11),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(ikon, size: 17, color: warnaUtama),
        const SizedBox(width: 10),
        SizedBox(
          width: 65,
          child: Text(label, style: const TextStyle(fontSize: 11)),
        ),
        Expanded(
          child: Text(
            nilai,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

// ======================================================
// HALAMAN JADWAL
// ======================================================

class JadwalPage extends StatelessWidget {
  final List<Map<String, dynamic>> daftarKegiatan;
  final Function(Map<String, dynamic>) saatKegiatanDitekan;
  final VoidCallback saatKelolaDitekan;
  final Function(Map<String, dynamic>) saatEditDitekan;
  final Function(int) saatHapusDitekan;
  final bool bolehKelola;

  const JadwalPage({
    super.key,
    required this.daftarKegiatan,
    required this.saatKegiatanDitekan,
    required this.saatKelolaDitekan,
    required this.saatEditDitekan,
    required this.saatHapusDitekan,
    required this.bolehKelola,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F7FC),
      appBar: headerPPD('Jadwal Kegiatan'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Daftar Jadwal',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                if (bolehKelola)
                  FilledButton.icon(
                    onPressed: saatKelolaDitekan,
                    style: FilledButton.styleFrom(backgroundColor: warnaUtama),
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Kelola', style: TextStyle(fontSize: 11)),
                  ),
              ],
            ),
            const SizedBox(height: 15),
            ...daftarKegiatan.map(
              (kegiatan) => KartuJadwal(
                kegiatan: kegiatan,
                saatDitekan: () {
                  saatKegiatanDitekan(kegiatan);
                },
                bolehKelola: bolehKelola,
                saatEdit: () {
                  saatEditDitekan(kegiatan);
                },
                saatHapus: () {
                  saatHapusDitekan(int.parse(kegiatan['id'].toString()));
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ======================================================
// HALAMAN 3: KELOLA JADWAL
// ======================================================

class KelolaJadwalPage extends StatefulWidget {
  final Function(Map<String, dynamic>) saatSimpan;
  final Map<String, dynamic>? kegiatanAwal;

  const KelolaJadwalPage({
    super.key,
    required this.saatSimpan,
    this.kegiatanAwal,
  });

  @override
  State<KelolaJadwalPage> createState() => _KelolaJadwalPageState();
}

class _KelolaJadwalPageState extends State<KelolaJadwalPage> {
  DateTime? tanggalDipilih;
  TimeOfDay? waktuMulai;
  TimeOfDay? waktuSelesai;

  bool sedangMenyimpan = false;

  final formKey = GlobalKey<FormState>();

  final namaController = TextEditingController();
  final lokasiController = TextEditingController();
  final deskripsiController = TextEditingController();

  String divisiTerpilih = 'Protokoler';
  String tanggalTerpilih = 'Pilih tanggal';
  String waktuTerpilih = 'Pilih waktu';
  String anggotaTerpilih = 'Pilih anggota';

  @override
  void initState() {
    super.initState();

    final kegiatan = widget.kegiatanAwal;

    if (kegiatan != null) {
      namaController.text = kegiatan['nama'] ?? '';
      lokasiController.text = kegiatan['lokasi'] ?? '';
      deskripsiController.text = kegiatan['deskripsi'] ?? '';

      divisiTerpilih = kegiatan['divisi'] ?? 'Protokoler';

      final mulai = DateTime.parse(kegiatan['start_at']).toLocal();
      final selesai = DateTime.parse(kegiatan['end_at']).toLocal();

      tanggalDipilih = mulai;
      waktuMulai = TimeOfDay.fromDateTime(mulai);
      waktuSelesai = TimeOfDay.fromDateTime(selesai);

      tanggalTerpilih = '${mulai.day} ${_namaBulan(mulai.month)} ${mulai.year}';

      _perbaruiLabelWaktu();
    }
  }

  void _perbaruiLabelWaktu() {
    if (waktuMulai == null || waktuSelesai == null) {
      waktuTerpilih = 'Pilih waktu';
      return;
    }

    String formatJam(TimeOfDay waktu) {
      return '${waktu.hour.toString().padLeft(2, '0')}:'
          '${waktu.minute.toString().padLeft(2, '0')}';
    }

    waktuTerpilih =
        '${formatJam(waktuMulai!)} - '
        '${formatJam(waktuSelesai!)} WIB';
  }

  Future<void> pilihTanggal() async {
    final tanggal = await showDatePicker(
      context: context,
      initialDate: tanggalDipilih ?? DateTime.now(),
      firstDate: DateTime(2025),
      lastDate: DateTime(2035),
    );

    if (tanggal != null) {
      setState(() {
        tanggalDipilih = tanggal;

        tanggalTerpilih =
            '${tanggal.day} ${_namaBulan(tanggal.month)} ${tanggal.year}';
      });
    }
  }

  Future<void> pilihWaktuMulai() async {
    final waktu = await showTimePicker(
      context: context,
      initialTime: waktuMulai ?? const TimeOfDay(hour: 8, minute: 0),
    );

    if (waktu != null) {
      setState(() {
        waktuMulai = waktu;
        _perbaruiLabelWaktu();
      });
    }
  }

  Future<void> pilihWaktuSelesai() async {
    final waktu = await showTimePicker(
      context: context,
      initialTime: waktuSelesai ?? const TimeOfDay(hour: 10, minute: 0),
    );

    if (waktu != null) {
      setState(() {
        waktuSelesai = waktu;
        _perbaruiLabelWaktu();
      });
    }
  }

  String _namaBulan(int bulan) {
    const namaBulan = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return namaBulan[bulan - 1];
  }

  Future<void> simpanJadwal() async {
    if (!formKey.currentState!.validate()) return;

    if (tanggalDipilih == null || waktuMulai == null || waktuSelesai == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Tanggal, waktu mulai, dan waktu selesai harus dipilih.',
          ),
        ),
      );
      return;
    }

    final tanggal = tanggalDipilih!;

    final mulai = DateTime(
      tanggal.year,
      tanggal.month,
      tanggal.day,
      waktuMulai!.hour,
      waktuMulai!.minute,
    );

    final selesai = DateTime(
      tanggal.year,
      tanggal.month,
      tanggal.day,
      waktuSelesai!.hour,
      waktuSelesai!.minute,
    );

    if (!selesai.isAfter(mulai)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Waktu selesai harus setelah waktu mulai.'),
        ),
      );
      return;
    }

    setState(() {
      sedangMenyimpan = true;
    });

    try {
      final kegiatan = {
        'nama': namaController.text.trim(),
        'divisi': divisiTerpilih,
        'division_id': daftarDivisi.indexOf(divisiTerpilih) + 1,
        'tanggal': tanggalTerpilih,
        'waktu': waktuTerpilih,
        'start_at': mulai.toUtc().toIso8601String(),
        'end_at': selesai.toUtc().toIso8601String(),
        'lokasi': lokasiController.text.trim(),
        'deskripsi': deskripsiController.text.trim(),
        'anggota': anggotaTerpilih == 'Pilih anggota'
            ? <String>[]
            : <String>[anggotaTerpilih],
        'pembaruan': 'Jadwal kegiatan diperbarui.',
      };

      await widget.saatSimpan(kegiatan);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.kegiatanAwal == null
                ? 'Jadwal berhasil ditambahkan.'
                : 'Jadwal berhasil diperbarui.',
          ),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal menyimpan jadwal: ${e.toString().replaceFirst('Exception: ', '')}',
          ),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          sedangMenyimpan = false;
        });
      }
    }
  }

  @override
  void dispose() {
    namaController.dispose();
    lokasiController.dispose();
    deskripsiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F7FC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text(
          'Kelola Jadwal',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 15),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: warnaUtama,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Center(
              child: Text(
                'Pengurus',
                style: TextStyle(color: Colors.white, fontSize: 10),
              ),
            ),
          ),
        ],
      ),
      body: Form(
        key: formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Tambah Kegiatan',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 18),

              _labelForm('Nama Kegiatan'),
              TextFormField(
                controller: namaController,
                decoration: _dekorasiInput('Masukkan nama kegiatan'),
                validator: (value) => value == null || value.isEmpty
                    ? 'Nama kegiatan harus diisi'
                    : null,
              ),

              _labelForm('Pilih Divisi'),
              DropdownButtonFormField<String>(
                value: divisiTerpilih,
                decoration: _dekorasiInput('Pilih divisi'),
                items: daftarDivisi.map((divisi) {
                  return DropdownMenuItem(value: divisi, child: Text(divisi));
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      divisiTerpilih = value;
                    });
                  }
                },
              ),

              _labelForm('Tanggal Kegiatan'),
              _pilihanForm(
                teks: tanggalTerpilih,
                ikon: Icons.calendar_month,
                aksi: pilihTanggal,
              ),

              _labelForm('Waktu Kegiatan'),
              Row(
                children: [
                  Expanded(
                    child: _pilihanForm(
                      teks: waktuMulai == null
                          ? 'Waktu mulai'
                          : '${waktuMulai!.hour.toString().padLeft(2, '0')}:${waktuMulai!.minute.toString().padLeft(2, '0')} WIB',
                      ikon: Icons.access_time,
                      aksi: pilihWaktuMulai,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _pilihanForm(
                      teks: waktuSelesai == null
                          ? 'Waktu selesai'
                          : '${waktuSelesai!.hour.toString().padLeft(2, '0')}:${waktuSelesai!.minute.toString().padLeft(2, '0')} WIB',
                      ikon: Icons.access_time_filled,
                      aksi: pilihWaktuSelesai,
                    ),
                  ),
                ],
              ),

              _labelForm('Lokasi'),
              TextFormField(
                controller: lokasiController,
                decoration: _dekorasiInput(
                  'Masukkan lokasi',
                  ikon: Icons.location_on_outlined,
                ),
                validator: (value) => value == null || value.isEmpty
                    ? 'Lokasi harus diisi'
                    : null,
              ),

              _labelForm('Deskripsi Kegiatan'),
              TextFormField(
                controller: deskripsiController,
                maxLines: 3,
                decoration: _dekorasiInput('Tuliskan informasi kegiatan...'),
              ),

              _labelForm('Anggota yang Dilibatkan'),
              DropdownButtonFormField<String>(
                value: anggotaTerpilih,
                decoration: _dekorasiInput('Pilih anggota'),
                items: const [
                  DropdownMenuItem(
                    value: 'Pilih anggota',
                    child: Text('Pilih anggota'),
                  ),
                  DropdownMenuItem(
                    value: 'Anggota 1',
                    child: Text('Anggota 1'),
                  ),
                  DropdownMenuItem(
                    value: 'Anggota 2',
                    child: Text('Anggota 2'),
                  ),
                  DropdownMenuItem(
                    value: 'Anggota 3',
                    child: Text('Anggota 3'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      anggotaTerpilih = value;
                    });
                  }
                },
              ),

              const SizedBox(height: 25),

              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: simpanJadwal,
                  style: FilledButton.styleFrom(
                    backgroundColor: warnaUtama,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Simpan Jadwal',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _labelForm(String judul) {
  return Padding(
    padding: const EdgeInsets.only(top: 15, bottom: 7),
    child: Text(
      judul,
      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
    ),
  );
}

InputDecoration _dekorasiInput(String hint, {IconData? ikon}) {
  return InputDecoration(
    hintText: hint,
    prefixIcon: ikon == null ? null : Icon(ikon, size: 18),
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(9),
      borderSide: BorderSide(color: Colors.grey.shade300),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(9),
      borderSide: BorderSide(color: Colors.grey.shade300),
    ),
  );
}

Widget _pilihanForm({
  required String teks,
  required IconData ikon,
  required VoidCallback aksi,
}) {
  return InkWell(
    onTap: aksi,
    child: InputDecorator(
      decoration: _dekorasiInput(teks, ikon: ikon),
      child: Row(
        children: [
          Expanded(child: Text(teks, style: const TextStyle(fontSize: 12))),
          const Icon(Icons.arrow_drop_down, size: 20),
        ],
      ),
    ),
  );
}

// ======================================================
// HALAMAN 4: DOKUMENTASI PRESTASI
// ======================================================

class PrestasiPage extends StatelessWidget {
  final List<Map<String, dynamic>> daftarPrestasi;
  final VoidCallback saatTambahDitekan;
  final Function(Map<String, dynamic>) saatEditDitekan;
  final Function(Map<String, dynamic>) saatDetailDitekan;
  final Function(int) saatHapusDitekan;
  final bool bolehKelola;

  const PrestasiPage({
    super.key,
    required this.daftarPrestasi,
    required this.saatTambahDitekan,
    required this.saatEditDitekan,
    required this.saatDetailDitekan,
    required this.saatHapusDitekan,
    required this.bolehKelola,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F7FC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text(
          'Dokumentasi Prestasi',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Daftar prestasi anggota UKM PPD.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 16),

            if (bolehKelola) ...[
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: saatTambahDitekan,
                  style: FilledButton.styleFrom(
                    backgroundColor: warnaUtama,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  icon: const Icon(Icons.add, size: 17),
                  label: const Text('Tambah Prestasi'),
                ),
              ),
              const SizedBox(height: 18),
            ],

            ...daftarPrestasi.map(
              (prestasi) => Card(
                color: Colors.white,
                elevation: 1,
                margin: const EdgeInsets.only(bottom: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    saatDetailDitekan(prestasi);
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Builder(
                          builder: (context) {
                            final proof = prestasi['proof']?.toString();

                            final fotoUrl = proof == null || proof.isEmpty
                                ? null
                                : '${ApiService.baseUrl.replaceFirst('/api', '')}/storage/$proof';

                            return Container(
                              width: double.infinity,
                              height: 125,
                              decoration: BoxDecoration(
                                color: warnaMuda,
                                borderRadius: BorderRadius.circular(9),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: fotoUrl == null
                                  ? Icon(
                                      prestasi['ikon'] ?? Icons.emoji_events,
                                      size: 65,
                                      color: warnaUtama,
                                    )
                                  : Image.network(
                                      fotoUrl,
                                      width: double.infinity,
                                      height: 125,
                                      fit: BoxFit.cover,
                                      errorBuilder:
                                          (context, error, stackTrace) {
                                            return Icon(
                                              Icons.broken_image_outlined,
                                              size: 55,
                                              color: warnaUtama,
                                            );
                                          },
                                      loadingBuilder:
                                          (context, child, loadingProgress) {
                                            if (loadingProgress == null)
                                              return child;

                                            return const Center(
                                              child:
                                                  CircularProgressIndicator(),
                                            );
                                          },
                                    ),
                            );
                          },
                        ),
                        const SizedBox(height: 12),
                        Text(
                          prestasi['nama'] ?? '-',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: warnaMuda,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            prestasi['divisi'] ?? '-',
                            style: TextStyle(
                              fontSize: 10,
                              color: warnaUtama,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: 9),

                        Row(
                          children: [
                            const Icon(
                              Icons.calendar_month,
                              size: 14,
                              color: Colors.grey,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                prestasi['tanggal'] ?? '-',
                                style: const TextStyle(fontSize: 11),
                              ),
                            ),
                            Icon(Icons.arrow_circle_right, color: warnaUtama),
                          ],
                        ),

                        if (bolehKelola) ...[
                          const SizedBox(height: 10),
                          const Divider(height: 1),
                          const SizedBox(height: 5),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton.icon(
                                onPressed: () {
                                  saatEditDitekan(prestasi);
                                },
                                icon: const Icon(Icons.edit_outlined, size: 16),
                                label: const Text('Edit'),
                                style: TextButton.styleFrom(
                                  foregroundColor: warnaUtama,
                                ),
                              ),

                              TextButton.icon(
                                onPressed: () async {
                                  final konfirmasi = await showDialog<bool>(
                                    context: context,
                                    builder: (dialogContext) => AlertDialog(
                                      title: const Text('Hapus Prestasi'),
                                      content: Text(
                                        'Apakah kamu yakin ingin menghapus '
                                        '"${prestasi['nama']}"?',
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () {
                                            Navigator.pop(dialogContext, false);
                                          },
                                          child: const Text('Batal'),
                                        ),
                                        FilledButton(
                                          style: FilledButton.styleFrom(
                                            backgroundColor: Colors.red,
                                          ),
                                          onPressed: () {
                                            Navigator.pop(dialogContext, true);
                                          },
                                          child: const Text('Hapus'),
                                        ),
                                      ],
                                    ),
                                  );

                                  if (konfirmasi == true) {
                                    final id = int.tryParse(
                                      prestasi['id'].toString(),
                                    );

                                    if (id != null) {
                                      saatHapusDitekan(id);
                                    }
                                  }
                                },
                                icon: const Icon(
                                  Icons.delete_outline,
                                  size: 16,
                                ),
                                label: const Text('Hapus'),
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.red,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class EditPrestasiPage extends StatefulWidget {
  final Map<String, dynamic> prestasi;
  final Future<void> Function(Map<String, dynamic>) saatSimpan;

  const EditPrestasiPage({
    super.key,
    required this.prestasi,
    required this.saatSimpan,
  });

  @override
  State<EditPrestasiPage> createState() => _EditPrestasiPageState();
}

class _EditPrestasiPageState extends State<EditPrestasiPage> {
  late final TextEditingController namaController;
  late final TextEditingController keteranganController;

  XFile? fotoPrestasi;
  final ImagePicker pemilihFoto = ImagePicker();

  late DateTime tanggal;
  bool sedangMenyimpan = false;

  @override
  void initState() {
    super.initState();

    namaController = TextEditingController(
      text: widget.prestasi['nama']?.toString() ?? '',
    );

    keteranganController = TextEditingController(
      text: widget.prestasi['keterangan']?.toString() ?? '',
    );

    tanggal = DateTime.parse(widget.prestasi['achievement_date'].toString());
  }

  Future<void> pilihFoto() async {
    try {
      final XFile? hasil = await pemilihFoto.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1920,
      );

      if (hasil == null) return;

      final ukuranFile = await hasil.length();

      if (ukuranFile > 5 * 1024 * 1024) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ukuran foto maksimal 5 MB.')),
        );
        return;
      }

      setState(() {
        fotoPrestasi = hasil;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal memilih foto: $e')));
    }
  }

  String formatTanggal(DateTime value) {
    return '${value.day} ${namaBulan(value.month)} ${value.year}';
  }

  String namaBulan(int bulan) {
    const bulanList = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];

    return bulanList[bulan - 1];
  }

  Future<void> pilihTanggal() async {
    final hasil = await showDatePicker(
      context: context,
      initialDate: tanggal,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );

    if (hasil != null) {
      setState(() {
        tanggal = hasil;
      });
    }
  }

  Future<void> simpan() async {
    if (namaController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama prestasi harus diisi.')),
      );
      return;
    }

    setState(() {
      sedangMenyimpan = true;
    });

    try {
      await widget.saatSimpan({
        'nama': namaController.text.trim(),
        'keterangan': keteranganController.text.trim(),
        'achievement_date':
            '${tanggal.year}-${tanggal.month.toString().padLeft(2, '0')}-${tanggal.day.toString().padLeft(2, '0')}',
        'proof_file': fotoPrestasi,
      });

      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan perubahan: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          sedangMenyimpan = false;
        });
      }
    }
  }

  @override
  void dispose() {
    namaController.dispose();
    keteranganController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F7FC),
      appBar: AppBar(
        title: const Text('Edit Prestasi'),
        backgroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _labelForm('Nama Prestasi'),
            TextField(
              controller: namaController,
              decoration: _dekorasiInput('Masukkan nama prestasi'),
            ),

            _labelForm('Divisi'),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                widget.prestasi['divisi']?.toString() ?? '-',
                style: const TextStyle(fontSize: 13),
              ),
            ),

            _labelForm('Foto Dokumentasi'),

            InkWell(
              onTap: pilihFoto,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: double.infinity,
                height: 190,
                decoration: BoxDecoration(
                  color: warnaMuda,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: fotoPrestasi != null
                      ? Image.file(
                          File(fotoPrestasi!.path),
                          width: double.infinity,
                          height: 190,
                          fit: BoxFit.cover,
                        )
                      : (widget.prestasi['proof'] != null &&
                            widget.prestasi['proof'].toString().isNotEmpty)
                      ? Image.network(
                          '${ApiService.baseUrl.replaceFirst('/api', '')}/storage/${widget.prestasi['proof']}',
                          width: double.infinity,
                          height: 190,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return const Center(
                              child: Icon(
                                Icons.broken_image_outlined,
                                size: 45,
                              ),
                            );
                          },
                        )
                      : const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.add_photo_alternate_outlined,
                                size: 45,
                                color: Colors.grey,
                              ),
                              SizedBox(height: 8),
                              Text('Pilih foto dokumentasi'),
                            ],
                          ),
                        ),
                ),
              ),
            ),

            const SizedBox(height: 8),

            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: pilihFoto,
                icon: const Icon(Icons.photo_library_outlined),
                label: Text(
                  fotoPrestasi != null ? 'Ganti Foto' : 'Pilih Foto Baru',
                ),
              ),
            ),

            const SizedBox(height: 12),

            _labelForm('Tanggal Prestasi'),
            _pilihanForm(
              teks: formatTanggal(tanggal),
              ikon: Icons.calendar_month,
              aksi: pilihTanggal,
            ),

            _labelForm('Keterangan'),
            TextField(
              controller: keteranganController,
              maxLines: 3,
              decoration: _dekorasiInput('Masukkan keterangan prestasi'),
            ),

            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: sedangMenyimpan ? null : simpan,
                style: FilledButton.styleFrom(
                  backgroundColor: warnaUtama,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: sedangMenyimpan
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Simpan Perubahan'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ======================================================
// FORM TAMBAH PRESTASI
// ======================================================

class TambahPrestasiPage extends StatefulWidget {
  final String token;
  final Future<void> Function(Map<String, dynamic>) saatSimpan;

  const TambahPrestasiPage({
    super.key,
    required this.token,
    required this.saatSimpan,
  });

  @override
  State<TambahPrestasiPage> createState() => _TambahPrestasiPageState();
}

class _TambahPrestasiPageState extends State<TambahPrestasiPage> {
  final namaController = TextEditingController();
  final keteranganController = TextEditingController();
  XFile? fotoPrestasi;
  final ImagePicker pemilihFoto = ImagePicker();

  List<dynamic> daftarAnggota = [];
  int? anggotaTerpilih;
  DateTime? tanggal;
  bool sedangMemuatAnggota = true;
  bool sedangMenyimpan = false;
  String? errorAnggota;

  @override
  void initState() {
    super.initState();
    muatAnggota();
  }

  Future<void> pilihFoto() async {
    try {
      final XFile? hasil = await pemilihFoto.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1920,
      );

      if (hasil == null) return;

      final ukuranFile = await hasil.length();

      if (ukuranFile > 5 * 1024 * 1024) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ukuran foto maksimal 5 MB.')),
        );
        return;
      }

      setState(() {
        fotoPrestasi = hasil;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal memilih foto: $e')));
    }
  }

  Future<void> muatAnggota() async {
    try {
      final hasil = await ApiService.getAchievementMembers(widget.token);

      if (!mounted) return;

      setState(() {
        daftarAnggota = hasil;
        sedangMemuatAnggota = false;
        errorAnggota = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        sedangMemuatAnggota = false;
        errorAnggota = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> pilihTanggal() async {
    final hasil = await showDatePicker(
      context: context,
      initialDate: tanggal ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );

    if (hasil != null) {
      setState(() {
        tanggal = hasil;
      });
    }
  }

  String formatTanggal(DateTime tanggal) {
    final bulan = tanggal.month.toString().padLeft(2, '0');
    final hari = tanggal.day.toString().padLeft(2, '0');

    return '${tanggal.year}-$bulan-$hari';
  }

  String tampilanTanggal(DateTime tanggal) {
    const bulanList = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];

    return '${tanggal.day} ${bulanList[tanggal.month - 1]} ${tanggal.year}';
  }

  Future<void> simpanPrestasi() async {
    if (namaController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama prestasi harus diisi.')),
      );
      return;
    }

    if (anggotaTerpilih == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih anggota terlebih dahulu.')),
      );
      return;
    }

    if (tanggal == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tanggal prestasi harus diisi.')),
      );
      return;
    }

    setState(() {
      sedangMenyimpan = true;
    });

    try {
      await widget.saatSimpan({
        'user_id': anggotaTerpilih,
        'nama': namaController.text.trim(),
        'keterangan': keteranganController.text.trim(),
        'achievement_date': formatTanggal(tanggal!),
        'proof_file': fotoPrestasi,
      });

      if (!mounted) return;

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) {
        setState(() {
          sedangMenyimpan = false;
        });
      }
    }
  }

  @override
  void dispose() {
    namaController.dispose();
    keteranganController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F7FC),
      appBar: AppBar(
        title: const Text('Tambah Prestasi'),
        backgroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _labelForm('Nama Prestasi'),
            TextField(
              controller: namaController,
              decoration: _dekorasiInput('Masukkan nama prestasi'),
            ),

            _labelForm('Anggota Pemilik Prestasi'),
            if (sedangMemuatAnggota)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(15),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (errorAnggota != null)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    errorAnggota!,
                    style: const TextStyle(color: Colors.red),
                  ),
                  TextButton(
                    onPressed: muatAnggota,
                    child: const Text('Coba Lagi'),
                  ),
                ],
              )
            else if (daftarAnggota.isEmpty)
              const Text(
                'Belum ada anggota yang dapat dipilih.',
                style: TextStyle(color: Colors.red),
              )
            else
              DropdownButtonFormField<int>(
                value: anggotaTerpilih,
                isExpanded: true,
                decoration: _dekorasiInput('Pilih anggota'),
                items: daftarAnggota.map((item) {
                  final anggota = Map<String, dynamic>.from(item);
                  final division = anggota['division'];

                  final namaDivisi = division is Map
                      ? division['name']?.toString() ?? '-'
                      : '-';

                  return DropdownMenuItem<int>(
                    value: int.parse(anggota['id'].toString()),
                    child: Text(
                      '${anggota['name']} - $namaDivisi',
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }).toList(),
                onChanged: sedangMenyimpan
                    ? null
                    : (value) {
                        setState(() {
                          anggotaTerpilih = value;
                        });
                      },
              ),

            _labelForm('Tanggal Prestasi'),
            _pilihanForm(
              teks: tanggal == null
                  ? 'Pilih tanggal'
                  : tampilanTanggal(tanggal!),
              ikon: Icons.calendar_month,
              aksi: sedangMenyimpan ? () {} : pilihTanggal,
            ),

            _labelForm('Keterangan'),
            TextField(
              controller: keteranganController,
              maxLines: 3,
              decoration: _dekorasiInput('Masukkan keterangan prestasi'),
            ),

            _labelForm('Foto Dokumentasi'),
            InkWell(
              onTap: sedangMenyimpan ? null : pilihFoto,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: fotoPrestasi == null
                    ? const Column(
                        children: [
                          Icon(
                            Icons.cloud_upload_outlined,
                            size: 35,
                            color: Color(0xFF4930A5),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Pilih foto dokumentasi',
                            style: TextStyle(fontSize: 12),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Format JPG, JPEG, PNG, atau WEBP. Maksimal 5 MB.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 10, color: Colors.grey),
                          ),
                        ],
                      )
                    : Column(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.file(
                              File(fotoPrestasi!.path),
                              width: double.infinity,
                              height: 190,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.photo,
                                color: Color(0xFF4930A5),
                                size: 18,
                              ),
                              const SizedBox(width: 6),
                              const Text(
                                'Foto berhasil dipilih',
                                style: TextStyle(fontSize: 11),
                              ),
                              IconButton(
                                onPressed: sedangMenyimpan
                                    ? null
                                    : () {
                                        setState(() {
                                          fotoPrestasi = null;
                                        });
                                      },
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.red,
                                ),
                                tooltip: 'Hapus foto',
                              ),
                            ],
                          ),
                        ],
                      ),
              ),
            ),

            const SizedBox(height: 22),

            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed:
                    sedangMenyimpan ||
                        sedangMemuatAnggota ||
                        daftarAnggota.isEmpty
                    ? null
                    : simpanPrestasi,
                style: FilledButton.styleFrom(
                  backgroundColor: warnaUtama,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: sedangMenyimpan
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Simpan Prestasi'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ======================================================
// HALAMAN PROFIL
// ======================================================

class ProfilPage extends StatefulWidget {
  final Map<String, dynamic> user;
  final String token;

  const ProfilPage({super.key, required this.user, required this.token});

  @override
  State<ProfilPage> createState() => _ProfilPageState();
}

class _ProfilPageState extends State<ProfilPage> {
  late Map<String, dynamic> dataUser;
  bool sedangMenyimpan = false;

  @override
  void initState() {
    super.initState();
    dataUser = Map<String, dynamic>.from(widget.user);

    muatProfilTerbaru();
  }

  Future<void> muatProfilTerbaru() async {
    try {
      final hasil = await ApiService.getProfile(widget.token);

      if (!mounted) return;

      setState(() {
        dataUser = Map<String, dynamic>.from(hasil);
      });
    } catch (e) {
      debugPrint('Gagal memuat profil terbaru: $e');
    }
  }

  Future<void> editProfil() async {
    final namaController = TextEditingController(
      text: dataUser['name']?.toString() ?? '',
    );
    final emailController = TextEditingController(
      text: dataUser['email']?.toString() ?? '',
    );
    final teleponController = TextEditingController(
      text: dataUser['phone']?.toString() ?? '',
    );
    final tempatLahirController = TextEditingController(
      text: dataUser['birth_place']?.toString() ?? '',
    );
    final tanggalLahirController = TextEditingController(
      text: dataUser['birth_date']?.toString().split('T').first ?? '',
    );
    final alamatController = TextEditingController(
      text: dataUser['address']?.toString() ?? '',
    );
    final kotaController = TextEditingController(
      text: dataUser['city']?.toString() ?? '',
    );
    final provinsiController = TextEditingController(
      text: dataUser['province']?.toString() ?? '',
    );

    String? jenisKelamin = dataUser['gender']?.toString();
    XFile? fotoProfil;

    final imagePicker = ImagePicker();

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (contextDialog, setDialogState) {
            return AlertDialog(
              title: const Text('Edit Informasi Profil'),
              content: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Foto profil
                      Center(
                        child: Column(
                          children: [
                            CircleAvatar(
                              radius: 42,
                              backgroundColor: warnaMuda,
                              backgroundImage: fotoProfil != null
                                  ? FileImage(File(fotoProfil!.path))
                                  : null,
                              child: fotoProfil == null
                                  ? Icon(
                                      Icons.person,
                                      size: 42,
                                      color: warnaUtama,
                                    )
                                  : null,
                            ),
                            TextButton.icon(
                              onPressed: () async {
                                final foto = await imagePicker.pickImage(
                                  source: ImageSource.gallery,
                                  imageQuality: 80,
                                  maxWidth: 1000,
                                );

                                if (foto != null) {
                                  setDialogState(() {
                                    fotoProfil = foto;
                                  });
                                }
                              },
                              icon: const Icon(Icons.camera_alt_outlined),
                              label: const Text('Pilih Foto Profil'),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Nama
                      TextField(
                        controller: namaController,
                        decoration: const InputDecoration(
                          labelText: 'Nama Lengkap',
                          prefixIcon: Icon(Icons.person_outline),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Email
                      TextField(
                        controller: emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          prefixIcon: Icon(Icons.email_outlined),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Nomor telepon
                      TextField(
                        controller: teleponController,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Nomor WhatsApp',
                          prefixIcon: Icon(Icons.phone_outlined),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Tempat lahir
                      TextField(
                        controller: tempatLahirController,
                        decoration: const InputDecoration(
                          labelText: 'Tempat Lahir',
                          prefixIcon: Icon(Icons.location_city_outlined),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Tanggal lahir
                      TextField(
                        controller: tanggalLahirController,
                        readOnly: true,
                        decoration: const InputDecoration(
                          labelText: 'Tanggal Lahir',
                          hintText: 'Pilih tanggal lahir',
                          prefixIcon: Icon(Icons.calendar_today_outlined),
                          border: OutlineInputBorder(),
                        ),
                        onTap: () async {
                          final tanggal = await showDatePicker(
                            context: contextDialog,
                            initialDate:
                                DateTime.tryParse(
                                  tanggalLahirController.text,
                                ) ??
                                DateTime(2000),
                            firstDate: DateTime(1940),
                            lastDate: DateTime.now(),
                          );

                          if (tanggal != null) {
                            setDialogState(() {
                              tanggalLahirController.text =
                                  '${tanggal.year.toString().padLeft(4, '0')}-'
                                  '${tanggal.month.toString().padLeft(2, '0')}-'
                                  '${tanggal.day.toString().padLeft(2, '0')}';
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 14),

                      // Jenis kelamin
                      DropdownButtonFormField<String>(
                        value: jenisKelamin,
                        decoration: const InputDecoration(
                          labelText: 'Jenis Kelamin',
                          prefixIcon: Icon(Icons.people_outline),
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Laki-laki',
                            child: Text('Laki-laki'),
                          ),
                          DropdownMenuItem(
                            value: 'Perempuan',
                            child: Text('Perempuan'),
                          ),
                        ],
                        onChanged: (value) {
                          setDialogState(() {
                            jenisKelamin = value;
                          });
                        },
                      ),
                      const SizedBox(height: 14),

                      // Alamat
                      TextField(
                        controller: alamatController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Alamat Lengkap',
                          prefixIcon: Icon(Icons.home_outlined),
                          border: OutlineInputBorder(),
                          alignLabelWithHint: true,
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Kota / Kabupaten
                      TextField(
                        controller: kotaController,
                        decoration: const InputDecoration(
                          labelText: 'Kota / Kabupaten',
                          prefixIcon: Icon(Icons.location_city),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Provinsi
                      TextField(
                        controller: provinsiController,
                        decoration: const InputDecoration(
                          labelText: 'Provinsi',
                          prefixIcon: Icon(Icons.map_outlined),
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: sedangMenyimpan
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  onPressed: sedangMenyimpan
                      ? null
                      : () async {
                          final nama = namaController.text.trim();
                          final email = emailController.text.trim();

                          if (nama.isEmpty || email.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Nama dan email wajib diisi.'),
                              ),
                            );
                            return;
                          }

                          if (!email.contains('@') || !email.contains('.')) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Format email tidak valid.'),
                              ),
                            );
                            return;
                          }

                          setState(() {
                            sedangMenyimpan = true;
                          });

                          try {
                            final hasil = await ApiService.updateProfile(
                              token: widget.token,
                              name: nama,
                              email: email,
                              phone: teleponController.text.trim(),
                              birthPlace: tempatLahirController.text.trim(),
                              birthDate: tanggalLahirController.text.trim(),
                              gender: jenisKelamin,
                              address: alamatController.text.trim(),
                              city: kotaController.text.trim(),
                              province: provinsiController.text.trim(),
                              profilePhoto: fotoProfil,
                            );

                            if (!mounted) return;

                            setState(() {
                              dataUser = Map<String, dynamic>.from(hasil);
                            });

                            Navigator.pop(dialogContext);

                            ScaffoldMessenger.of(this.context).showSnackBar(
                              const SnackBar(
                                content: Text('Profil berhasil diperbarui.'),
                                backgroundColor: Colors.green,
                              ),
                            );
                          } catch (e) {
                            if (!mounted) return;

                            ScaffoldMessenger.of(this.context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  e.toString().replaceFirst('Exception: ', ''),
                                ),
                                backgroundColor: Colors.red,
                              ),
                            );
                          } finally {
                            if (mounted) {
                              setState(() {
                                sedangMenyimpan = false;
                              });
                            }
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: warnaUtama,
                    foregroundColor: Colors.white,
                  ),
                  child: sedangMenyimpan
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );

    namaController.dispose();
    emailController.dispose();
    teleponController.dispose();
    tempatLahirController.dispose();
    tanggalLahirController.dispose();
    alamatController.dispose();
    kotaController.dispose();
    provinsiController.dispose();
  }

  Future<void> prosesLogout(BuildContext context) async {
    try {
      await ApiService.logout(widget.token);
    } catch (e) {
      // Sesi lokal tetap dihapus jika server tidak dapat dihubungi.
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');

    if (!context.mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final nama = dataUser['name']?.toString() ?? 'Nama belum tersedia';
    final email = dataUser['email']?.toString() ?? '-';
    final telepon = dataUser['phone']?.toString() ?? '';
    final tempatLahir = dataUser['birth_place']?.toString() ?? '';
    final tanggalLahir =
        dataUser['birth_date']?.toString().split('T').first ?? '';
    final jenisKelamin = dataUser['gender']?.toString() ?? '';
    final alamat = dataUser['address']?.toString() ?? '';
    final kota = dataUser['city']?.toString() ?? '';
    final provinsi = dataUser['province']?.toString() ?? '';

    final divisi = dataUser['division'] is Map
        ? dataUser['division']['name']?.toString() ?? 'Belum diatur'
        : 'Belum diatur';

    final role = dataUser['role']?.toString() ?? 'anggota';

    return Scaffold(
      backgroundColor: const Color(0xFFF8F7FC),
      appBar: headerPPD('Profil Pengguna'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 25),
            CircleAvatar(
              radius: 45,
              backgroundColor: warnaMuda,
              backgroundImage:
                  dataUser['profile_photo_url'] != null &&
                      dataUser['profile_photo_url'].toString().isNotEmpty
                  ? NetworkImage(
                      '${ApiService.baseUrl.replaceFirst('/api', '')}'
                      '${dataUser['profile_photo_url']}',
                    )
                  : null,
              child:
                  dataUser['profile_photo_url'] == null ||
                      dataUser['profile_photo_url'].toString().isEmpty
                  ? Icon(Icons.person, size: 48, color: warnaUtama)
                  : null,
            ),
            const SizedBox(height: 14),
            Text(
              nama,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 5),
            Text(
              divisi,
              style: const TextStyle(color: Colors.grey, fontSize: 12),
            ),
            const SizedBox(height: 20),

            // Tombol Edit Profil
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: editProfil,
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Edit Profil'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: warnaUtama,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 25),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  const Text(
                    'Informasi Pengguna',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 20),

                  _itemProfil(
                    ikon: Icons.person_outline,
                    label: 'Nama Lengkap',
                    nilai: nama,
                  ),
                  const Divider(height: 25),

                  _itemProfil(
                    ikon: Icons.email_outlined,
                    label: 'Email',
                    nilai: email,
                  ),
                  const Divider(height: 25),

                  _itemProfil(
                    ikon: Icons.phone_outlined,
                    label: 'Nomor WhatsApp',
                    nilai: telepon.isEmpty ? 'Belum diisi' : telepon,
                  ),
                  const Divider(height: 25),

                  _itemProfil(
                    ikon: Icons.location_city_outlined,
                    label: 'Tempat Lahir',
                    nilai: tempatLahir.isEmpty ? 'Belum diisi' : tempatLahir,
                  ),
                  const Divider(height: 25),

                  _itemProfil(
                    ikon: Icons.calendar_today_outlined,
                    label: 'Tanggal Lahir',
                    nilai: tanggalLahir.isEmpty ? 'Belum diisi' : tanggalLahir,
                  ),
                  const Divider(height: 25),

                  _itemProfil(
                    ikon: Icons.people_outline,
                    label: 'Jenis Kelamin',
                    nilai: jenisKelamin.isEmpty ? 'Belum diisi' : jenisKelamin,
                  ),
                  const Divider(height: 25),

                  _itemProfil(
                    ikon: Icons.home_outlined,
                    label: 'Alamat Lengkap',
                    nilai: alamat.isEmpty ? 'Belum diisi' : alamat,
                  ),
                  const Divider(height: 25),

                  _itemProfil(
                    ikon: Icons.location_city,
                    label: 'Kota / Kabupaten',
                    nilai: kota.isEmpty ? 'Belum diisi' : kota,
                  ),
                  const Divider(height: 25),

                  _itemProfil(
                    ikon: Icons.map_outlined,
                    label: 'Provinsi',
                    nilai: provinsi.isEmpty ? 'Belum diisi' : provinsi,
                  ),
                  const Divider(height: 25),

                  _itemProfil(
                    ikon: Icons.groups_outlined,
                    label: 'Divisi',
                    nilai: divisi,
                  ),
                  const Divider(height: 25),

                  _itemProfil(
                    ikon: Icons.admin_panel_settings_outlined,
                    label: 'Peran',
                    nilai: role,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 25),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => prosesLogout(context),
                icon: const Icon(Icons.logout),
                label: const Text('Keluar'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  side: const BorderSide(color: Colors.red),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget _itemProfil({
  required IconData ikon,
  required String label,
  required String nilai,
}) {
  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(ikon, color: warnaUtama, size: 22),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 11, color: Colors.grey),
            ),
            const SizedBox(height: 5),
            Text(
              nilai,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    ],
  );
}

// ======================================================
// HALAMAN LOGIN
// ======================================================

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool sembunyikanPassword = true;
  bool sedangLogin = false;

  Future<void> prosesLogin() async {
    final email = emailController.text.trim();
    final password = passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Email dan password harus diisi.')),
      );
      return;
    }

    setState(() {
      sedangLogin = true;
    });

    try {
      final hasil = await ApiService.login(email: email, password: password);

      final token = hasil['token']?.toString();
      final dataUser = hasil['user'];

      if (token == null || dataUser is! Map) {
        throw Exception('Respons login dari server tidak lengkap.');
      }

      final user = Map<String, dynamic>.from(dataUser);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', token);

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => MainPage(user: user, token: token),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      String pesan = e.toString().replaceFirst('Exception: ', '');

      if (pesan.toLowerCase().contains('unauthorized') ||
          pesan.toLowerCase().contains('invalid')) {
        pesan = 'Email atau password tidak sesuai.';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(pesan), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) {
        setState(() {
          sedangLogin = false;
        });
      }
    }
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F7FC),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(25),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 35),
                Center(
                  child: Container(
                    width: 85,
                    height: 85,
                    decoration: BoxDecoration(
                      color: warnaUtama,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: const Icon(
                      Icons.account_balance,
                      color: Colors.white,
                      size: 48,
                    ),
                  ),
                ),
                const SizedBox(height: 25),
                const Text(
                  'Jadwal Dinas PPD',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF34265F),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Silakan masuk untuk melanjutkan',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: Colors.grey),
                ),
                const SizedBox(height: 35),
                const Text(
                  'Email',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: _dekorasiInput(
                    'Masukkan email',
                    ikon: Icons.email_outlined,
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Password',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: passwordController,
                  obscureText: sembunyikanPassword,
                  decoration:
                      _dekorasiInput(
                        'Masukkan password',
                        ikon: Icons.lock_outline,
                      ).copyWith(
                        suffixIcon: IconButton(
                          icon: Icon(
                            sembunyikanPassword
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),
                          onPressed: () {
                            setState(() {
                              sembunyikanPassword = !sembunyikanPassword;
                            });
                          },
                        ),
                      ),
                ),
                const SizedBox(height: 28),
                SizedBox(
                  height: 48,
                  child: FilledButton(
                    onPressed: sedangLogin ? null : prosesLogin,
                    style: FilledButton.styleFrom(
                      backgroundColor: warnaUtama,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: sedangLogin
                        ? const SizedBox(
                            width: 21,
                            height: 21,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Text(
                            'Masuk',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 15),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Belum memiliki akun?',
                      style: TextStyle(fontSize: 12),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const RegisterPage(),
                          ),
                        );
                      },
                      child: Text(
                        'Daftar',
                        style: TextStyle(
                          color: warnaUtama,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 25),
                const Text(
                  'Aplikasi Jadwal Dinas PPD',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ======================================================
// HALAMAN REGISTER
// ======================================================

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final namaController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final konfirmasiController = TextEditingController();

  final formKey = GlobalKey<FormState>();

  List<dynamic> daftarDivisiAPI = [];
  int? divisiTerpilih;

  bool sembunyikanPassword = true;
  bool sembunyikanKonfirmasi = true;
  bool sedangMemuatDivisi = true;
  bool sedangDaftar = false;

  String? errorDivisi;

  @override
  void initState() {
    super.initState();
    ambilDaftarDivisi();
  }

  Future<void> ambilDaftarDivisi() async {
    try {
      final hasil = await ApiService.getDivisions();

      if (!mounted) return;

      setState(() {
        daftarDivisiAPI = hasil;
        sedangMemuatDivisi = false;

        if (daftarDivisiAPI.isNotEmpty) {
          divisiTerpilih = int.parse(daftarDivisiAPI.first['id'].toString());
        }
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        sedangMemuatDivisi = false;
        errorDivisi = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> daftarAkun() async {
    if (!formKey.currentState!.validate()) return;

    if (divisiTerpilih == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Silakan pilih divisi terlebih dahulu.')),
      );
      return;
    }

    setState(() {
      sedangDaftar = true;
    });

    try {
      await ApiService.register(
        name: namaController.text.trim(),
        email: emailController.text.trim(),
        divisionId: divisiTerpilih!,
        password: passwordController.text,
        passwordConfirmation: konfirmasiController.text,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pendaftaran berhasil! Silakan masuk.'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      final pesan = e.toString().replaceFirst('Exception: ', '');

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(pesan), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) {
        setState(() {
          sedangDaftar = false;
        });
      }
    }
  }

  @override
  void dispose() {
    namaController.dispose();
    emailController.dispose();
    passwordController.dispose();
    konfirmasiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F7FC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Daftar Akun',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Form(
            key: formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 12),
                Center(
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: warnaMuda,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Icon(
                      Icons.person_add_alt_1,
                      size: 38,
                      color: warnaUtama,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Buat Akun PPD',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF34265F),
                  ),
                ),
                const SizedBox(height: 7),
                const Text(
                  'Lengkapi data berikut untuk mendaftar.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 27),

                // Nama lengkap
                _labelRegister('Nama Lengkap'),
                TextFormField(
                  controller: namaController,
                  decoration: _dekorasiInput(
                    'Masukkan nama lengkap',
                    ikon: Icons.person_outline,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Nama lengkap harus diisi';
                    }
                    return null;
                  },
                ),

                // Email
                _labelRegister('Email'),
                TextFormField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: _dekorasiInput(
                    'Masukkan email aktif',
                    ikon: Icons.email_outlined,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Email harus diisi';
                    }

                    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                        .hasMatch(value.trim())) {
                      return 'Format email tidak valid';
                    }

                    return null;
                  },
                ),

                // Divisi dari Laravel
                _labelRegister('Divisi'),
                if (sedangMemuatDivisi)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 15),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (daftarDivisiAPI.isEmpty)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        errorDivisi ?? 'Daftar divisi tidak tersedia.',
                        style: const TextStyle(color: Colors.red, fontSize: 12),
                      ),
                      TextButton.icon(
                        onPressed: ambilDaftarDivisi,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Coba lagi'),
                      ),
                    ],
                  )
                else
                  DropdownButtonFormField<int>(
                    value: divisiTerpilih,
                    isExpanded: true,
                    decoration: _dekorasiInput(
                      'Pilih divisi',
                      ikon: Icons.groups_outlined,
                    ),
                    items: daftarDivisiAPI.map((item) {
                      return DropdownMenuItem<int>(
                        value: int.parse(item['id'].toString()),
                        child: Text(item['name'].toString()),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        divisiTerpilih = value;
                      });
                    },
                    validator: (value) {
                      if (value == null) {
                        return 'Divisi harus dipilih';
                      }
                      return null;
                    },
                  ),

                // Password
                _labelRegister('Password'),
                TextFormField(
                  controller: passwordController,
                  obscureText: sembunyikanPassword,
                  decoration:
                      _dekorasiInput(
                        'Minimal 6 karakter',
                        ikon: Icons.lock_outline,
                      ).copyWith(
                        suffixIcon: IconButton(
                          onPressed: () {
                            setState(() {
                              sembunyikanPassword = !sembunyikanPassword;
                            });
                          },
                          icon: Icon(
                            sembunyikanPassword
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),
                        ),
                      ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Password harus diisi';
                    }

                    if (value.length < 6) {
                      return 'Password minimal 6 karakter';
                    }

                    return null;
                  },
                ),

                // Konfirmasi password
                _labelRegister('Konfirmasi Password'),
                TextFormField(
                  controller: konfirmasiController,
                  obscureText: sembunyikanKonfirmasi,
                  decoration:
                      _dekorasiInput(
                        'Masukkan ulang password',
                        ikon: Icons.lock_outline,
                      ).copyWith(
                        suffixIcon: IconButton(
                          onPressed: () {
                            setState(() {
                              sembunyikanKonfirmasi = !sembunyikanKonfirmasi;
                            });
                          },
                          icon: Icon(
                            sembunyikanKonfirmasi
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),
                        ),
                      ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Konfirmasi password harus diisi';
                    }

                    if (value != passwordController.text) {
                      return 'Password tidak sama';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 27),

                SizedBox(
                  height: 48,
                  child: FilledButton(
                    onPressed:
                        sedangDaftar ||
                            sedangMemuatDivisi ||
                            daftarDivisiAPI.isEmpty
                        ? null
                        : daftarAkun,
                    style: FilledButton.styleFrom(
                      backgroundColor: warnaUtama,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: sedangDaftar
                        ? const SizedBox(
                            width: 21,
                            height: 21,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Text(
                            'Daftar Sekarang',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                  ),
                ),

                const SizedBox(height: 12),

                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    'Sudah memiliki akun? Masuk',
                    style: TextStyle(color: warnaUtama, fontSize: 12),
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

Widget _labelRegister(String judul) {
  return Padding(
    padding: const EdgeInsets.only(top: 15, bottom: 7),
    child: Text(
      judul,
      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
    ),
  );
}

class DetailPrestasiPage extends StatefulWidget {
  final String token;
  final int achievementId;

  const DetailPrestasiPage({
    super.key,
    required this.token,
    required this.achievementId,
  });

  @override
  State<DetailPrestasiPage> createState() => _DetailPrestasiPageState();
}

class _DetailPrestasiPageState extends State<DetailPrestasiPage> {
  Map<String, dynamic>? prestasi;
  bool sedangMemuat = true;
  String? pesanError;

  @override
  void initState() {
    super.initState();
    muatDetailPrestasi();
  }

  Future<void> muatDetailPrestasi() async {
    try {
      final hasil = await ApiService.getAchievement(
        widget.token,
        widget.achievementId,
      );

      if (!mounted) return;

      setState(() {
        prestasi = hasil;
        sedangMemuat = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        pesanError = e.toString();
        sedangMemuat = false;
      });
    }
  }

  String formatTanggal(dynamic tanggal) {
    if (tanggal == null) return '-';

    try {
      final date = DateTime.parse(tanggal.toString());

      const bulan = [
        'Januari',
        'Februari',
        'Maret',
        'April',
        'Mei',
        'Juni',
        'Juli',
        'Agustus',
        'September',
        'Oktober',
        'November',
        'Desember',
      ];

      return '${date.day} ${bulan[date.month - 1]} ${date.year}';
    } catch (_) {
      return tanggal.toString();
    }
  }

  Widget informasiDetail(String label, String nilai, IconData ikon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 17),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: warnaMuda,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(ikon, color: warnaUtama, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
                const SizedBox(height: 4),
                Text(
                  nilai.isEmpty ? '-' : nilai,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F7FC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text(
          'Detail Prestasi',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ),
      body: sedangMemuat
          ? const Center(child: CircularProgressIndicator())
          : pesanError != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size: 45,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Gagal memuat detail prestasi',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      pesanError!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12),
                    ),
                    const SizedBox(height: 15),
                    FilledButton(
                      onPressed: () {
                        setState(() {
                          sedangMemuat = true;
                          pesanError = null;
                        });
                        muatDetailPrestasi();
                      },
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            )
          : prestasi == null
          ? const Center(child: Text('Data prestasi tidak ditemukan.'))
          : _buildKonten(),
    );
  }

  Widget _buildKonten() {
    final data = prestasi!;
    final pemilik = data['user'];
    final divisi = data['division'];

    final namaPemilik = pemilik is Map
        ? (pemilik['name'] ?? '-').toString()
        : '-';

    final namaDivisi = divisi is Map ? (divisi['name'] ?? '-').toString() : '-';

    final status = (data['status'] ?? '-').toString();

    final proof = data['proof']?.toString();

    final fotoUrl = proof == null || proof.isEmpty
        ? null
        : '${ApiService.baseUrl.replaceFirst('/api', '')}/storage/$proof';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: warnaMuda,
              borderRadius: BorderRadius.circular(14),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                if (fotoUrl != null)
                  Image.network(
                    fotoUrl,
                    width: double.infinity,
                    height: 230,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      return SizedBox(
                        height: 180,
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.broken_image_outlined,
                                size: 50,
                                color: warnaUtama,
                              ),
                              const SizedBox(height: 8),
                              const Text('Foto gagal dimuat'),
                            ],
                          ),
                        ),
                      );
                    },
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;

                      return const SizedBox(
                        height: 180,
                        child: Center(child: CircularProgressIndicator()),
                      );
                    },
                  )
                else
                  SizedBox(
                    height: 180,
                    child: Center(
                      child: Icon(
                        Icons.emoji_events,
                        color: warnaUtama,
                        size: 65,
                      ),
                    ),
                  ),

                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 15),
                  child: Text(
                    'DOKUMENTASI PRESTASI',
                    style: TextStyle(
                      fontSize: 11,
                      letterSpacing: 1,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          Card(
            color: Colors.white,
            elevation: 1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Informasi Prestasi',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 20),

                  informasiDetail(
                    'Nama Prestasi',
                    (data['title'] ?? '-').toString(),
                    Icons.emoji_events_outlined,
                  ),

                  informasiDetail(
                    'Nama Anggota',
                    namaPemilik,
                    Icons.person_outline,
                  ),

                  informasiDetail('Divisi', namaDivisi, Icons.groups_outlined),

                  informasiDetail(
                    'Tanggal Prestasi',
                    formatTanggal(data['achievement_date']),
                    Icons.calendar_month_outlined,
                  ),

                  informasiDetail(
                    'Keterangan',
                    (data['description'] ?? '-').toString(),
                    Icons.description_outlined,
                  ),

                  informasiDetail(
                    'Status',
                    status.toUpperCase(),
                    Icons.verified_outlined,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back),
              label: const Text('Kembali ke Daftar Prestasi'),
              style: OutlinedButton.styleFrom(
                foregroundColor: warnaUtama,
                padding: const EdgeInsets.symmetric(vertical: 13),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
