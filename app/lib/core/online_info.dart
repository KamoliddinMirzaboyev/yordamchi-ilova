import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:nlu/nlu.dart' show City;

/// The weather for one day.
class WeatherInfo {
  const WeatherInfo({
    required this.temp,
    required this.min,
    required this.max,
    required this.code,
    required this.rainChance,
    required this.windKmh,
  });

  /// Now (today) or the daytime high (tomorrow), in °C.
  final int temp;
  final int min;
  final int max;

  /// WMO weather code (0 clear ... 95 thunderstorm).
  final int code;

  /// Probability of rain or snow today/tomorrow, 0..100.
  final int rainChance;
  final int windKmh;
}

/// The only things the app takes from the internet: the weather and the exchange rates.
/// Nothing about the user is sent: only the city's coordinates (weather) or nothing (rates).
abstract interface class OnlineInfo {
  /// null when there is no connection or the service did not answer.
  Future<WeatherInfo?> weather(City city, int dayOffset);

  /// Central Bank of Uzbekistan rate: so'm for one unit of [code] (USD, EUR, ...). null = offline.
  Future<double?> rateToUzs(String code);
}

class HttpOnlineInfo implements OnlineInfo {
  static const _timeout = Duration(seconds: 6);
  Map<String, double>? _rates;
  DateTime? _ratesAt;

  Future<Object?> _getJson(Uri uri) async {
    final client = HttpClient()..connectionTimeout = _timeout;
    try {
      final request = await client.getUrl(uri).timeout(_timeout);
      final response = await request.close().timeout(_timeout);
      if (response.statusCode != 200) {
        return null;
      }
      final body = await response
          .transform(utf8.decoder)
          .join()
          .timeout(_timeout);
      return jsonDecode(body);
    } on Object {
      return null; // offline, DNS, timeout, bad answer: all the same for the user
    } finally {
      client.close(force: true);
    }
  }

  @override
  Future<WeatherInfo?> weather(City city, int dayOffset) async {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': city.lat.toStringAsFixed(4),
      'longitude': city.lon.toStringAsFixed(4),
      'current': 'temperature_2m,weather_code,wind_speed_10m',
      'daily': 'temperature_2m_max,temperature_2m_min,weather_code,precipitation_probability_max,wind_speed_10m_max',
      'timezone': 'Asia/Tashkent',
      'forecast_days': '2',
    });
    final json = await _getJson(uri);
    if (json is! Map) {
      return null;
    }
    try {
      final daily = json['daily'] as Map;
      final i = dayOffset.clamp(0, 1);
      final max = (daily['temperature_2m_max'] as List)[i] as num;
      final min = (daily['temperature_2m_min'] as List)[i] as num;
      final code = ((daily['weather_code'] as List)[i] as num).toInt();
      final rain =
          ((daily['precipitation_probability_max'] as List)[i] as num?)
              ?.toInt() ??
          0;
      final wind =
          ((daily['wind_speed_10m_max'] as List)[i] as num?)?.round() ?? 0;
      var temp = max.round();
      var weatherCode = code;
      if (i == 0) {
        final current = json['current'] as Map;
        temp = (current['temperature_2m'] as num).round();
        weatherCode = (current['weather_code'] as num).toInt();
      }
      return WeatherInfo(
        temp: temp,
        min: min.round(),
        max: max.round(),
        code: weatherCode,
        rainChance: rain,
        windKmh: wind,
      );
    } on Object {
      return null;
    }
  }

  @override
  Future<double?> rateToUzs(String code) async {
    if (code == 'UZS') {
      return 1;
    }
    final fresh =
        _ratesAt != null &&
        DateTime.now().difference(_ratesAt!) < const Duration(hours: 1);
    if (!fresh || _rates == null) {
      final json = await _getJson(
        Uri.https('cbu.uz', '/uz/arkhiv-kursov-valyut/json/'),
      );
      if (json is List) {
        final rates = <String, double>{};
        for (final e in json) {
          if (e is Map) {
            final rate = double.tryParse('${e['Rate']}');
            final nominal = double.tryParse('${e['Nominal']}') ?? 1;
            if (rate != null && e['Ccy'] is String) {
              rates[e['Ccy'] as String] = rate / nominal;
            }
          }
        }
        if (rates.isNotEmpty) {
          _rates = rates;
          _ratesAt = DateTime.now();
        }
      }
    }
    return _rates?[code];
  }
}
