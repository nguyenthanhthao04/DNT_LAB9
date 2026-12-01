import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

import 'location.dart';
import 'networking.dart';

/// API key của OpenWeatherMap, đọc từ biến `apiKey` trong file .env
/// (xem .env.example).
String get apiKey => dotenv.get('apiKey');

const String openWeatherMapURL =
    'https://api.openweathermap.org/data/2.5/weather';

const String geocodingURL = 'https://api.openweathermap.org/geo/1.0';

class WeatherData {
  const WeatherData({
    required this.cityName,
    required this.country,
    required this.conditionId,
    required this.description,
    required this.temperature,
    required this.feelsLike,
    required this.tempMin,
    required this.tempMax,
    required this.humidity,
    required this.windSpeed,
    required this.localTime,
  });

  factory WeatherData.fromJson(Map<String, dynamic> json) {
    final main = json['main'] as Map<String, dynamic>;
    final weather = (json['weather'] as List).first as Map<String, dynamic>;
    final dt = json['dt'] as int? ?? 0;
    final timezone = json['timezone'] as int? ?? 0;
    return WeatherData(
      cityName: json['name'] as String? ?? '',
      country:
          (json['sys'] as Map<String, dynamic>?)?['country'] as String? ?? '',
      conditionId: weather['id'] as int,
      description: weather['description'] as String,
      temperature: (main['temp'] as num).toDouble(),
      feelsLike: (main['feels_like'] as num? ?? main['temp'] as num).toDouble(),
      tempMin: (main['temp_min'] as num? ?? main['temp'] as num).toDouble(),
      tempMax: (main['temp_max'] as num? ?? main['temp'] as num).toDouble(),
      humidity: main['humidity'] as int? ?? 0,
      windSpeed:
          ((json['wind'] as Map<String, dynamic>?)?['speed'] as num? ?? 0)
              .toDouble(),
      localTime: DateTime.fromMillisecondsSinceEpoch(
        dt * 1000,
        isUtc: true,
      ).add(Duration(seconds: timezone)),
    );
  }

  final String cityName;
  final String country;
  final int conditionId;
  final String description;
  final double temperature;
  final double feelsLike;
  final double tempMin;
  final double tempMax;
  final int humidity;
  final double windSpeed;
  final DateTime localTime;

  WeatherData withPlace(String cityName, String country) => WeatherData(
    cityName: cityName,
    country: country,
    conditionId: conditionId,
    description: description,
    temperature: temperature,
    feelsLike: feelsLike,
    tempMin: tempMin,
    tempMax: tempMax,
    humidity: humidity,
    windSpeed: windSpeed,
    localTime: localTime,
  );

  String get place => country.isEmpty ? cityName : '$cityName, $country';

  String get localTimeText {
    final hour12 = localTime.hour % 12 == 0 ? 12 : localTime.hour % 12;
    final minute = localTime.minute.toString().padLeft(2, '0');
    final period = localTime.hour < 12 ? 'AM' : 'PM';
    return '$hour12:$minute $period';
  }
}

class WeatherModel {
  WeatherModel({this.client});

  final http.Client? client;

  Uri _buildUrl(String base, Map<String, String> query) => Uri.parse(base)
      .replace(queryParameters: {...query, 'appid': apiKey, 'units': 'metric'});

  Future<dynamic> _get(String base, Map<String, String> query) =>
      NetworkHelper(_buildUrl(base, query), client: client).getData();

  Future<WeatherData> _weatherAt(double lat, double lon) async {
    final json = await _get(openWeatherMapURL, {
      'lat': lat.toString(),
      'lon': lon.toString(),
    });
    return WeatherData.fromJson(json as Map<String, dynamic>);
  }

  Future<WeatherData> getCityWeather(String cityName) async {
    final places = await _get('$geocodingURL/direct', {
      'q': cityName,
      'limit': '1',
    }) as List;
    if (places.isEmpty) {
      throw ApiException(404, 'city not found');
    }
    final place = places.first as Map<String, dynamic>;
    final weather = await _weatherAt(
      (place['lat'] as num).toDouble(),
      (place['lon'] as num).toDouble(),
    );
    return weather.withPlace(
      place['name'] as String,
      place['country'] as String? ?? '',
    );
  }

  Future<WeatherData> getLocationWeather() async {
    final location = Location();
    await location.getCurrentLocation();
    final lat = location.latitude!;
    final lon = location.longitude!;
    final weather = await _weatherAt(lat, lon);
    try {
      final places = await _get('$geocodingURL/reverse', {
        'lat': lat.toString(),
        'lon': lon.toString(),
        'limit': '1',
      }) as List;
      if (places.isNotEmpty) {
        final place = places.first as Map<String, dynamic>;
        return weather.withPlace(
          place['name'] as String,
          place['country'] as String? ?? weather.country,
        );
      }
    } catch (_) {}
    return weather;
  }
}
