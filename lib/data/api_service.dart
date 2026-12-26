import 'dart:convert';
import 'package:http/http.dart' as http;

class WeatherApiService {
  static const String baseUrl = 'http://127.0.0.1:8000';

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

  static Future<String> predictWeather(Map<String, dynamic> features) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/predict/'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(features),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['ramalan'] ?? 'Tidak diketahui';
      }
      return 'Gagal mendapatkan prediksi.';
    } catch (e) {
      return 'Tidak dapat terhubung ke server. Pastikan backend berjalan.';
    }
  }
}
