import 'package:flutter/material.dart';

import '../data/dummy_weather_data.dart';
import '../data/weather_context.dart';
import '../data/weather_dates.dart';
import '../models/weather_models.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/cute_cloud_mascot.dart';

class ForecastScreen extends StatelessWidget {
  final VoidCallback onOpenAssistant;

  const ForecastScreen({super.key, required this.onOpenAssistant});

  @override
  Widget build(BuildContext context) {
    final weatherContext = WeatherContextScope.of(context);
    final tomorrow = DateTime(
      weatherContext.now.year,
      weatherContext.now.month,
      weatherContext.now.day + 1,
    );
    final dailyForecasts = DummyWeatherData.dailyForecasts(weatherContext.now);
    final tomorrowForecast = dailyForecasts.first;
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 80),
        child: FloatingActionButton(
          onPressed: onOpenAssistant,
          backgroundColor: AppColors.accentIndigo,
          foregroundColor: Colors.white,
          elevation: 6,
          shape: const CircleBorder(),
          child: const Icon(Icons.auto_awesome_rounded, size: 24),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 180),
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Prakiraan Cuaca',
                    style: TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: -0.5,
                    ),
                  ),
                  Text(
                    weatherContext.location,
                    style: TextStyle(fontSize: 13.5, color: Colors.white70),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.white38),
                ),
                child: const Text(
                  '7 Hari',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Ramalan Besok Card
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'RAMALAN BESOK',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFC7D2FE),
                            letterSpacing: 0.6,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          WeatherDates.formatFullDate(tomorrow),
                          style: TextStyle(
                            fontSize: 13.5,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.accentIndigo,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.verified_rounded,
                            size: 14,
                            color: Colors.white,
                          ),
                          SizedBox(width: 5),
                          Text(
                            '92% Yakin',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tomorrowForecast.conditionLabel,
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: -0.6,
                            ),
                          ),
                          SizedBox(height: 6),
                          Text.rich(
                            TextSpan(
                              text: 'Estimasi hujan ',
                              style: TextStyle(
                                fontSize: 13.5,
                                color: Colors.white70,
                              ),
                              children: [
                                TextSpan(
                                  text:
                                      '${DummyWeatherData.expectedRainfallMm.toStringAsFixed(1)} mm',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFFC7D2FE),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Suhu ${tomorrowForecast.minTemp.toStringAsFixed(0)}°C – '
                            '${tomorrowForecast.maxTemp.toStringAsFixed(0)}°C • '
                            'Tutupan Awan ${tomorrowForecast.cloudCover}%',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.white70,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const CuteCloudMascot(size: 112, showLightning: true),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          // Section Header Harian
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Prakiraan Harian',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              Text(
                'Awan & Suhu',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.white70,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Daftar Prakiraan Harian
          LayoutBuilder(
            builder: (context, box) => Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final day in dailyForecasts)
                  SizedBox(
                    width: box.maxWidth >= 800
                        ? (box.maxWidth - 12) / 2
                        : box.maxWidth,
                    child: _ExpandableDay(item: day),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ExpandableDay extends StatefulWidget {
  final DailyForecast item;

  const _ExpandableDay({required this.item});

  @override
  State<_ExpandableDay> createState() => _ExpandableDayState();
}

class _ExpandableDayState extends State<_ExpandableDay> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final tip = switch (widget.item.condition) {
      WeatherConditionType.sunny => 'Cocok untuk menjemur dan olahraga luar.',
      WeatherConditionType.cloudy => 'Nyaman untuk jalan santai.',
      WeatherConditionType.lightRain => 'Bawa payung lipat.',
      _ => 'Tunda kegiatan luar ruang dan bawa jas hujan.',
    };
    return GestureDetector(
      onTap: () => setState(() => _open = !_open),
      child: Column(
        children: [
          _DailyForecastCard(item: widget.item),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            child: _open
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.tips_and_updates_outlined,
                          size: 18,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            tip,
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

class _DailyForecastCard extends StatelessWidget {
  final DailyForecast item;

  const _DailyForecastCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final barColor = item.cloudCover >= 70
        ? AppColors.accentIndigo
        : item.cloudCover >= 45
        ? const Color(0xFF3B82F6)
        : AppColors.accentAmber;

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  conditionIcon(item.condition),
                  color: item.condition == WeatherConditionType.sunny
                      ? AppColors.accentAmber
                      : Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.dayLabel,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      item.conditionLabel,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: item.condition == WeatherConditionType.sunny
                            ? AppColors.accentAmber
                            : const Color(0xFFC7D2FE),
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${item.minTemp.toStringAsFixed(1)}°',
                style: const TextStyle(
                  fontSize: 13.5,
                  color: Colors.white70,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 56,
                height: 8,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF3B82F6), Color(0xFFF59E0B)],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${item.maxTemp.toStringAsFixed(1)}°',
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Text(
                'Tutupan Awan',
                style: TextStyle(
                  fontSize: 12.5,
                  color: Colors.white70,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: item.cloudCover / 100,
                    minHeight: 7,
                    backgroundColor: Colors.white24,
                    valueColor: AlwaysStoppedAnimation<Color>(barColor),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '${item.cloudCover}%',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
