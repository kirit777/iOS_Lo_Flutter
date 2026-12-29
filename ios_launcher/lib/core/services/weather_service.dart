import 'dart:convert';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class HourlyWeather {
  final String hourLabel;
  final int temp;
  final int code;

  const HourlyWeather({
    required this.hourLabel,
    required this.temp,
    required this.code,
  });

  Map<String, dynamic> toJson() => {
        'hourLabel': hourLabel,
        'temp': temp,
        'code': code,
      };

  factory HourlyWeather.fromJson(Map<String, dynamic> map) => HourlyWeather(
        hourLabel: (map['hourLabel'] as String?) ?? '',
        temp: (map['temp'] as num?)?.round() ?? 24,
        code: (map['code'] as num?)?.toInt() ?? 0,
      );
}

class DailyWeather {
  final String dayLabel;
  final int minTemp;
  final int maxTemp;
  final int code;

  const DailyWeather({
    required this.dayLabel,
    required this.minTemp,
    required this.maxTemp,
    required this.code,
  });

  Map<String, dynamic> toJson() => {
        'dayLabel': dayLabel,
        'minTemp': minTemp,
        'maxTemp': maxTemp,
        'code': code,
      };

  factory DailyWeather.fromJson(Map<String, dynamic> map) => DailyWeather(
        dayLabel: (map['dayLabel'] as String?) ?? '',
        minTemp: (map['minTemp'] as num?)?.round() ?? 18,
        maxTemp: (map['maxTemp'] as num?)?.round() ?? 28,
        code: (map['code'] as num?)?.toInt() ?? 0,
      );
}

class LiveWeatherData {
  final String city;
  final int currentTemp;
  final int highTemp;
  final int lowTemp;
  final int weatherCode;
  final String condition;
  final int humidity;
  final double windKmh;
  final List<HourlyWeather> hourly;
  final List<DailyWeather> daily;
  final DateTime updatedAt;

