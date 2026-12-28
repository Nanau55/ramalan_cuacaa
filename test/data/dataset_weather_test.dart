import 'package:flutter_test/flutter_test.dart';
import 'package:ramalan_cuacaa/data/dataset_weather.dart';
import 'package:ramalan_cuacaa/models/weather_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'loads dataset dates, hourly conditions, and next-day predictions',
    () async {
      final data = await DatasetWeatherData.load();

      expect(data.firstDate, DateTime(2026, 6, 1));
      expect(
        data.hourAt(data.firstDate, 15)?.condition,
        WeatherConditionType.cloudy,
      );
      expect(data.dailyByDate['2026-06-01']?.tomorrowCondition, 'Hujan Lebat');

      final slots = data.threeHourlyFor(data.lastDate);
      expect(slots.map((forecast) => forecast.time).toList(), [
        '00:00',
        '03:00',
        '06:00',
        '09:00',
        '12:00',
        '15:00',
        '18:00',
        '21:00',
      ]);
      expect(
        slots[data.closestThreeHourIndex(DateTime(2026, 12, 27, 15))].time,
        '15:00',
      );
      expect(
        slots[data.closestThreeHourIndex(DateTime(2026, 12, 27, 14, 22))].time,
        '15:00',
      );
    },
  );
}
