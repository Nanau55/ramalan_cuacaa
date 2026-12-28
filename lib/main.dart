import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'data/dataset_weather.dart';
import 'data/weather_context.dart';
import 'screens/splash_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  DatasetWeatherData.instance = await DatasetWeatherData.load();
  runApp(const AwanKuApp());
}

class AwanKuApp extends StatefulWidget {
  const AwanKuApp({super.key});

  @override
  State<AwanKuApp> createState() => _AwanKuAppState();
}

class _AwanKuAppState extends State<AwanKuApp> {
  late final WeatherContext _weatherContext;

  @override
  void initState() {
    super.initState();
    _weatherContext = WeatherContext()..start();
  }

  @override
  void dispose() {
    _weatherContext.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AwanKuo',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      builder: (context, child) => WeatherContextScope(
        notifier: _weatherContext,
        child: child ?? const SizedBox.shrink(),
      ),
      // Daftar bisa digeser pakai mouse di desktop
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        dragDevices: PointerDeviceKind.values.toSet(),
      ),
      home: const SplashScreen(),
    );
  }
}
