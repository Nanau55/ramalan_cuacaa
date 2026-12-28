import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart' as services;

import '../models/weather_models.dart';

class DatasetWeatherData {
  DatasetWeatherData._({
    required this.firstDate,
    required this.lastDate,
    required this.totalRows,
    required this.dailyByDate,
    required this.hourlyByDate,
    required this.wetSeasonPoints,
    required this.drySeasonPoints,
  });

  static DatasetWeatherData? instance;

  final DateTime firstDate;
  final DateTime lastDate;
  final int totalRows;
  final Map<String, DailyAggregate> dailyByDate;
  final Map<String, List<HourlyForecast>> hourlyByDate;
  final List<MonthlyClimatePoint> wetSeasonPoints;
  final List<MonthlyClimatePoint> drySeasonPoints;

  static const List<String> _monthNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  static const List<int> _threeHourSlots = [0, 3, 6, 9, 12, 15, 18, 21];

  static String conditionLabel(WeatherConditionType condition) =>
      switch (condition) {
        WeatherConditionType.sunny => 'Cerah',
        WeatherConditionType.cloudy => 'Berawan',
        WeatherConditionType.lightRain => 'Hujan Ringan',
        WeatherConditionType.heavyRain => 'Hujan Lebat',
        WeatherConditionType.storm => 'Badai Petir',
      };

  static Future<DatasetWeatherData> load() async {
    final raw = await services.rootBundle.loadString(
      'assets/dataset_cuaca.csv',
    );
    final lines = raw
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    final daily = <String, DailyAggregate>{};
    final hourly = <String, List<HourlyForecast>>{};

    for (final line in lines.skip(1)) {
      final parts = line.split(';');
      if (parts.length < 12) continue;

      final date = _parseDate(parts[0]);
      if (date == null) continue;
      final hour = _parseHour(parts[1]);
      final key = _iso(date);

      final aggregate = daily.putIfAbsent(
        key,
        () => DailyAggregate(
          date: date,
          condition: parts[10],
          tomorrowCondition: parts[11],
        ),
      );
      aggregate.add(
        minC: _tenths(parts[2]),
        maxC: _tenths(parts[3]),
        avgC: _tenths(parts[4]),
        humidity: _number(parts[5]),
        rainMm: _tenths(parts[6]),
        windKmh: _tenths(parts[7]),
        pressureHpa: _tenths(parts[8]),
        cloudCover: _number(parts[9]),
      );

      hourly
          .putIfAbsent(key, () => [])
          .add(
            HourlyForecast(
              time: '${hour.toString().padLeft(2, '0')}:00',
              temp: _tenths(parts[4]),
              condition: _condition(parts[10]),
            ),
          );
    }

    final sortedKeys = daily.keys.toList()..sort();
    if (sortedKeys.isEmpty) {
      throw const FormatException('Dataset cuaca tidak memiliki baris valid.');
    }
    final first = daily[sortedKeys.first]!.date;
    final last = daily[sortedKeys.last]!.date;

    final monthly = <int, _MonthlyAccumulator>{};
    for (final aggregate in daily.values) {
      final month = aggregate.date.month;
      final acc = monthly.putIfAbsent(
        month,
        () => _MonthlyAccumulator(month: month),
      );
      acc.add(aggregate);
    }

    final monthlyPoints = <int, MonthlyClimatePoint>{};
    final maxRain = monthly.values
        .map((acc) => acc.rainMm / acc.count)
        .reduce((a, b) => a > b ? a : b);

    for (final entry in monthly.entries) {
      final acc = entry.value;
      final avgRain = acc.rainMm / acc.count;
      monthlyPoints[entry.key] = MonthlyClimatePoint(
        month: _monthNames[entry.key - 1],
        temp: acc.tempSum / acc.count,
        rainfallNormalized: maxRain == 0 ? 0 : avgRain / maxRain,
      );
    }

    final ordered = monthlyPoints.values.toList()
      ..sort((a, b) => a.month.compareTo(b.month));
    final rainValues = ordered.map((p) => p.rainfallNormalized).toList()
      ..sort();
    final median = rainValues[rainValues.length ~/ 2];
    final wet = <MonthlyClimatePoint>[];
    final dry = <MonthlyClimatePoint>[];
    for (final point in ordered) {
      if (point.rainfallNormalized >= median) {
        wet.add(point);
      } else {
        dry.add(point);
      }
    }
    if (wet.isEmpty && ordered.isNotEmpty) wet.add(ordered.first);
    if (dry.isEmpty && ordered.isNotEmpty) dry.add(ordered.last);

    return DatasetWeatherData._(
      firstDate: first,
      lastDate: last,
      totalRows: lines.length - 1,
      dailyByDate: daily,
      hourlyByDate: hourly,
      wetSeasonPoints: wet,
      drySeasonPoints: dry,
    );
  }

