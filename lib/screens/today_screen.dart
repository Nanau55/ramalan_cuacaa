import 'dart:async';

import 'package:flutter/material.dart';

import '../data/dataset_weather.dart';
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
  late int _automaticSelection;
  late DateTime _effectiveDate;
  Timer? _clockTimer;
  final ScrollController _hourlyScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    final data = DatasetWeatherData.instance!;
    _effectiveDate = data.dateFor(DateTime.now());
    _automaticSelection = data.closestThreeHourIndex(DateTime.now());
    _scrollToCurrentHour(_automaticSelection);
    _scheduleClockUpdate();
  }

  void _scrollToCurrentHour(int index) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_hourlyScrollController.hasClients) return;
      final position = _hourlyScrollController.position;
      const itemWidth = 82.0;
      final target =
          (index * itemWidth - (position.viewportDimension - itemWidth) / 2)
              .clamp(0.0, position.maxScrollExtent)
              .toDouble();
      if ((position.pixels - target).abs() < 1) return;
      _hourlyScrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    });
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
        final data = DatasetWeatherData.instance!;
        final currentTime = DateTime.now();
        final effectiveDate = data.dateFor(currentTime);
        final hourly = data.threeHourlyFor(effectiveDate);
        final selection = data.closestThreeHourIndex(currentTime);
        final selectionChanged = selection != _automaticSelection;
        if (selectionChanged || effectiveDate != _effectiveDate) {
          setState(() {
            _automaticSelection = selection;
            _effectiveDate = effectiveDate;
          });
          if (selectionChanged) _scrollToCurrentHour(selection);
          if (hourly.isNotEmpty) {
            widget.onConditionChanged?.call(hourly[selection].condition);
          }
        }
        _scheduleClockUpdate();
      },
    );
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _hourlyScrollController.dispose();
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
    final data = DatasetWeatherData.instance!;
    final currentTime = DateTime.now();
    final effectiveDate = data.dateFor(currentTime);
    final hourly = data.threeHourlyFor(effectiveDate);
    final selected = data.closestThreeHourIndex(currentTime);
    final hour = hourly[selected];
    final dailyForecasts = data.dailyFor(effectiveDate, 7);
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
                      WeatherDates.formatFullDate(effectiveDate),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    if (!data.isLiveDate(weatherContext.now))
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          'Data terbaru tersedia: '
                          '${WeatherDates.formatFullDate(effectiveDate)}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: Colors.white70,
                          ),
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
                      '${DatasetWeatherData.conditionLabel(hour.condition)}  '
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
                        controller: _hourlyScrollController,
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final (i, h) in hourly.indexed)
                              Semantics(
                                button: true,
                                selected: i == selected,
                                label: '${h.time}, ${h.temp.round()} degrees',
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(18),
                                  onTap: () {
                                    widget.onConditionChanged?.call(
                                      hourly[i].condition,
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
                              data.rainWarningFor(effectiveDate),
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
