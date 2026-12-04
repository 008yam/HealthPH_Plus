import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/weather_model.dart';
import 'api_config.dart';
import 'timed_cache.dart';
import 'api_endpoint.dart';

class WeatherService {
  static final _locationsCache = TimedCache<List<Map<String, String>>>(
    const Duration(hours: 24),
  );
  static final _readingCache = TimedCache<WeatherModel>(
    const Duration(minutes: 10),
  );

  final String baseUrl;

  WeatherService({this.baseUrl = ApiConfig.environmentalBaseUrl});

  Future<List<Map<String, String>>> getLocations() {
    return _locationsCache.get(baseUrl, _fetchLocations);
  }

  Future<List<Map<String, String>>> _fetchLocations() async {
    final url = ApiEndpoint.build(
      baseUrl,
      'mobile/environmental-data/locations',
    );
    final response = await http
        .get(url, headers: {'Accept': 'application/json'})
        .timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) {
      throw Exception('Environmental locations: HTTP ${response.statusCode}');
    }
    final body = jsonDecode(response.body);
    if (body is! Map<String, dynamic> || body['items'] is! List) {
      throw const FormatException('Invalid region catalog');
    }
    final result = <String, Map<String, String>>{};
    for (final item in body['items'] as List) {
      if (item is! Map<String, dynamic>) continue;
      final code = item['region'];
      final name = item['region_name'];
      final location = item['reference_location'];
      if (code is! String ||
          code.isEmpty ||
          name is! String ||
          location is! Map<String, dynamic> ||
          location['name'] is! String) {
        continue;
      }
      result[code] = {
        'code': code,
        'name': name,
        'city': location['name'] as String,
      };
    }
    if (result.isEmpty) throw const FormatException('No supported regions');
    return List.unmodifiable(result.values);
  }

  Future<WeatherModel> getWeather({String region = 'NCR'}) =>
      _fetch(region: region, airQuality: false);

  Future<WeatherModel> getAirQuality({String region = 'NCR'}) =>
      _fetch(region: region, airQuality: true);

  Future<WeatherModel> _fetch({
    required String region,
    required bool airQuality,
  }) async {
    final resource = airQuality ? 'air-quality' : 'weather';
    return _readingCache.get(
      '$baseUrl|$resource|$region',
      () => _fetchReading(
        region: region,
        resource: resource,
        airQuality: airQuality,
      ),
    );
  }

  Future<WeatherModel> _fetchReading({
    required String region,
    required String resource,
    required bool airQuality,
  }) async {
    final url = ApiEndpoint.build(
      baseUrl,
      'mobile/environmental-data/$resource',
      queryParameters: {'region': region},
    );

    // Both endpoints are public. No Authorization header is needed.
    final response = await http
        .get(url, headers: {'Accept': 'application/json'})
        .timeout(const Duration(seconds: 20));

    if (response.statusCode != 200) {
      throw Exception('Environmental $resource: HTTP ${response.statusCode}');
    }

    final json = jsonDecode(response.body);
    if (json is! Map<String, dynamic>) {
      throw const FormatException('Expected environmental response object');
    }

    return WeatherModel.fromJson(json, airQuality: airQuality);
  }
}
