import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  late List<Map<String, dynamic>> daftarPrestasi;

  bool sedangMemuatJadwal = true;
  String? errorJadwal;

  @override
  void initState() {
    super.initState();

    daftarPrestasi = List.from(dataAwalPrestasi);

    muatJadwal();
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
    final hasil = eventId == null
        ? await ApiService.createEvent(
            token: widget.token,
            title: data['nama'],
            description: data['deskripsi'],
            location: data['lokasi'],
            startAt: data['start_at'],
            endAt: data['end_at'],
            divisionId: data['division_id'],
          )
        : await ApiService.updateEvent(
            token: widget.token,
            eventId: eventId,
            title: data['nama'],
            description: data['deskripsi'],
            location: data['lokasi'],
            startAt: data['start_at'],
            endAt: data['end_at'],
            divisionId: data['division_id'],
          );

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

  void tambahPrestasi(Map<String, dynamic> prestasi) {
    setState(() {
      daftarPrestasi.insert(0, prestasi);
    });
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
        builder: (context) => TambahPrestasiPage(
          saatSimpan: (prestasi) {
            tambahPrestasi(prestasi);
          },
        ),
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

class BerandaPage extends StatelessWidget {
  final List<Map<String, dynamic>> daftarKegiatan;
  final Function(Map<String, dynamic>) saatKegiatanDitekan;

  const BerandaPage({
    super.key,
    required this.daftarKegiatan,
    required this.saatKegiatanDitekan,
  });

  @override
  Widget build(BuildContext context) {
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
              children: const [
                KartuDivisi(nama: 'Protokoler', ikon: Icons.mic),
                KartuDivisi(nama: 'Ambassador', ikon: Icons.star),
                KartuDivisi(nama: 'Paduan Suara', ikon: Icons.music_note),
                KartuDivisi(nama: 'Seni Budaya', ikon: Icons.theater_comedy),
              ],
            ),

            const SizedBox(height: 22),

            // Judul daftar kegiatan
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Jadwal Kegiatan Terbaru',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                TextButton(
                  onPressed: () {
                    // Navigasi ke menu Jadwal dikerjakan
                    // melalui BottomNavigationBar.
                  },
                  child: const Text(
                    'Lihat Semua >',
                    style: TextStyle(fontSize: 11, color: Color(0xFF4930A5)),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 5),

            if (daftarKegiatan.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('Belum ada jadwal kegiatan.'),
                ),
              ),

            ...daftarKegiatan
                .take(3)
                .map(
                  (kegiatan) => KartuJadwal(
                    kegiatan: kegiatan,
                    saatDitekan: () {
                      saatKegiatanDitekan(kegiatan);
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

  const KartuDivisi({super.key, required this.nama, required this.ikon});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: warnaMuda,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(ikon, color: warnaUtama, size: 21),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              nama,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Color(0xFF34265F),
              ),
            ),
          ),
        ],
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
  final bool bolehKelola;

  const PrestasiPage({
    super.key,
    required this.daftarPrestasi,
    required this.saatTambahDitekan,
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
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: double.infinity,
                        height: 125,
                        decoration: BoxDecoration(
                          color: warnaMuda,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Icon(
                          prestasi['ikon'] ?? Icons.emoji_events,
                          size: 65,
                          color: warnaUtama,
                        ),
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
                    ],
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

// ======================================================
// FORM TAMBAH PRESTASI
// ======================================================

class TambahPrestasiPage extends StatefulWidget {
  final Function(Map<String, dynamic>) saatSimpan;

  const TambahPrestasiPage({super.key, required this.saatSimpan});

  @override
  State<TambahPrestasiPage> createState() => _TambahPrestasiPageState();
}

class _TambahPrestasiPageState extends State<TambahPrestasiPage> {
  final namaController = TextEditingController();
  final keteranganController = TextEditingController();

  String divisi = 'Protokoler';
  String tanggal = 'Pilih tanggal';

  Future<void> pilihTanggal() async {
    final hasil = await showDatePicker(
      context: context,
      initialDate: DateTime(2026, 12, 5),
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );

    if (hasil != null) {
      setState(() {
        tanggal =
            '${hasil.day} ${_namaBulanPrestasi(hasil.month)} ${hasil.year}';
      });
    }
  }

  String _namaBulanPrestasi(int bulan) {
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

            _labelForm('Divisi'),
            DropdownButtonFormField<String>(
              value: divisi,
              decoration: _dekorasiInput('Pilih divisi'),
              items: daftarDivisi.map((item) {
                return DropdownMenuItem(value: item, child: Text(item));
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    divisi = value;
                  });
                }
              },
            ),

            _labelForm('Tanggal Prestasi'),
            _pilihanForm(
              teks: tanggal,
              ikon: Icons.calendar_month,
              aksi: pilihTanggal,
            ),

            _labelForm('Keterangan'),
            TextField(
              controller: keteranganController,
              maxLines: 3,
              decoration: _dekorasiInput('Masukkan keterangan prestasi'),
            ),

            _labelForm('Foto Dokumentasi'),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.cloud_upload_outlined,
                    size: 35,
                    color: Color(0xFF4930A5),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Unggah foto atau berkas dokumentasi',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Fitur unggah berkas akan diintegrasikan berikutnya.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 9, color: Colors.grey),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),

            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  if (namaController.text.trim().isEmpty ||
                      tanggal == 'Pilih tanggal') {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Nama dan tanggal prestasi harus diisi.'),
                      ),
                    );
                    return;
                  }

                  widget.saatSimpan({
                    'nama': namaController.text,
                    'divisi': divisi,
                    'tanggal': tanggal,
                    'keterangan': keteranganController.text,
                    'ikon': Icons.emoji_events,
                  });

                  Navigator.pop(context);
                },
                style: FilledButton.styleFrom(
                  backgroundColor: warnaUtama,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: const Text('Simpan Prestasi'),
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

class ProfilPage extends StatelessWidget {
  final Map<String, dynamic> user;
  final String token;

  const ProfilPage({super.key, required this.user, required this.token});

  Future<void> prosesLogout(BuildContext context) async {
    try {
      await ApiService.logout(token);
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
    final nama = user['name']?.toString() ?? 'Nama belum tersedia';
    final email = user['email']?.toString() ?? '-';
    final divisi = user['division'] is Map
        ? user['division']['name']?.toString() ?? 'Belum diatur'
        : 'Belum diatur';
    final role = user['role']?.toString() ?? 'anggota';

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
              child: Icon(Icons.person, size: 48, color: warnaUtama),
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
            const SizedBox(height: 28),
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
