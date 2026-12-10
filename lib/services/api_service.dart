import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class ApiService {
  static const String baseUrl = 'http://10.0.2.2:8000/api';

  // Header untuk API yang tidak membutuhkan login
  static Map<String, String> get _headers => {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
  };

  // Header untuk API yang membutuhkan token
  static Map<String, String> _authHeaders(String token) => {
    ..._headers,
    'Authorization': 'Bearer $token',
  };

  // Mengambil daftar divisi
  static Future<List<dynamic>> getDivisions() async {
    final response = await http.get(
      Uri.parse('$baseUrl/divisions'),
      headers: _headers,
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return data['divisions'];
    }

    throw Exception(data['message'] ?? 'Gagal mengambil daftar divisi');
  }

  // Register
  static Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required int divisionId,
    required String password,
    required String passwordConfirmation,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/register'),
      headers: _headers,
      body: jsonEncode({
        'name': name,
        'email': email,
        'division_id': divisionId,
        'password': password,
        'password_confirmation': passwordConfirmation,
      }),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 201) {
      return data;
    }

    throw Exception(data['message'] ?? 'Registrasi gagal');
  }

  // Login
  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/login'),
      headers: _headers,
      body: jsonEncode({'email': email, 'password': password}),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return data;
    }

    throw Exception(data['message'] ?? 'Login gagal');
  }

  // Mengambil profil pengguna
  static Future<Map<String, dynamic>> getProfile(String token) async {
    final response = await http.get(
      Uri.parse('$baseUrl/profile'),
      headers: _authHeaders(token),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      final user = Map<String, dynamic>.from(data['user']);
      user['profile_photo_url'] = data['profile_photo_url'];
      return user;
    }

    throw Exception(data['message'] ?? 'Gagal mengambil profil');
  }

  // Memperbarui profil pengguna beserta foto
  static Future<Map<String, dynamic>> updateProfile({
    required String token,
    required String name,
    required String email,
    String? phone,
    String? birthPlace,
    String? birthDate,
    String? gender,
    String? address,
    String? city,
    String? province,
    XFile? profilePhoto,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/profile'),
    );

    request.headers.addAll({
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    });

    // Method spoofing agar Laravel memprosesnya sebagai PUT
    request.fields['_method'] = 'PUT';

    request.fields.addAll({
      'name': name,
      'email': email,
      'phone': phone ?? '',
      'birth_place': birthPlace ?? '',
      'birth_date': birthDate ?? '',
      'gender': gender ?? '',
      'address': address ?? '',
      'city': city ?? '',
      'province': province ?? '',
    });

    // Menambahkan foto jika pengguna memilih foto
    if (profilePhoto != null) {
      request.files.add(
        http.MultipartFile.fromBytes(
          'profile_photo',
          await profilePhoto.readAsBytes(),
          filename: profilePhoto.name,
        ),
      );
    }

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);
    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      final user = Map<String, dynamic>.from(data['user']);
      user['profile_photo_url'] = data['profile_photo_url'];
      return user;
    }

    if (data['errors'] is Map) {
      final errors = data['errors'] as Map;
      final pesan = errors.values
          .expand((item) => item is List ? item : [item])
          .join('\n');

      throw Exception(pesan);
    }

    throw Exception(data['message'] ?? 'Gagal memperbarui profil');
  }

  // Logout
  static Future<void> logout(String token) async {
    final response = await http.post(
      Uri.parse('$baseUrl/logout'),
      headers: _authHeaders(token),
    );

    if (response.statusCode != 200) {
      throw Exception('Logout gagal');
    }
  }

  // =====================================================
  // MANAJEMEN JADWAL DINAS
  // =====================================================

  // Mengambil semua jadwal sesuai hak akses pengguna
  static Future<List<dynamic>> getEvents(String token) async {
    final response = await http.get(
      Uri.parse('$baseUrl/events'),
      headers: _authHeaders(token),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return data['events'];
    }

    throw Exception(data['message'] ?? 'Gagal mengambil jadwal');
  }

  // Mengambil detail jadwal
  static Future<Map<String, dynamic>> getEvent(
    String token,
    int eventId,
  ) async {
    final response = await http.get(
      Uri.parse('$baseUrl/events/$eventId'),
      headers: _authHeaders(token),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return data['event'];
    }

    throw Exception(data['message'] ?? 'Gagal mengambil detail jadwal');
  }

  // Menambahkan jadwal
  static Future<Map<String, dynamic>> createEvent({
    required String token,
    required String title,
    String? description,
    required String location,
    required String startAt,
    required String endAt,
    int? divisionId,
  }) async {
    final body = <String, dynamic>{
      'title': title,
      'description': description,
      'location': location,
      'start_at': startAt,
      'end_at': endAt,
    };

    if (divisionId != null) {
      body['division_id'] = divisionId;
    }

    final response = await http.post(
      Uri.parse('$baseUrl/events'),
      headers: _authHeaders(token),
      body: jsonEncode(body),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 201) {
      return data['event'];
    }

    throw Exception(data['message'] ?? 'Gagal menambahkan jadwal');
  }

  // Memperbarui jadwal
  static Future<Map<String, dynamic>> updateEvent({
    required String token,
    required int eventId,
    required String title,
    String? description,
    required String location,
    required String startAt,
    required String endAt,
    int? divisionId,
  }) async {
    final body = <String, dynamic>{
      'title': title,
      'description': description,
      'location': location,
      'start_at': startAt,
      'end_at': endAt,
    };

    if (divisionId != null) {
      body['division_id'] = divisionId;
    }

    final response = await http.put(
      Uri.parse('$baseUrl/events/$eventId'),
      headers: _authHeaders(token),
      body: jsonEncode(body),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return data['event'];
    }

    throw Exception(data['message'] ?? 'Gagal memperbarui jadwal');
  }

  // Menghapus jadwal
  static Future<void> deleteEvent({
    required String token,
    required int eventId,
  }) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/events/$eventId'),
      headers: _authHeaders(token),
    );

    if (response.statusCode != 200) {
      final data = jsonDecode(response.body);
      throw Exception(data['message'] ?? 'Gagal menghapus jadwal');
    }
  }

  // =====================================================
  // MANAJEMEN PRESTASI
  // =====================================================

  // Mengambil daftar prestasi sesuai hak akses
  static Future<List<dynamic>> getAchievements(String token) async {
    final response = await http.get(
      Uri.parse('$baseUrl/achievements'),
      headers: _authHeaders(token),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return data['achievements'];
    }

    throw Exception(data['message'] ?? 'Gagal mengambil daftar prestasi');
  }

  // Mengambil daftar anggota untuk pemilik prestasi
  static Future<List<dynamic>> getAchievementMembers(String token) async {
    final response = await http.get(
      Uri.parse('$baseUrl/achievement-members'),
      headers: _authHeaders(token),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return data['members'];
    }

    throw Exception(data['message'] ?? 'Gagal mengambil daftar anggota');
  }

  // Mengambil detail prestasi
  static Future<Map<String, dynamic>> getAchievement(
    String token,
    int achievementId,
  ) async {
    final response = await http.get(
      Uri.parse('$baseUrl/achievements/$achievementId'),
      headers: _authHeaders(token),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return data['achievement'];
    }

    throw Exception(data['message'] ?? 'Gagal mengambil detail prestasi');
  }

  // Menambahkan prestasi untuk anggota oleh Admin atau Pengurus
  static Future<Map<String, dynamic>> createAchievement({
    required String token,
    required int userId,
    required String title,
    String? description,
    required String achievementDate,
    XFile? proofFile,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/achievements'),
    );

    request.headers.addAll({
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    });

    request.fields['user_id'] = userId.toString();
    request.fields['title'] = title;
    request.fields['description'] = description ?? '';
    request.fields['achievement_date'] = achievementDate;

    // Tambahkan foto jika pengguna memilih foto
    if (proofFile != null) {
      request.files.add(
        await http.MultipartFile.fromPath('proof', proofFile.path),
      );
    }

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    final data = jsonDecode(response.body);

    if (response.statusCode == 201) {
      return data['achievement'];
    }

    throw Exception(data['message'] ?? 'Gagal menambahkan prestasi');
  }

  // Mengedit prestasi oleh Admin atau Pengurus

  static Future<Map<String, dynamic>> updateAchievement({
    required String token,
    required int achievementId,
    required String title,
    String? description,
    required String achievementDate,
    XFile? proofFile,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/achievements/$achievementId'),
    );

    request.headers.addAll({
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    });

    request.fields['_method'] = 'PUT';
    request.fields['title'] = title;
    request.fields['description'] = description ?? '';
    request.fields['achievement_date'] = achievementDate;

    if (proofFile != null) {
      request.files.add(
        await http.MultipartFile.fromPath('proof', proofFile.path),
      );
    }

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);
    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return data['achievement'];
    }

    throw Exception(data['message'] ?? 'Gagal memperbarui prestasi');
  }

  // Menghapus prestasi oleh Admin atau Pengurus
  static Future<void> deleteAchievement({
    required String token,
    required int achievementId,
  }) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/achievements/$achievementId'),
      headers: _authHeaders(token),
    );

    if (response.statusCode != 200) {
      final data = jsonDecode(response.body);
      throw Exception(data['message'] ?? 'Gagal menghapus prestasi');
    }
  }

  // Pemeriksaan prestasi oleh Admin atau Pengurus
  static Future<Map<String, dynamic>> reviewAchievement({
    required String token,
    required int achievementId,
    required String status,
  }) async {
    final response = await http.put(
      Uri.parse('$baseUrl/achievements/$achievementId/review'),
      headers: _authHeaders(token),
      body: jsonEncode({'status': status}),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return data['achievement'];
    }

    throw Exception(data['message'] ?? 'Gagal memeriksa prestasi');
  }
}
