import 'package:flutter_test/flutter_test.dart';
import 'package:ramalan_cuacaa/data/dummy_weather_data.dart';
import 'package:ramalan_cuacaa/data/weather_dates.dart';
import 'package:ramalan_cuacaa/models/weather_models.dart';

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

    test('calculates climate summary from the selected season points', () {
      final wet = DummyWeatherData.climateSummary(
        DummyWeatherData.wetSeasonPoints,
      );
      final dry = DummyWeatherData.climateSummary(
        DummyWeatherData.drySeasonPoints,
      );

      expect(wet.temperature, closeTo(27.25, 0.01));
      expect(wet.rainfallPercent, closeTo(77.0, 0.01));
      expect(dry.temperature, closeTo(28.683333, 0.01));
      expect(dry.rainfallPercent, closeTo(18.5, 0.01));
    });

    test('today prediction matches the assistant summary', () {
      final today = DummyWeatherData.hourly[4];
      final firstDay = DummyWeatherData.dailyForecasts(DateTime(2026, 12, 26))
          .first;

      expect(today.temp, 27.8);
      expect(today.condition, WeatherConditionType.heavyRain);
      expect(firstDay.minTemp, 23.0);
      expect(firstDay.maxTemp, 31.0);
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
