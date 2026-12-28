import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../models/weather_models.dart';
import '../theme/app_theme.dart';
import '../widgets/weather_background.dart';
import 'assistant_screen.dart';
import 'forecast_screen.dart';
import 'insights_screen.dart';
import 'today_screen.dart';

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  int _currentIndex = 0;
  WeatherConditionType _todayCondition = WeatherConditionType.sunny;

  void _openAssistant() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ColoredBox(
          color: AppColors.backgroundTop,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: const AssistantScreen(),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final pages = [
      TodayScreen(
        showWeatherBackground: !wide,
        onConditionChanged: (condition) {
          setState(() => _todayCondition = condition);
        },
      ),
      ForecastScreen(onOpenAssistant: _openAssistant),
      const InsightsScreen(),
    ];

    final bodyContent = SafeArea(
      top: _currentIndex != 0,
      bottom: false,
      child: Row(
        children: [
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: _currentIndex == 0 ? double.infinity : 1120,
                ),
                child: IndexedStack(index: _currentIndex, children: pages),
              ),
            ),
          ),
        ],
      ),
    );

    final body = WeatherBackground(
      condition: _todayCondition,
      child: bodyContent,
    );

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(child: body),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              minimum: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: _FloatingNavigation(
                    currentIndex: _currentIndex,
                    onDestinationSelected: (index) {
                      setState(() => _currentIndex = index);
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FloatingNavigation extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;

  const _FloatingNavigation({
    required this.currentIndex,
    required this.onDestinationSelected,
  });

  @override
  Widget build(BuildContext context) {
    const destinations = [
      (label: 'Today', icon: Icons.wb_sunny_outlined),
      (label: 'Forecast', icon: Icons.calendar_today_outlined),
      (label: 'Insights', icon: Icons.bar_chart_rounded),
    ];

    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: Colors.white.withValues(alpha: 0.38)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              for (final (index, destination) in destinations.indexed)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: currentIndex == index,
                    label: destination.label,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(24),
                      onTap: () => onDestinationSelected(index),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        decoration: BoxDecoration(
                          color: currentIndex == index
                              ? Colors.white.withValues(alpha: 0.96)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              destination.icon,
                              size: 20,
                              color: currentIndex == index
                                  ? AppColors.primaryBlue
                                  : Colors.white,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              destination.label,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: currentIndex == index
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: currentIndex == index
                                    ? AppColors.primaryBlue
                                    : Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
