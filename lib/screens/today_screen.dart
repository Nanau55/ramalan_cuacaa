import 'dart:async';

import 'package:flutter/material.dart';

import '../data/dataset_weather.dart';
import '../data/live_weather.dart';
import '../data/weather_context.dart';
import '../data/weather_dates.dart';
import '../models/weather_models.dart';
import '../widgets/common_widgets.dart';
import '../widgets/weather_background.dart';

class TodayScreen extends StatefulWidget {
  final bool showWeatherBackground;
  final ValueChanged<WeatherConditionType>? onConditionChanged;

  const TodayScreen({
    super.key,
    this.showWeatherBackground = true,
    this.onConditionChanged,
  });

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  LiveWeather? _weather;
  DateTime? _selectedTime; // null = ikuti jam sekarang
  DateTime _clock = DateTime.now();
  DateTime? _lastFetch;
  bool _loading = false;
  bool _failed = false;
  double? _lat;
  double? _lon;
  Timer? _clockTimer;

  @override
  void initState() {
    super.initState();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final location = WeatherContextScope.of(context);
    final lat = location.latitude;
    final lon = location.longitude;
    if (lat == null || lon == null) return;
    final moved =
        _lat == null || (lat - _lat!).abs() > 0.01 || (lon - _lon!).abs() > 0.01;
    if (moved) {
      _lat = lat;
      _lon = lon;
      _load();
    }
  }

  void _tick() {
    final now = DateTime.now();
    final age = _lastFetch == null ? null : now.difference(_lastFetch!);
    // Perbarui tiap 10 menit, atau coba lagi setelah 1 menit kalau gagal
    if (age != null && age.inMinutes >= (_failed ? 1 : 10)) _load();
    if (now.minute == _clock.minute && now.hour == _clock.hour) return;
    final hourChanged = now.hour != _clock.hour;
    setState(() {
      _clock = now;
      if (hourChanged) _selectedTime = null;
    });
    if (hourChanged) _notifyCondition();
  }

  Future<void> _load() async {
    if (_loading || _lat == null) return;
    _loading = true;
    _lastFetch = DateTime.now();
    try {
      final result = await LiveWeather.fetch(_lat!, _lon!);
      if (!mounted) return;
      setState(() {
        _weather = result;
        _failed = false;
      });
      _notifyCondition();
    } catch (error) {
      debugPrint('Gagal mengambil cuaca: $error');
      if (mounted) setState(() => _failed = true);
    } finally {
      _loading = false;
    }
  }

  /// 8 kotak: mulai dari jam sekarang, lalu tiap 3 jam.
  List<LiveHour> get _slots {
    final weather = _weather;
    if (weather == null) return const [];
    final start = DateTime(_clock.year, _clock.month, _clock.day, _clock.hour);
    final upcoming = weather.hours.where((h) => !h.time.isBefore(start)).toList();
    return [for (var i = 0; i < upcoming.length && i < 24; i += 3) upcoming[i]];
  }

  LiveHour? get _selectedHour {
    for (final h in _slots.skip(1)) {
      if (h.time == _selectedTime) return h;
    }
    return null;
  }

  WeatherConditionType get _condition =>
      _selectedHour?.condition ?? _weather?.condition ?? WeatherConditionType.sunny;

  void _notifyCondition() => widget.onConditionChanged?.call(_condition);

  String _hhmm(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  String _rainWarning() {
    final rainy = _slots.take(5).any(
      (h) =>
          h.condition != WeatherConditionType.sunny &&
          h.condition != WeatherConditionType.cloudy,
    );
    final rainingNow =
        _weather != null &&
        _weather!.condition != WeatherConditionType.sunny &&
        _weather!.condition != WeatherConditionType.cloudy;
    if (rainingNow) return 'Sedang hujan. Bawa payung bila keluar rumah.';
    if (rainy) return 'Ada potensi hujan dalam 12 jam ke depan; siapkan payung.';
    return 'Cuaca relatif kering. Tetap periksa prakiraan sebelum beraktivitas luar.';
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  Widget _glass(Widget child) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(30),
      border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
    ),
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final weatherContext = WeatherContextScope.of(context);
    final weather = _weather;
    final slots = _slots;
    final selectedHour = _selectedHour;
    final temp = selectedHour?.temp ?? weather?.temp;
    final today = weather?.days.first;

    final content = SafeArea(
      bottom: false,
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: Colors.white),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isCompact = constraints.maxWidth <= 420;
                final temperatureSize = isCompact ? 104.0 : 132.0;

                return ListView(
                  padding: EdgeInsets.fromLTRB(
                    isCompact ? 16 : 24,
                    16,
                    isCompact ? 16 : 24,
                    112,
                  ),
                  children: [
                    Text(
                      weatherContext.location,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${WeatherDates.formatFullDate(_clock)}  •  ${_hhmm(_clock)}',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    SizedBox(height: isCompact ? 24 : 32),
                    Text(
                      temp == null ? '--°' : '${temp.round()}°',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: temperatureSize,
                        height: 0.92,
                        fontWeight: FontWeight.w300,
                        letterSpacing: -4,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      weather == null
                          ? (_failed ? 'Gagal memuat cuaca' : 'Memuat cuaca...')
                          : '${DatasetWeatherData.conditionLabel(_condition)}  '
                                '${today!.min.round()}° / ${today.max.round()}°',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    SizedBox(height: isCompact ? 34 : 44),

                    // Per jam: ketuk untuk mengganti cuaca
                    _glass(
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final (i, h) in slots.indexed)
                              Material(
                                color:
                                    (selectedHour == null
                                        ? i == 0
                                        : h.time == selectedHour.time)
                                    ? const Color(0xFF1D6FE0)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(18),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(18),
                                  onTap: () {
                                    setState(
                                      () => _selectedTime = i == 0
                                          ? null
                                          : h.time,
                                    );
                                    _notifyCondition();
                                  },
                                  child: SizedBox(
                                    width: 82,
                                    height: 132,
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          i == 0 ? 'Sekarang' : _hhmm(h.time),
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.white,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Icon(
                                          conditionIcon(
                                            i == 0
                                                ? weather!.condition
                                                : h.condition,
                                          ),
                                          size: 30,
                                          color: Colors.white,
                                        ),
                                        const SizedBox(height: 7),
                                        Text(
                                          '${(i == 0 ? weather!.temp : h.temp).round()}°',
                                          style: const TextStyle(
                                            fontSize: 22,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),

                    _glass(
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.warning_amber_rounded,
                            color: Color(0xFFFFD166),
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              weather == null ? 'Menunggu data cuaca...' : _rainWarning(),
                              style: const TextStyle(
                                fontSize: 13,
                                height: 1.35,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    _glass(
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final d in weather?.days ?? <LiveDay>[])
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 7),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      WeatherDates.formatShortDate(d.date),
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Icon(
                                    conditionIcon(d.condition),
                                    size: 24,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(width: 14),
                                  SizedBox(
                                    width: 82,
                                    child: Text(
                                      '${d.min.round()}° / ${d.max.round()}°',
                                      textAlign: TextAlign.right,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );

    if (widget.showWeatherBackground) {
      return WeatherBackground(condition: _condition, child: content);
    }
    return content;
  }
}
