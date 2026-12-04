import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/mobile_survey.dart';
import 'timed_cache.dart';
import 'api_endpoint.dart';

class SentimentSurveyService {
  static final _cache = TimedCache<List<MobileSurvey>>(
    const Duration(minutes: 2),
  );
  final String baseUrl;
  final http.Client? _client;

  SentimentSurveyService({required this.baseUrl, http.Client? client})
    : _client = client;

  Uri _surveyUrl({String? surveyId}) {
    final root = ApiEndpoint.build(baseUrl, 'sentiment-pulse/public-surveys');
    if (surveyId == null) {
      return root.replace(queryParameters: {'platform': 'mobile'});
    }
    return root.replace(
      pathSegments: [...root.pathSegments, surveyId, 'responses'],
    );
  }

  Future<List<MobileSurvey>> fetchPublicSurveys({bool forceRefresh = false}) {
    if (_client != null) return _fetchPublicSurveys();
    return _cache.get(baseUrl, _fetchPublicSurveys, forceRefresh: forceRefresh);
  }

  Future<List<MobileSurvey>> _fetchPublicSurveys() async {
    final client = _client ?? http.Client();
    late final http.Response response;
    try {
      response = await client
          .get(_surveyUrl(), headers: {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 12));
    } finally {
      if (_client == null) client.close();
    }

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);

      if (decoded is List) {
        return List.unmodifiable(
          decoded.whereType<Map>().map(
            (item) => MobileSurvey.fromJson(Map<String, dynamic>.from(item)),
          ),
        );
      }

      return [];
    }

    throw Exception('Failed to load public surveys: ${response.statusCode}');
  }

  Future<void> submitSurveyResponse({
    required String surveyId,
    required Map<String, dynamic> answers,
    String? region,
    String? userId,
    String? accessToken,
    Map<String, dynamic>? userLocation,
    Map<String, dynamic>? metadata,
  }) async {
    final visitorId = await _getVisitorId();

    final payload = {
      "answers": answers,
      "platform": "mobile",
      "visitorId": visitorId,
      "userId": userId,
      "userLocation": userLocation ?? {},
      "region": region,
      "metadata": metadata ?? {},
    };

    final token = accessToken?.trim() ?? '';
    final client = _client ?? http.Client();
    late final http.Response response;
    try {
      response = await client
          .post(
            _surveyUrl(surveyId: surveyId),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              if (token.isNotEmpty) 'Authorization': 'Bearer $token',
            },
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 12));
    } finally {
      if (_client == null) client.close();
    }

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception(
        'Failed to submit survey response: HTTP ${response.statusCode}',
      );
    }
    _cache.clear();
  }

  Future<String> _getVisitorId() async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getString("healthph_survey_visitor_id");

    if (existing != null && existing.isNotEmpty) {
      return existing;
    }

    final randomValue = Random().nextInt(999999).toString().padLeft(6, '0');
    final visitorId =
        "mobile-${DateTime.now().microsecondsSinceEpoch}-$randomValue";
    await prefs.setString("healthph_survey_visitor_id", visitorId);
    return visitorId;
  }
}
