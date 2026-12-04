import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/mobile_alert.dart';
import 'timed_cache.dart';
import 'api_endpoint.dart';

class MobileAlertAuthenticationException implements Exception {
  final String message;

  const MobileAlertAuthenticationException(this.message);

  @override
  String toString() => message;
}

class MobileAlertService {
  static final _inboxCache = TimedCache<MobileAlertsPage>(
    const Duration(seconds: 30),
  );
  final String baseUrl;

  const MobileAlertService({required this.baseUrl});

  Future<MobileAlertsPage> fetchAlerts({
    int limit = 20,
    String? cursor,
    String? accessToken,
  }) {
    if (accessToken == null || accessToken.trim().isEmpty) {
      throw const MobileAlertAuthenticationException(
        "Sign in with a registered account to view alerts.",
      );
    }
    final token = accessToken.trim();
    final key = '${baseUrl.hashCode}|${token.hashCode}|$limit|${cursor ?? ''}';
    return _inboxCache.get(
      key,
      () => _fetchAlerts(limit: limit, cursor: cursor, token: token),
    );
  }

  Future<MobileAlertsPage> _fetchAlerts({
    required int limit,
    required String? cursor,
    required String token,
  }) async {
    final query = <String, String>{"limit": limit.clamp(1, 100).toString()};

    if (cursor != null && cursor.trim().isNotEmpty) {
      query["cursor"] = cursor.trim();
    }

    final headers = <String, String>{"Accept": "application/json"};

    headers["Authorization"] = "Bearer $token";

    final uri = ApiEndpoint.build(
      baseUrl,
      'mobile/alerts',
      queryParameters: query,
    );

    final response = await http
        .get(uri, headers: headers)
        .timeout(const Duration(seconds: 12));

    if (response.statusCode == 200) {
      return MobileAlertsPage.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    if (response.statusCode == 401) {
      throw const MobileAlertAuthenticationException(
        "Your session has expired. Please sign in again.",
      );
    }

    throw Exception(
      "Failed to load mobile alerts (${response.statusCode}): ${response.body}",
    );
  }

  Future<MobileAlert> fetchAlert({
    required String alertId,
    required String? accessToken,
  }) async {
    final response = await http
        .get(
          ApiEndpoint.build(baseUrl, 'mobile/alerts/$alertId'),
          headers: _authenticatedHeaders(accessToken),
        )
        .timeout(const Duration(seconds: 12));

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      return MobileAlert.fromJson(
        Map<String, dynamic>.from(decoded["item"] as Map),
      );
    }

    _throwForResponse(response);
  }

  Future<MobileAlertReadResult> markAlertRead({
    required String alertId,
    required String? accessToken,
  }) async {
    final response = await http
        .patch(
          ApiEndpoint.build(baseUrl, 'mobile/alerts/$alertId/read'),
          headers: _authenticatedHeaders(accessToken),
          body: "{}",
        )
        .timeout(const Duration(seconds: 12));

    if (response.statusCode == 200) {
      invalidateAlerts(accessToken: accessToken);
      return MobileAlertReadResult.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    _throwForResponse(response);
  }

  void invalidateAlerts({String? accessToken}) {
    final token = accessToken?.trim();
    if (token == null || token.isEmpty) {
      _inboxCache.clear();
      return;
    }
    final prefix = '${baseUrl.hashCode}|${token.hashCode}|';
    _inboxCache.invalidateWhere((key) => key.startsWith(prefix));
  }

  Map<String, String> _authenticatedHeaders(String? accessToken) {
    final token = accessToken?.trim() ?? "";
    if (token.isEmpty) {
      throw const MobileAlertAuthenticationException(
        "Sign in with a registered account to view alerts.",
      );
    }

    return {
      "Accept": "application/json",
      "Content-Type": "application/json",
      "Authorization": "Bearer $token",
    };
  }

  Never _throwForResponse(http.Response response) {
    if (response.statusCode == 401) {
      throw const MobileAlertAuthenticationException(
        "Your session has expired. Please sign in again.",
      );
    }

    throw Exception(
      "Mobile alert request failed (${response.statusCode}): ${response.body}",
    );
  }
}
