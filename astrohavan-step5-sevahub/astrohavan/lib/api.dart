import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Set with: flutter run --dart-define=API_URL=https://api.yourdomain.com
const apiUrl = String.fromEnvironment('API_URL', defaultValue: 'http://10.0.2.2:3000');

/// [code] is also a translation key.
class ApiError implements Exception {
  ApiError(this.code);
  final String code;
}

String? sessionToken;

Future<void> saveToken(String? token) async {
  sessionToken = token;
  final prefs = await SharedPreferences.getInstance();
  if (token == null) {
    await prefs.remove('token');
  } else {
    await prefs.setString('token', token);
  }
}

Future<dynamic> _send(String path,
    [Map<String, Object?>? body, bool put = false]) async {
  final uri = Uri.parse('$apiUrl$path');
  final headers = {
    'Content-Type': 'application/json',
    if (sessionToken != null) 'Authorization': 'Bearer $sessionToken',
  };
  try {
    final request = body == null
        ? http.get(uri, headers: headers)
        : (put ? http.put : http.post)(uri,
            headers: headers, body: jsonEncode(body));
    final res = await request
        .timeout(const Duration(seconds: 20));
    dynamic data;
    try {
      data = jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {
      data = null; // not JSON, for example an Nginx error page
    }
    if (res.statusCode >= 400) {
      // Show the real reason: our own error code, or the HTTP status.
      throw ApiError(data is Map && data['error'] is String
          ? data['error'] as String
          : 'server_${res.statusCode}');
    }
    if (data == null) throw ApiError('server_${res.statusCode}');
    return data;
  } on ApiError {
    rethrow;
  } catch (_) {
    throw ApiError('network');
  }
}

Future<void> requestOtp(String email) => _send('/api/otp/request', {'email': email});

/// Returns null when logged in, or a signup token for a new email.
Future<String?> verifyOtp(String email, String code) async {
  final data = await _send('/api/otp/verify', {'email': email, 'code': code});
  if (data['registered'] == true) {
    await saveToken(data['token'] as String);
    return null;
  }
  return data['signupToken'] as String;
}

Future<void> register(Map<String, Object?> details) async {
  final data = await _send('/api/register', details);
  await saveToken(data['token'] as String);
}

/// Test mode: log in with email and password, no email code.
Future<void> passwordLogin(String email, String password) async {
  final data = await _send(
      '/api/password/login', {'email': email, 'password': password});
  await saveToken(data['token'] as String);
}

/// Test mode: sign up with email and password, no email code.
Future<void> passwordRegister(Map<String, Object?> details) async {
  final data = await _send('/api/password/register', details);
  await saveToken(data['token'] as String);
}

class Expert {
  Expert.fromJson(Map<String, dynamic> json)
      : id = json['id'] as int,
        name = json['name'] as String,
        speciality = json['speciality'] as String,
        experience = json['experience'] as int,
        feePerMinute = json['feePerMinute'] as int;
  final int id;
  final String name;
  final String speciality;
  final int experience;
  final int feePerMinute;
}

Future<List<Expert>> fetchExperts(String topic) async {
  final data = await _send('/api/experts?topic=$topic') as List;
  return [for (final e in data) Expert.fromJson(e as Map<String, dynamic>)];
}

class Me {
  Me.fromJson(Map<String, dynamic> json)
      : name = json['name'] as String,
        email = json['email'] as String,
        isConsultant = json['role'] == 'consultant',
        fee = json['feePerMinute'] as int?,
        status = json['status'] as String?;
  final String name;
  final String email;
  final bool isConsultant;
  final int? fee;
  final String? status;
}

Future<Me> fetchMe() async =>
    Me.fromJson(await _send('/api/me') as Map<String, dynamic>);

Future<void> updateFee(int fee) => _send('/api/me/fee', {'fee': fee}, true);

Future<void> logout() async {
  try {
    await _send('/api/logout', {});
  } on ApiError {
    // The local session is removed even when the server cannot be reached.
  }
  await saveToken(null);
}

class Booking {
  Booking.fromJson(Map<String, dynamic> json)
      : id = json['id'] as int,
        name = json['name'] as String,
        topic = json['topic'] as String,
        startsAt = DateTime.parse(json['startsAt'] as String).toLocal(),
        status = json['status'] as String;
  final int id;
  final String name;
  final String topic;
  final DateTime startsAt;
  final String status;
}

Future<List<Booking>> fetchBookings() async {
  final data = await _send('/api/bookings') as List;
  return [for (final b in data) Booking.fromJson(b as Map<String, dynamic>)];
}

Future<void> createBooking(int expertId, String topic, DateTime startsAt) =>
    _send('/api/bookings', {
      'expertId': expertId,
      'topic': topic,
      'startsAt': startsAt.toUtc().toIso8601String(),
    });

Future<void> answerBooking(int id, bool accept) => _send(
    '/api/bookings/$id', {'status': accept ? 'accepted' : 'declined'}, true);

class Place {
  Place.fromJson(Map<String, dynamic> json)
      : name = json['name'] as String,
        country = json['country'] as String,
        lat = (json['lat'] as num).toDouble(),
        lon = (json['lon'] as num).toDouble();
  final String name;
  final String country;
  final double lat;
  final double lon;
}

Future<List<Place>> searchPlaces(String query) async {
  final data =
      await _send('/api/places?q=${Uri.encodeQueryComponent(query)}') as List;
  return [for (final p in data) Place.fromJson(p as Map<String, dynamic>)];
}

Future<Map<String, dynamic>> fetchKundli(
        String date, String time, Place place) async =>
    await _send('/api/kundli', {
      'date': date,
      'time': time,
      'lat': place.lat,
      'lon': place.lon,
    }) as Map<String, dynamic>;
