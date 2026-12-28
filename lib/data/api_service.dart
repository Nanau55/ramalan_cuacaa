import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/weather_models.dart';

class WeatherApiService {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000',
  );

  static Future<String> sendChatMessage(String message) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/chatbot/'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'message': message}),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['reply'] ?? 'Tidak ada respons.';
      }
      return 'Gagal mendapatkan respons dari server.';
    } catch (e) {
      return 'Tidak dapat terhubung ke server. Pastikan backend berjalan.';
    }
  }

  static Future<double?> predictTemperature(String tanggal, int jam) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/forecast/'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'tanggal': tanggal, 'jam': jam}),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return (data['ramalan_suhu'] as num).toDouble();
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  static Future<WeatherPrediction?> fetchWeatherPrediction({
    required double latitude,
    required double longitude,
    required DateTime date,
  }) async {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': latitude.toString(),
      'longitude': longitude.toString(),
      'daily':
          'weather_code,temperature_2m_min,temperature_2m_max,'
          'precipitation_probability_max',
      'timezone': 'auto',
      'start_date': _formatDate(date),
      'end_date': _formatDate(date),
    });

    try {
      final response = await http.get(uri).timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return null;

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic> ||
          decoded['daily'] is! Map<String, dynamic>) {
        return null;
      }

      final daily = decoded['daily'] as Map<String, dynamic>;
      final code = _firstDailyValue<int>(daily, 'weather_code');
      final minTemp = _firstDailyValue<num>(daily, 'temperature_2m_min');
      final maxTemp = _firstDailyValue<num>(daily, 'temperature_2m_max');
      final precipitationChance = _firstDailyValue<num>(
        daily,
        'precipitation_probability_max',
      );
      if (code == null ||
          minTemp == null ||
          maxTemp == null ||
          precipitationChance == null) {
        return null;
      }

      final (condition, label) = _conditionFromWeatherCode(code);
      return WeatherPrediction(
        condition: condition,
        conditionLabel: label,
        minTemp: minTemp.toDouble(),
        maxTemp: maxTemp.toDouble(),
        precipitationChance: precipitationChance.round().clamp(0, 100),
      );
    } on http.ClientException {
      return null;
    } on FormatException {
      return null;
    } on TimeoutException {
      return null;
    }
  }

  static T? _firstDailyValue<T>(Map<String, dynamic> daily, String key) {
    final values = daily[key];
    if (values is! List || values.isEmpty) return null;
    final value = values.first;
    return value is T ? value : null;
  }

  static (WeatherConditionType, String) _conditionFromWeatherCode(int code) =>
      switch (code) {
        0 => (WeatherConditionType.sunny, 'Cerah'),
        1 || 2 || 3 || 45 || 48 => (WeatherConditionType.cloudy, 'Berawan'),
        51 ||
        53 ||
        55 ||
        56 ||
        57 ||
        61 ||
        63 ||
        66 ||
        67 ||
        80 ||
        81 => (WeatherConditionType.lightRain, 'Hujan Ringan'),
        65 || 82 => (WeatherConditionType.heavyRain, 'Hujan Lebat'),
        95 || 96 || 99 => (WeatherConditionType.storm, 'Badai Petir'),
        71 ||
        73 ||
        75 ||
        77 ||
        85 ||
        86 => (WeatherConditionType.cloudy, 'Berawan'),
        _ => (WeatherConditionType.cloudy, 'Berawan'),
      };

  static String _formatDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
