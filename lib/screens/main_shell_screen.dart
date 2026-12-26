import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../data/dummy_weather_data.dart';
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
  WeatherConditionType _todayCondition = DummyWeatherData
      .hourly[DummyWeatherData.closestHourlyIndex(DateTime.now())]
      .condition;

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
          if (wide && _currentIndex != 0)
            NavigationRail(
              backgroundColor: Colors.transparent,
              indicatorColor: Colors.white,
              selectedIndex: _currentIndex,
              onDestinationSelected: (i) => setState(() => _currentIndex = i),
              labelType: NavigationRailLabelType.all,
              selectedIconTheme: const IconThemeData(
                color: AppColors.primaryBlue,
              ),
              unselectedIconTheme: const IconThemeData(color: Colors.white),
              selectedLabelTextStyle: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
              unselectedLabelTextStyle: const TextStyle(color: Colors.white),
              destinations: const [
                NavigationRailDestination(
                  icon: Icon(Icons.wb_sunny_outlined),
                  label: Text('Today'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.calendar_today_outlined),
                  label: Text('Forecast'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.bar_chart_rounded),
                  label: Text('Insights'),
                ),
              ],
            ),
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

    final body = _currentIndex == 0 && wide
        ? WeatherBackground(condition: _todayCondition, child: bodyContent)
        : Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [AppColors.backgroundTop, AppColors.backgroundBottom],
              ),
            ),
            child: bodyContent,
          );

    final showTodayNavigation = _currentIndex == 0;

    return Scaffold(
      body: showTodayNavigation
          ? Stack(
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
                        child: _TodayFloatingNavigation(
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
            )
          : body,
      bottomNavigationBar: wide || showTodayNavigation
          ? null
          : Container(
              decoration: BoxDecoration(
                color: AppColors.softBlueBg,
                border: Border(
                  top: BorderSide(
                    color: AppColors.borderSoft.withValues(alpha: 0.7),
                  ),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      _NavItem(
                        label: 'Today',
                        icon: Icons.wb_sunny_outlined,
                        selected: _currentIndex == 0,
                        onTap: () => setState(() => _currentIndex = 0),
                      ),
                      _NavItem(
                        label: 'Forecast',
                        icon: Icons.calendar_today_outlined,
                        selected: _currentIndex == 1,
                        onTap: () => setState(() => _currentIndex = 1),
                      ),
                      _NavItem(
                        label: 'Insights',
                        icon: Icons.bar_chart_rounded,
                        selected: _currentIndex == 2,
                        onTap: () => setState(() => _currentIndex = 2),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

class _TodayFloatingNavigation extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;

  const _TodayFloatingNavigation({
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

class _NavItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 21,
                color: selected ? AppColors.primaryBlue : AppColors.textMuted,
              ),
              const SizedBox(height: 3),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? AppColors.primaryBlue : AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
