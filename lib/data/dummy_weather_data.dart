import 'weather_dates.dart';
import '../models/weather_models.dart';

class DummyWeatherData {
  static const summaryHour = HourlyForecast(
    time: '12:00',
    temp: 27.8,
    condition: WeatherConditionType.heavyRain,
  );

  static const expectedRainfallMm = 23.4;
  static const rainWarning =
      'Potensi hujan hingga sore; hindari aktivitas luar setelah 14:00 WIB.';

  static const hourly = [
    HourlyForecast(
      time: '00:00',
      temp: 23.8,
      condition: WeatherConditionType.cloudy,
    ),
    HourlyForecast(
      time: '03:00',
      temp: 23.3,
      condition: WeatherConditionType.cloudy,
    ),
    HourlyForecast(
      time: '06:00',
      temp: 24.2,
      condition: WeatherConditionType.sunny,
    ),
    HourlyForecast(
      time: '09:00',
      temp: 30.0,
      condition: WeatherConditionType.sunny,
    ),
    summaryHour,
    HourlyForecast(
      time: '15:00',
      temp: 27.0,
      condition: WeatherConditionType.storm,
    ),
    HourlyForecast(
      time: '18:00',
      temp: 25.0,
      condition: WeatherConditionType.lightRain,
    ),
    HourlyForecast(
      time: '21:00',
      temp: 24.0,
      condition: WeatherConditionType.cloudy,
    ),
  ];

  static String conditionLabel(WeatherConditionType condition) =>
      switch (condition) {
        WeatherConditionType.heavyRain => 'Hujan Lebat',
        WeatherConditionType.storm => 'Badai petir',
        WeatherConditionType.lightRain => 'Hujan Ringan',
        WeatherConditionType.cloudy => 'Berawan',
        WeatherConditionType.sunny => 'Cerah',
      };

  static int closestHourlyIndex(DateTime time) {
    final currentMinutes = time.hour * 60 + time.minute;
    var closestIndex = 0;
    var shortestDistance = 24 * 60;

    for (final (index, forecast) in hourly.indexed) {
      final parts = forecast.time.split(':');
      final forecastMinutes = int.parse(parts[0]) * 60 + int.parse(parts[1]);
      final difference = (currentMinutes - forecastMinutes).abs();
      final distance = difference <= 12 * 60
          ? difference
          : 24 * 60 - difference;
      if (distance < shortestDistance) {
        closestIndex = index;
        shortestDistance = distance;
      }
    }

    return closestIndex;
  }

  static const _dailyWeather = [
    (
      condition: WeatherConditionType.heavyRain,
      conditionLabel: 'Hujan Lebat',
      minTemp: 23.0,
      maxTemp: 31.0,
      cloudCover: 86,
    ),
    (
      condition: WeatherConditionType.lightRain,
      conditionLabel: 'Hujan Ringan',
      minTemp: 23.4,
      maxTemp: 31.8,
      cloudCover: 72,
    ),
    (
      condition: WeatherConditionType.cloudy,
      conditionLabel: 'Berawan',
      minTemp: 24.1,
      maxTemp: 32.6,
      cloudCover: 54,
    ),
    (
      condition: WeatherConditionType.sunny,
      conditionLabel: 'Cerah',
      minTemp: 24.6,
      maxTemp: 33.4,
      cloudCover: 22,
    ),
    (
      condition: WeatherConditionType.lightRain,
      conditionLabel: 'Hujan Ringan',
      minTemp: 23.5,
      maxTemp: 30.9,
      cloudCover: 64,
    ),
  ];

  static List<DailyForecast> dailyForecasts(DateTime today) => [
    for (final (index, forecast) in _dailyWeather.indexed)
      DailyForecast(
        dayLabel: WeatherDates.formatShortDate(
          DateTime(today.year, today.month, today.day + index + 1),
        ),
        condition: forecast.condition,
        conditionLabel: forecast.conditionLabel,
        minTemp: forecast.minTemp,
        maxTemp: forecast.maxTemp,
        cloudCover: forecast.cloudCover,
      ),
  ];

  static const wetSeasonPoints = [
    MonthlyClimatePoint(month: 'Okt', temp: 26.8, rainfallNormalized: 0.56),
    MonthlyClimatePoint(month: 'Nov', temp: 27.6, rainfallNormalized: 0.72),
    MonthlyClimatePoint(month: 'Des', temp: 26.5, rainfallNormalized: 0.88),
    MonthlyClimatePoint(month: 'Jan', temp: 27.7, rainfallNormalized: 0.80),
    MonthlyClimatePoint(month: 'Feb', temp: 26.9, rainfallNormalized: 0.76),
    MonthlyClimatePoint(month: 'Mar', temp: 28.0, rainfallNormalized: 0.90),
  ];

  static const drySeasonPoints = [
    MonthlyClimatePoint(month: 'Apr', temp: 28.6, rainfallNormalized: 0.42),
    MonthlyClimatePoint(month: 'Mei', temp: 29.0, rainfallNormalized: 0.25),
    MonthlyClimatePoint(month: 'Jun', temp: 28.4, rainfallNormalized: 0.14),
    MonthlyClimatePoint(month: 'Jul', temp: 27.9, rainfallNormalized: 0.08),
    MonthlyClimatePoint(month: 'Agu', temp: 28.7, rainfallNormalized: 0.06),
    MonthlyClimatePoint(month: 'Sep', temp: 29.5, rainfallNormalized: 0.16),
  ];

  static ({double temperature, double rainfallPercent}) climateSummary(
    List<MonthlyClimatePoint> points,
  ) {
    if (points.isEmpty) {
      return (temperature: 0, rainfallPercent: 0);
    }

    final temperature =
        points.fold<double>(0, (sum, point) => sum + point.temp) /
        points.length;
    final rainfall =
        points.fold<double>(0, (sum, point) => sum + point.rainfallNormalized) /
        points.length *
        100;

    return (temperature: temperature, rainfallPercent: rainfall);
  }

  static const _logWeather = [
    (condition: 'Hujan Lebat'),
    (condition: 'Hujan Ringan'),
    (condition: 'Hujan Lebat'),
    (condition: 'Cerah'),
    (condition: 'Hujan Ringan'),
  ];

  static List<WeatherLogEntry> logsFor(DateTime today) => [
    for (final (index, entry) in _logWeather.indexed)
      WeatherLogEntry(
        date: WeatherDates.formatIsoDate(
          DateTime(today.year, today.month, today.day - index),
        ),
        condition: entry.condition,
      ),
  ];

  static const initialMessages = [
    ChatMessage(text: 'Apakah besok aman untuk lari pagi jam 6?', isUser: true),
    ChatMessage(
      text: 'Besok pagi pukul 06:00–07:30 WIB kondisi cukup bersahabat dan sejuk. Hujan lebat baru diprediksi turun menjelang siang.',
      isUser: false,
      tempBadge: '25.4°C',
      rainBadge: 'Pagi 22%',
      windBadge: '9.0 km/h',
    ),
  ];

  static const quickPrompts = [
    'Bawa payung hari ini?',
    'Waktu terbaik jemur?',
    'Tren hujan minggu ini',
  ];
}
