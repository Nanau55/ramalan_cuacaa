import 'dart:async';

import 'package:flutter/material.dart';

import '../data/dummy_weather_data.dart';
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
  int? _manualSelection;
  late int _automaticSelection;
  Timer? _clockTimer;

  @override
  void initState() {
    super.initState();
    _automaticSelection = DummyWeatherData.closestHourlyIndex(DateTime.now());
    _manualSelection = DummyWeatherData.hourly.indexOf(
      DummyWeatherData.summaryHour,
    );
    _scheduleClockUpdate();
  }

  void _scheduleClockUpdate() {
    final now = DateTime.now();
    _clockTimer = Timer(
      Duration(
        minutes: 1,
        seconds: -now.second,
        milliseconds: -now.millisecond,
      ),
      () {
        if (!mounted) return;
        if (_manualSelection == null) {
          final selection = DummyWeatherData.closestHourlyIndex(DateTime.now());
          if (selection != _automaticSelection) {
            setState(() => _automaticSelection = selection);
            widget.onConditionChanged?.call(
              DummyWeatherData.hourly[selection].condition,
            );
          }
        }
        _scheduleClockUpdate();
      },
    );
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
    final selected = _manualSelection ?? _automaticSelection;
    final hour = DummyWeatherData.hourly[selected];
    final dailyForecasts = DummyWeatherData.dailyForecasts(weatherContext.now);
    final todayRange = dailyForecasts.first;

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
                      WeatherDates.formatFullDate(weatherContext.now),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    SizedBox(height: isCompact ? 24 : 32),
                    Text(
                      '${hour.temp.toStringAsFixed(1)}°',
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
                      '${DummyWeatherData.conditionLabel(hour.condition)}  '
                      '${todayRange.minTemp.round()}° / '
                      '${todayRange.maxTemp.round()}°',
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
                            for (final (i, h)
                                in DummyWeatherData.hourly.indexed)
                              Semantics(
                                button: true,
                                selected: i == selected,
                                label: '${h.time}, ${h.temp.round()} degrees',
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(18),
                                  onTap: () {
                                    setState(() => _manualSelection = i);
                                    widget.onConditionChanged?.call(
                                      DummyWeatherData.hourly[i].condition,
                                    );
                                  },
                                  child: Container(
                                    width: 82,
                                    height: 132,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: i == selected
                                          ? const Color(0xFF1D6FE0)
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          h.time,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Icon(
                                          conditionIcon(h.condition),
                                          size: 30,
                                          color: Colors.white,
                                        ),
                                        const SizedBox(height: 7),
                                        Text(
                                          '${h.temp.round()}°',
                                          style: const TextStyle(
                                            fontSize: 22,
                                            fontWeight: FontWeight.w600,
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
                              DummyWeatherData.rainWarning,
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
                          for (final d in dailyForecasts)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 7),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      d.dayLabel,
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
                                      '${d.minTemp.round()}° / ${d.maxTemp.round()}°',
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
      return WeatherBackground(condition: hour.condition, child: content);
    }
    return content;
  }
}
