import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

class WeatherContext extends ChangeNotifier with WidgetsBindingObserver {
  DateTime _now = DateTime.now();
  String _location = 'Mendeteksi lokasi...';
  double? _latitude;
  double? _longitude;
  Timer? _dateTimer;
  StreamSubscription<Position>? _positionSubscription;
  Future<void>? _locationRefresh;
  int _locationRequest = 0;

  DateTime get now => _now;
  String get location => _location;
  double? get latitude => _latitude;
  double? get longitude => _longitude;

  void start() {
    WidgetsBinding.instance.addObserver(this);
    _refreshDate();
    unawaited(refreshLocation());
  }

  Future<void> refreshLocation() {
    return _locationRefresh ??= _loadLocation().whenComplete(() {
      _locationRefresh = null;
    });
  }

  Future<void> _loadLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _setLocation('GPS tidak aktif');
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        _setLocation('Izin lokasi ditolak');
        return;
      }
      if (permission == LocationPermission.deniedForever) {
        _setLocation('Izin lokasi perlu diaktifkan di pengaturan');
        return;
      }

      _positionSubscription ??=
          Geolocator.getPositionStream(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.low,
              distanceFilter: 1000,
            ),
          ).listen(
            (position) => unawaited(_setLocationFromPosition(position)),
            onError: (Object error) => _setLocation('Lokasi tidak tersedia'),
          );

      if (!kIsWeb) {
        final lastKnownPosition = await Geolocator.getLastKnownPosition();
        if (lastKnownPosition != null) {
          unawaited(_setLocationFromPosition(lastKnownPosition));
        }
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 8),
        ),
      );
      await _setLocationFromPosition(position);
    } on LocationServiceDisabledException {
      _setLocation('GPS tidak aktif');
    } on PermissionDeniedException {
      _setLocation('Izin lokasi ditolak');
    } on TimeoutException {
      _setLocation('Lokasi belum ditemukan');
    } on PlatformException {
      _setLocation('Lokasi tidak tersedia');
    }
  }

  Future<void> _setLocationFromPosition(Position position) async {
    final request = ++_locationRequest;
    if (_latitude != position.latitude || _longitude != position.longitude) {
      _latitude = position.latitude;
      _longitude = position.longitude;
      notifyListeners();
    }
    if ((kIsWeb ||
            defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS) &&
        _location == 'Mendeteksi lokasi...') {
      _setLocation('Menentukan nama kota...');
    }

    try {
      final location = kIsWeb
          ? await _cityFromWebPosition(position)
          : defaultTargetPlatform == TargetPlatform.android ||
                defaultTargetPlatform == TargetPlatform.iOS
          ? await _cityFromPosition(position)
          : '${position.latitude.toStringAsFixed(3)}, '
                '${position.longitude.toStringAsFixed(3)}';
      if (request == _locationRequest) {
        _setLocation(location);
      }
    } on PlatformException {
      if (request == _locationRequest) {
        _setLocation('Lokasi tidak tersedia');
      }
    } on http.ClientException {
      if (request == _locationRequest) {
        _setLocation('Lokasi tidak tersedia');
      }
    } on TimeoutException {
      if (request == _locationRequest) {
        _setLocation('Lokasi tidak tersedia');
      }
    } on FormatException {
      if (request == _locationRequest) {
        _setLocation('Lokasi tidak tersedia');
      }
    }
  }

  Future<String> _cityFromWebPosition(Position position) async {
    final uri = Uri.https(
      'api.bigdatacloud.net',
      '/data/reverse-geocode-client',
      {
        'latitude': position.latitude.toString(),
        'longitude': position.longitude.toString(),
        'localityLanguage': 'id',
      },
    );
    final response = await http.get(uri).timeout(const Duration(seconds: 4));
    if (response.statusCode != 200) {
      throw http.ClientException(
        'Reverse geocoding failed (${response.statusCode}).',
        uri,
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid reverse geocoding response.');
    }

    final city = [decoded['city'], decoded['locality']]
        .whereType<String>()
        .map((value) => value.trim())
        .firstWhere((value) => value.isNotEmpty, orElse: () => '');
    return city.isEmpty ? 'Lokasi tidak diketahui' : city;
  }

  Future<String> _cityFromPosition(Position position) async {
    final places = await Geocoding()
        .placemarkFromCoordinates(position.latitude, position.longitude)
        .timeout(const Duration(seconds: 4), onTimeout: () => []);
    if (places.isEmpty) return 'Lokasi tidak diketahui';

    final place = places.first;
    final city =
        [place.locality, place.subAdministrativeArea, place.administrativeArea]
            .whereType<String>()
            .map((value) => value.trim())
            .firstWhere((value) => value.isNotEmpty, orElse: () => '');
    if (city.isEmpty) return place.country ?? 'Lokasi tidak diketahui';

    final country = place.country?.trim();
    return country == null || country.isEmpty ? city : '$city, $country';
  }

  void _setLocation(String value) {
    if (_location == value) return;
    _location = value;
    notifyListeners();
  }

  void _refreshDate() {
    _dateTimer?.cancel();
    final current = DateTime.now();
    if (_now.year != current.year ||
        _now.month != current.month ||
        _now.day != current.day) {
      _now = current;
      notifyListeners();
    }

    final nextDay = DateTime(current.year, current.month, current.day + 1);
    _dateTimer = Timer(
      nextDay.difference(current) + const Duration(milliseconds: 50),
      _refreshDate,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshDate();
      unawaited(refreshLocation());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _dateTimer?.cancel();
    _positionSubscription?.cancel();
    super.dispose();
  }
}

class WeatherContextScope extends InheritedNotifier<WeatherContext> {
  const WeatherContextScope({
    super.key,
    required WeatherContext notifier,
    required super.child,
  }) : super(notifier: notifier);

  static WeatherContext of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<WeatherContextScope>();
    if (scope == null) {
      throw StateError('WeatherContextScope is missing from the widget tree.');
    }
    return scope.notifier!;
  }
}
