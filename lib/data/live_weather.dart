import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/weather_models.dart';

class LiveHour {
  final DateTime time;
  final double temp;
  final WeatherConditionType condition;
  const LiveHour(this.time, this.temp, this.condition);
}

class LiveDay {
  final DateTime date;
  final double min;
  final double max;
  final WeatherConditionType condition;
  const LiveDay(this.date, this.min, this.max, this.condition);
}

/// Cuaca asli dari Open-Meteo (gratis untuk non-komersial, tanpa API key).
class LiveWeather {
  final double temp;
  final WeatherConditionType condition;
  final double humidity;
  final double rain;
  final double wind;
  final double pressure;
  final List<LiveHour> hours;
  final List<LiveDay> days;

  const LiveWeather({
    required this.temp,
    required this.condition,
    required this.humidity,
    required this.rain,
    required this.wind,
    required this.pressure,
    required this.hours,
    required this.days,
  });

  /// Kode cuaca WMO -> kondisi di aplikasi.
  static WeatherConditionType fromCode(int code) {
    if (code >= 95) return WeatherConditionType.storm;
    if (const [63, 65, 67, 81, 82].contains(code)) {
      return WeatherConditionType.heavyRain;
    }
    if (code >= 51) return WeatherConditionType.lightRain;
    if (code >= 2) return WeatherConditionType.cloudy;
    return WeatherConditionType.sunny;
  }

  static Future<LiveWeather> fetch(double lat, double lon) async {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': '$lat',
      'longitude': '$lon',
      'current':
          'temperature_2m,relative_humidity_2m,precipitation,weather_code,'
          'wind_speed_10m,surface_pressure',
      'hourly': 'temperature_2m,weather_code',
      'daily': 'weather_code,temperature_2m_max,temperature_2m_min',
      'timezone': 'auto',
      'forecast_days': '7',
    });
    final response = await http.get(uri).timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      throw http.ClientException('Gagal (${response.statusCode})', uri);
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final current = json['current'] as Map<String, dynamic>;
    final hourly = json['hourly'] as Map<String, dynamic>;
    final daily = json['daily'] as Map<String, dynamic>;
    double d(Object? v) => (v as num).toDouble();
    WeatherConditionType c(Object? v) => fromCode((v as num).toInt());

    return LiveWeather(
      temp: d(current['temperature_2m']),
      condition: c(current['weather_code']),
      humidity: d(current['relative_humidity_2m']),
      rain: d(current['precipitation']),
      wind: d(current['wind_speed_10m']),
      pressure: d(current['surface_pressure']),
      hours: [
        for (var i = 0; i < (hourly['time'] as List).length; i++)
          LiveHour(
            DateTime.parse(hourly['time'][i] as String),
            d(hourly['temperature_2m'][i]),
            c(hourly['weather_code'][i]),
          ),
      ],
      days: [
        for (var i = 0; i < (daily['time'] as List).length; i++)
          LiveDay(
            DateTime.parse(daily['time'][i] as String),
            d(daily['temperature_2m_min'][i]),
            d(daily['temperature_2m_max'][i]),
            c(daily['weather_code'][i]),
          ),
      ],
    );
  }
}