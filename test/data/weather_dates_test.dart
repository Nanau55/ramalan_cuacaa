import 'package:flutter_test/flutter_test.dart';
import 'package:ramalan_cuacaa/data/dummy_weather_data.dart';
import 'package:ramalan_cuacaa/data/weather_dates.dart';

void main() {
  group('WeatherDates', () {
    test('formats dates in Indonesian and includes the current year', () {
      expect(
        WeatherDates.formatFullDate(DateTime(2026, 12, 26)),
        'Sabtu, 26 Desember 2026',
      );
    });

    test('forecast dates advance across a month and year boundary', () {
      final forecasts = DummyWeatherData.dailyForecasts(DateTime(2026, 12, 31));

      expect(forecasts.first.dayLabel, 'Jumat, 1 Januari');
      expect(forecasts.last.dayLabel, 'Selasa, 5 Januari');
    });

    test('log dates follow the current day', () {
      final logs = DummyWeatherData.logsFor(DateTime(2026, 1, 2));

      expect(logs.first.date, '2026-01-02');
      expect(logs.last.date, '2025-12-29');
    });

    test('selects the nearest hourly forecast, including across midnight', () {
      expect(
        DummyWeatherData.closestHourlyIndex(DateTime(2026, 12, 26, 14, 17)),
        5,
      );
      expect(
        DummyWeatherData.closestHourlyIndex(DateTime(2026, 12, 26, 23, 45)),
        0,
      );
    });
  });
}