  const LiveWeatherData({
    required this.city,
    required this.currentTemp,
    required this.highTemp,
    required this.lowTemp,
    required this.weatherCode,
    required this.condition,
    required this.humidity,
    required this.windKmh,
    required this.hourly,
    required this.daily,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() => {
        'city': city,
        'currentTemp': currentTemp,
        'highTemp': highTemp,
        'lowTemp': lowTemp,
        'weatherCode': weatherCode,
        'condition': condition,
        'humidity': humidity,
        'windKmh': windKmh,
        'hourly': hourly.map((e) => e.toJson()).toList(),
        'daily': daily.map((e) => e.toJson()).toList(),
        'updatedAt': updatedAt.millisecondsSinceEpoch,
      };

  factory LiveWeatherData.fromJson(Map<String, dynamic> map) {
    final rawHourly = (map['hourly'] as List<dynamic>?) ?? [];
    final rawDaily = (map['daily'] as List<dynamic>?) ?? [];
    return LiveWeatherData(
      city: (map['city'] as String?) ?? 'Local Weather',
      currentTemp: (map['currentTemp'] as num?)?.round() ?? 24,
      highTemp: (map['highTemp'] as num?)?.round() ?? 28,
      lowTemp: (map['lowTemp'] as num?)?.round() ?? 18,
      weatherCode: (map['weatherCode'] as num?)?.toInt() ?? 1,
      condition: (map['condition'] as String?) ?? 'Clear',
      humidity: (map['humidity'] as num?)?.toInt() ?? 50,
      windKmh: (map['windKmh'] as num?)?.toDouble() ?? 8.0,
      hourly: rawHourly
          .whereType()
          .map((e) => HourlyWeather.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      daily: rawDaily
          .whereType()
          .map((e) => DailyWeather.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        (map['updatedAt'] as num?)?.toInt() ??
            DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }
}

class WeatherService {
  static const _cacheKey = 'cached_live_weather_v1';

  static String describeCode(int code) {
    if (code == 0) return 'Clear Sky';
    if (code == 1 || code == 2) return 'Partly Cloudy';
    if (code == 3) return 'Cloudy';
    if (code == 45 || code == 48) return 'Foggy';
    if (code >= 51 && code <= 67) return 'Rain';
    if (code >= 71 && code <= 77) return 'Snow';
    if (code >= 80 && code <= 82) return 'Showers';
    if (code >= 95) return 'Thunderstorm';
    return 'Fair';
  }

  static Future<LiveWeatherData?> loadCached() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return LiveWeatherData.fromJson(decoded);
      }
    } catch (_) {}
    return null;
  }

  static Future<LiveWeatherData?> fetchLiveWeather({
    bool requestPermission = false,
  }) async {
    double lat = 22.3039;
    double lon = 70.8022;
    String city = 'Local';

    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied && requestPermission) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.always ||
          perm == LocationPermission.whileInUse) {
        final pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.low,
            timeLimit: Duration(seconds: 6),
          ),
        );
        lat = pos.latitude;
        lon = pos.longitude;
      }
    } catch (_) {}

    // Resolve city name via Open-Meteo / BigDataCloud free reverse geocode
    try {
      final geoUri = Uri.parse(
        'https://api.bigdatacloud.net/data/reverse-geocode-client?latitude=$lat&longitude=$lon&localityLanguage=en',
      );
      final geoRes = await http.get(geoUri).timeout(const Duration(seconds: 6));
      if (geoRes.statusCode == 200) {
        final data = jsonDecode(geoRes.body);
        if (data is Map) {
          final loc = (data['city'] as String?)?.trim();
          final locality = (data['locality'] as String?)?.trim();
          final region = (data['principalSubdivision'] as String?)?.trim();
          if (loc != null && loc.isNotEmpty) {
            city = loc;
          } else if (locality != null && locality.isNotEmpty) {
            city = locality;
          } else if (region != null && region.isNotEmpty) {
            city = region;
          }
        }
      }
    } catch (_) {}

    try {
      final uri = Uri.parse(
        'https://api.open-meteo.com/v1/forecast'
        '?latitude=$lat&longitude=$lon'
        '&current=temperature_2m,relative_humidity_2m,weather_code,wind_speed_10m'
        '&hourly=temperature_2m,weather_code'
        '&daily=weather_code,temperature_2m_max,temperature_2m_min'
        '&timezone=auto&forecast_days=7',
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return await loadCached();

      final json = jsonDecode(res.body) as Map<String, dynamic>;
      final current = (json['current'] as Map<String, dynamic>?) ?? {};
      final hourlyMap = (json['hourly'] as Map<String, dynamic>?) ?? {};
      final dailyMap = (json['daily'] as Map<String, dynamic>?) ?? {};

      final currentTemp = ((current['temperature_2m'] as num?) ?? 24).round();
      final code = ((current['weather_code'] as num?) ?? 1).toInt();
      final humidity = ((current['relative_humidity_2m'] as num?) ?? 50).round();
      final wind = ((current['wind_speed_10m'] as num?) ?? 8.0).toDouble();

      final hTimes = (hourlyMap['time'] as List<dynamic>?) ?? [];
      final hTemps = (hourlyMap['temperature_2m'] as List<dynamic>?) ?? [];
      final hCodes = (hourlyMap['weather_code'] as List<dynamic>?) ?? [];

      final now = DateTime.now();
      final hourly = <HourlyWeather>[];
      for (var i = 0; i < hTimes.length && hourly.length < 8; i++) {
        final dt = DateTime.tryParse(hTimes[i].toString());
        if (dt == null || dt.isBefore(now.subtract(const Duration(minutes: 45)))) {
          continue;
        }
        final label = hourly.isEmpty
            ? 'Now'
            : '${dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour)}${dt.hour >= 12 ? "PM" : "AM"}';
        hourly.add(
          HourlyWeather(
            hourLabel: label,
            temp: ((hTemps[i] as num?) ?? currentTemp).round(),
            code: ((hCodes[i] as num?) ?? code).toInt(),
          ),
        );
      }

      final dTimes = (dailyMap['time'] as List<dynamic>?) ?? [];
      final dMax = (dailyMap['temperature_2m_max'] as List<dynamic>?) ?? [];
      final dMin = (dailyMap['temperature_2m_min'] as List<dynamic>?) ?? [];
      final dCodes = (dailyMap['weather_code'] as List<dynamic>?) ?? [];

      const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      final daily = <DailyWeather>[];
      for (var i = 0; i < dTimes.length && i < 7; i++) {
        final dt = DateTime.tryParse(dTimes[i].toString());
        final dayLabel = i == 0
            ? 'Today'
            : (dt != null ? weekdays[dt.weekday - 1] : 'Day');
        daily.add(
          DailyWeather(
            dayLabel: dayLabel,
            minTemp: ((dMin[i] as num?) ?? currentTemp - 4).round(),
            maxTemp: ((dMax[i] as num?) ?? currentTemp + 4).round(),
            code: ((dCodes[i] as num?) ?? code).toInt(),
          ),
        );
      }

      final result = LiveWeatherData(
        city: city,
        currentTemp: currentTemp,
        highTemp: daily.isNotEmpty ? daily.first.maxTemp : currentTemp + 3,
        lowTemp: daily.isNotEmpty ? daily.first.minTemp : currentTemp - 4,
        weatherCode: code,
        condition: describeCode(code),
        humidity: humidity,
        windKmh: wind,
        hourly: hourly,
        daily: daily,
        updatedAt: DateTime.now(),
      );

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, jsonEncode(result.toJson()));
      return result;
    } catch (_) {
      return await loadCached();
    }
  }
}
