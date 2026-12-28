import 'package:flutter/material.dart';

import '../data/api_service.dart';
import '../data/dummy_weather_data.dart';
import '../data/weather_context.dart';
import '../data/weather_dates.dart';
import '../models/weather_models.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  bool _isWetSeason = true;
  String _selectedFilter = 'Semua';
  int _month = 0;
  WeatherPrediction? _tomorrowPrediction;
  bool _isLoadingPrediction = false;
  bool _predictionRequestFailed = false;
  String? _predictionRequestKey;
  int _predictionRequestId = 0;

  static const _filters = ['Semua', 'Hujan Lebat', 'Hujan Ringan', 'Cerah'];
  static const _weatherLogs = [
    (condition: 'Hujan Lebat', prediction: 'Hujan Lebat'),
    (condition: 'Hujan Ringan', prediction: 'Hujan Lebat'),
    (condition: 'Hujan Lebat', prediction: 'Hujan Ringan'),
    (condition: 'Cerah', prediction: 'Cerah'),
    (condition: 'Hujan Ringan', prediction: 'Berawan'),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final weatherContext = WeatherContextScope.of(context);
    final tomorrow = DateTime(
      weatherContext.now.year,
      weatherContext.now.month,
      weatherContext.now.day + 1,
    );
    final latitude = weatherContext.latitude;
    final longitude = weatherContext.longitude;
    if (latitude == null || longitude == null) return;

    final requestKey =
        '${WeatherDates.formatIsoDate(tomorrow)}:'
        '${latitude.toStringAsFixed(4)}:${longitude.toStringAsFixed(4)}';
    if (_predictionRequestKey == requestKey) return;

    _predictionRequestKey = requestKey;
    final requestId = ++_predictionRequestId;
    _loadTomorrowPrediction(
      date: tomorrow,
      latitude: latitude,
      longitude: longitude,
      requestId: requestId,
    );
  }

  Future<void> _loadTomorrowPrediction({
    required DateTime date,
    required double latitude,
    required double longitude,
    required int requestId,
  }) async {
    setState(() {
      _isLoadingPrediction = true;
      _predictionRequestFailed = false;
      _tomorrowPrediction = null;
    });
    final prediction = await WeatherApiService.fetchWeatherPrediction(
      latitude: latitude,
      longitude: longitude,
      date: date,
    );
    if (mounted && requestId == _predictionRequestId) {
      setState(() {
        _isLoadingPrediction = false;
        _tomorrowPrediction = prediction;
        _predictionRequestFailed = prediction == null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final weatherContext = WeatherContextScope.of(context);
    final points = _isWetSeason
        ? DummyWeatherData.wetSeasonPoints
        : DummyWeatherData.drySeasonPoints;
    final climateSummary = DummyWeatherData.climateSummary(points);
    final tomorrowPrediction = _tomorrowPrediction;
    final tomorrowDate = DateTime(
      weatherContext.now.year,
      weatherContext.now.month,
      weatherContext.now.day + 1,
    );

    final datedLogs = [
      for (final (index, log) in _weatherLogs.indexed)
        (
          date: WeatherDates.formatIsoDate(
            DateTime(
              weatherContext.now.year,
              weatherContext.now.month,
              weatherContext.now.day - index,
            ),
          ),
          condition: log.condition,
          prediction: log.prediction,
        ),
    ];
    final filteredLogs = _selectedFilter == 'Semua'
        ? datedLogs
        : datedLogs.where((log) => log.condition == _selectedFilter).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 112),
      children: [
        const Text(
          'Dataset & Insights',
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
        const SizedBox(height: 4),
        Text(
          WeatherDates.formatFullDate(weatherContext.now),
          style: const TextStyle(
            fontSize: 12.5,
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 16),

        // Segmented Musim
        Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            children: [
              _SeasonTab(
                label: 'Musim Hujan',
                selected: _isWetSeason,
                onTap: () => setState(() => _isWetSeason = true),
              ),
              _SeasonTab(
                label: 'Musim Kemarau',
                selected: !_isWetSeason,
                onTap: () => setState(() => _isWetSeason = false),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          borderRadius: BorderRadius.circular(18),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                  color: AppColors.accentIndigo,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  tomorrowPrediction == null
                      ? Icons.cloud_outlined
                      : conditionIcon(tomorrowPrediction.condition),
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Prakiraan besok',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFC7D2FE),
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      WeatherDates.formatFullDate(tomorrowDate),
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (tomorrowPrediction != null) ...[
                      Text(
                        '${tomorrowPrediction.conditionLabel} • '
                        '${tomorrowPrediction.minTemp.round()}°C – '
                        '${tomorrowPrediction.maxTemp.round()}°C',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white70,
                        ),
                      ),
                      Text(
                        'Peluang hujan maks. '
                        '${tomorrowPrediction.precipitationChance}%',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFFC7D2FE),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ] else
                      Text(
                        _isLoadingPrediction
                            ? 'Mengambil prakiraan cuaca…'
                            : _predictionRequestFailed
                            ? 'Prakiraan belum tersedia. Periksa koneksi.'
                            : 'Izinkan lokasi untuk mengambil prakiraan.',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Colors.white70,
                        ),
                      ),
                    const Text(
                      'Sumber: Open-Meteo • prakiraan harian',
                      style: TextStyle(fontSize: 10.5, color: Colors.white54),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Chart Card
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Suhu & Curah Hujan',
                          style: TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Rata-rata ${climateSummary.temperature.toStringAsFixed(1)}°C'
                          ' • Intensitas hujan ${climateSummary.rainfallPercent.round()}%',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Row(
                    children: [
                      Icon(Icons.circle, size: 9, color: AppColors.accentAmber),
                      SizedBox(width: 4),
                      Text(
                        '°C',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white70,
                        ),
                      ),
                      SizedBox(width: 10),
                      Icon(Icons.circle, size: 9, color: Color(0xFF3B82F6)),
                      SizedBox(width: 4),
                      Text(
                        '%',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 18),
              SizedBox(
                height: 175,
                child: LayoutBuilder(
                  builder: (context, box) => GestureDetector(
                    onTapDown: (d) => setState(
                      () => _month =
                          (d.localPosition.dx / box.maxWidth * points.length)
                              .floor()
                              .clamp(0, points.length - 1),
                    ),
                    child: TweenAnimationBuilder<double>(
                      key: ValueKey(_isWetSeason),
                      tween: Tween(begin: 0, end: 1),
                      duration: const Duration(milliseconds: 600),
                      curve: Curves.easeOutCubic,
                      builder: (_, progress, _) => CustomPaint(
                        size: Size(box.maxWidth, 175),
                        painter: _ClimateChartPainter(
                          points: points,
                          progress: progress,
                          selected: _month,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${points[_month].month}: ${points[_month].temp}°C, '
                    'intensitas hujan relatif '
                    '${(points[_month].rainfallNormalized * 100).round()}%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Nilai musiman adalah data contoh/simulasi.',
                    style: TextStyle(color: Colors.white70, fontSize: 11.5),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),

        // Log Harian
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Log Harian',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            Text(
              '${filteredLogs.length} ditampilkan',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.white70,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Filter Chips
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _filters.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final label = _filters[index];
              final selected = label == _selectedFilter;
              return ChoiceChip(
                label: Text(label),
                selected: selected,
                onSelected: (_) => setState(() => _selectedFilter = label),
                selectedColor: AppColors.primaryBlue,
                backgroundColor: const Color(0xCC174B82),
                labelStyle: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                  side: BorderSide(
                    color: Colors.white.withValues(
                      alpha: selected ? 0.95 : 0.32,
                    ),
                    width: selected ? 2 : 1,
                  ),
                ),
                showCheckmark: false,
              );
            },
          ),
        ),
        const SizedBox(height: 14),

        // Column Headers
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: Text(
                  'tanggal',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Colors.white70,
                  ),
                ),
              ),
              Expanded(
                flex: 3,
                child: Text(
                  'kondisi_cuaca',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Colors.white70,
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  'ramalan_besok',
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Colors.white70,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),

        ...filteredLogs.map(
          (log) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              borderRadius: BorderRadius.circular(18),
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Text(
                      log.date,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(
                      log.condition,
                      style: const TextStyle(fontSize: 13, color: Colors.white),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: _predictionColor(log.prediction),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            log.prediction,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: log.prediction == 'Cerah'
                                  ? const Color(0xFF8A5A00)
                                  : Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Color _predictionColor(String prediction) => switch (prediction) {
    'Hujan Lebat' => const Color(0xFF5B35E5),
    'Hujan Ringan' || 'Berawan' => const Color(0xFF0961C8),
    'Cerah' => const Color(0xFFFFF1C2),
    _ => Colors.white24,
  };
}

class _SeasonTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SeasonTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: selected ? AppColors.surfaceWhite : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withValues(alpha: 0.06),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: selected ? AppColors.primaryBlue : Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

class _ClimateChartPainter extends CustomPainter {
  final List<MonthlyClimatePoint> points;

  final double progress;
  final int selected;

  _ClimateChartPainter({
    required this.points,
    required this.progress,
    required this.selected,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final chartHeight = size.height - 28;
    final stepX = size.width / points.length;

    // Garis grid putus-putus
    final gridPaint = Paint()
      ..color = Colors.white24
      ..strokeWidth = 1;
    for (final ratio in [0.15, 0.5, 0.85]) {
      final y = chartHeight * ratio;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Hitung koordinat bar & titik suhu
    final linePoints = <Offset>[];
    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      final cx = stepX * (i + 0.5);

      // Bar curah hujan
      final barWidth = 22.0;
      final barHeight = (chartHeight - 16) * p.rainfallNormalized * progress;
      final barRect = RRect.fromRectAndCorners(
        Rect.fromLTWH(
          cx - barWidth / 2,
          chartHeight - barHeight,
          barWidth,
          barHeight,
        ),
        topLeft: const Radius.circular(8),
        topRight: const Radius.circular(8),
      );
      canvas.drawRRect(
        barRect,
        Paint()
          ..color = i == selected
              ? const Color(0xFF3B82F6)
              : const Color(0xFFBFD7FF),
      );

      // Posisi garis suhu
      final tempNorm = ((p.temp - 25.0) / 5.5).clamp(0.15, 0.9);
      final ty = chartHeight * (1 - tempNorm);
      linePoints.add(Offset(cx, ty));

      // Label bulan
      final tp = TextPainter(
        text: TextSpan(
          text: p.month,
          style: const TextStyle(
            fontSize: 11.5,
            color: Colors.white70,
            fontWeight: FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(cx - tp.width / 2, chartHeight + 8));
    }

    // Garis suhu smooth
    if (linePoints.length > 1) {
      final linePath = Path()..moveTo(linePoints.first.dx, linePoints.first.dy);
      for (var i = 0; i < linePoints.length - 1; i++) {
        final p1 = linePoints[i];
        final p2 = linePoints[i + 1];
        final midX = (p1.dx + p2.dx) / 2;
        linePath.cubicTo(midX, p1.dy, midX, p2.dy, p2.dx, p2.dy);
      }

      canvas.drawPath(
        linePath,
        Paint()
          ..color = AppColors.accentAmber
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );

      for (final pt in linePoints) {
        canvas.drawCircle(pt, 5.2, Paint()..color = Colors.white);
        canvas.drawCircle(
          pt,
          5.2,
          Paint()
            ..color = AppColors.accentAmber
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.6,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ClimateChartPainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.progress != progress ||
      oldDelegate.selected != selected;
}