  DateTime dateFor(DateTime date) =>
      dailyByDate.containsKey(_iso(date)) ? date : lastDate;

  bool isLiveDate(DateTime date) => dailyByDate.containsKey(_iso(date));

  List<HourlyForecast> hourlyFor(DateTime date) =>
      hourlyByDate[_iso(date)] ?? const <HourlyForecast>[];

  List<HourlyForecast> threeHourlyFor(DateTime date) => [
    for (final hour in _threeHourSlots) _forecastAtHour(date, hour),
  ];

  int closestThreeHourIndex(DateTime time) {
    final currentMinutes = time.hour * 60 + time.minute;
    var closestIndex = 0;
    var shortestDistance = 24 * 60;
    for (final (index, hour) in _threeHourSlots.indexed) {
      final difference = (currentMinutes - hour * 60).abs();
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

  HourlyForecast _forecastAtHour(DateTime date, int hour) {
    final time = '${hour.toString().padLeft(2, '0')}:00';
    final sameDay = hourlyFor(date);
    for (final forecast in sameDay) {
      if (forecast.time == time) return forecast;
    }

    final dates =
        hourlyByDate.keys
            .map((key) => (key: key, date: DateTime.parse(key)))
            .toList()
          ..sort((a, b) {
            final aDistance = a.date.difference(date).inDays.abs();
            final bDistance = b.date.difference(date).inDays.abs();
            if (aDistance != bDistance) return aDistance.compareTo(bDistance);
            if (a.date.isAfter(date) != b.date.isAfter(date)) {
              return a.date.isAfter(date) ? 1 : -1;
            }
            return a.date.compareTo(b.date);
          });

    for (final entry in dates) {
      for (final forecast in hourlyByDate[entry.key]!) {
        if (forecast.time == time) {
          return HourlyForecast(
            time: time,
            temp: forecast.temp,
            condition: forecast.condition,
          );
        }
      }
    }

    if (sameDay.isEmpty) {
      throw StateError('Dataset tidak memiliki data cuaca per jam.');
    }

    var closest = sameDay.first;
    var closestDistance = 24 * 60;
    for (final forecast in sameDay) {
      final forecastHour = int.parse(forecast.time.split(':').first);
      var distance = (hour - forecastHour).abs();
      if (distance > 12) distance = 24 - distance;
      if (distance < closestDistance) {
        closest = forecast;
        closestDistance = distance;
      }
    }
    return HourlyForecast(
      time: time,
      temp: closest.temp,
      condition: closest.condition,
    );
  }

  List<DailyForecast> dailyFor(DateTime center, int count) {
    final keys = dailyByDate.keys.toList()..sort();
    if (keys.isEmpty) return const <DailyForecast>[];

    final centerIndex = keys.indexOf(_iso(center));
    final start = centerIndex >= 0 && centerIndex >= keys.length - count
        ? keys.length - count
        : centerIndex >= 0
        ? centerIndex
        : keys.length - count;
    final from = start.clamp(0, keys.length - count);
    final range = keys.sublist(from, from + count);

    return [for (final key in range) _dailyFromAggregate(dailyByDate[key]!)];
  }

  DailyForecast forecastFor(DateTime date) {
    final next = DateTime(date.year, date.month, date.day + 1);
    final nextKey = _iso(next);
    final nextAggregate = dailyByDate[nextKey];
    if (nextAggregate != null) return _dailyFromAggregate(nextAggregate);

    final current = dailyByDate[_iso(date)];
    if (current == null)
      return _dailyFromAggregate(
        DailyAggregate(
          date: date,
          condition: 'Berawan',
          tomorrowCondition: 'Berawan',
        ),
      );

    return DailyForecast(
      dayLabel: _formatShort(next),
      date: next,
      condition: _condition(current.tomorrowCondition),
      conditionLabel: current.tomorrowCondition,
      minTemp: current.minTemp,
      maxTemp: current.maxTemp,
      cloudCover: current.cloudCover.round(),
      rainfallMm: current.rainMm,
      precipitationChance: _chanceFor(current.tomorrowCondition),
    );
  }

  List<WeatherLogEntry> logsFor({int days = 5}) {
    final keys = dailyByDate.keys.toList()..sort();
    final start = max(0, keys.length - days);
    return [
      for (final key in keys.sublist(start))
        WeatherLogEntry(
          date: key,
          condition: dailyByDate[key]!.condition,
          prediction: dailyByDate[key]!.tomorrowCondition,
        ),
    ];
  }

  HourlyForecast? hourAt(DateTime date, int hour) {
    for (final entry in hourlyFor(date)) {
      if (entry.time == '${hour.toString().padLeft(2, '0')}:00') {
        return entry;
      }
    }
    return null;
  }

  String rainWarningFor(DateTime date) {
    final aggregate = dailyByDate[_iso(date)];
    if (aggregate == null)
      return 'Data cuaca belum tersedia untuk tanggal ini.';
    if (aggregate.rainMm / aggregate.count >= 1.5) {
      return 'Potensi hujan sepanjang hari; bawa payung dan hindari aktivitas luar ruangan.';
    }
    if (aggregate.rainMm / aggregate.count >= 0.4) {
      return 'Ada risiko hujan terpisah; siapkan payung bila beraktivitas luar.';
    }
    return 'Cuaca relatif kering. Tetap perikan prakiraan sebelum beraktivitas luar.';
  }

  double avgRainfallMm(DateTime date) {
    final aggregate = dailyByDate[_iso(date)];
    if (aggregate == null || aggregate.count == 0) return 0;
    return aggregate.rainMm / aggregate.count;
  }

  String _formatShort(DateTime date) {
    const days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${days[date.weekday - 1]} ${date.day} ${months[date.month - 1]}';
  }

  DailyForecast _dailyFromAggregate(DailyAggregate aggregate) => DailyForecast(
    dayLabel: _formatShort(aggregate.date),
    condition: _condition(aggregate.condition),
    conditionLabel: aggregate.condition,
    minTemp: aggregate.minTemp,
    maxTemp: aggregate.maxTemp,
    cloudCover: aggregate.cloudCover.round(),
    rainfallMm: aggregate.rainMm,
    precipitationChance: _chanceFor(aggregate.condition),
  );

  int _chanceFor(String condition) => switch (condition) {
    'Hujan Lebat' => 85,
    'Badai' => 90,
    'Hujan Ringan' => 55,
    'Cerah Berawan' => 25,
    'Berawan' => 20,
    'Cerah' => 5,
    _ => 20,
  };

  static DateTime? _parseDate(String value) {
    final parts = value.split('/');
    if (parts.length != 3) return null;
    final day = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final year = int.tryParse(parts[2]);
    if (day == null || month == null || year == null) return null;
    try {
      return DateTime(year, month, day);
    } catch (_) {
      return null;
    }
  }

  static int _parseHour(String value) {
    final parts = value.split(':');
    if (parts.length < 2) return 0;
    return int.tryParse(parts[0]) ?? 0;
  }

  static double _number(String value) => double.tryParse(value) ?? 0;

  static double _tenths(String value) => _number(value) / 10;

  static WeatherConditionType _condition(String value) => switch (value) {
    'Cerah' => WeatherConditionType.sunny,
    'Cerah Berawan' => WeatherConditionType.cloudy,
    'Berawan' => WeatherConditionType.cloudy,
    'Hujan Ringan' => WeatherConditionType.lightRain,
    'Hujan Lebat' => WeatherConditionType.heavyRain,
    _ => WeatherConditionType.cloudy,
  };

  static String _iso(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}

class DailyAggregate {
  DailyAggregate({
    required this.date,
    required this.condition,
    required this.tomorrowCondition,
  });

  final DateTime date;
  String condition;
  String tomorrowCondition;
  double minTemp = double.infinity;
  double maxTemp = double.negativeInfinity;
  double tempSum = 0;
  double rainMm = 0;
  double cloudSum = 0;
  int count = 0;

  double get cloudCover => count == 0 ? 0 : cloudSum / count;

  void add({
    required double minC,
    required double maxC,
    required double avgC,
    required double humidity,
    required double rainMm,
    required double windKmh,
    required double pressureHpa,
    required double cloudCover,
  }) {
    if (minC < minTemp) minTemp = minC;
    if (maxC > maxTemp) maxTemp = maxC;
    tempSum += avgC;
    this.rainMm += rainMm;
    cloudSum += cloudCover;
    count++;
  }
}

class _MonthlyAccumulator {
  _MonthlyAccumulator({required this.month});

  final int month;
  double tempSum = 0;
  double rainMm = 0;
  int count = 0;

  void add(DailyAggregate aggregate) {
    tempSum += aggregate.tempSum / aggregate.count;
    rainMm += aggregate.rainMm / aggregate.count;
    count++;
  }
}
