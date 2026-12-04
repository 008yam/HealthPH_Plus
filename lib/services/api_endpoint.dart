class ApiEndpoint {
  const ApiEndpoint._();

  static Uri build(
    String baseUrl,
    String endpoint, {
    Map<String, String>? queryParameters,
  }) {
    final base = Uri.parse(baseUrl);
    if (!const {'http', 'https'}.contains(base.scheme) || base.host.isEmpty) {
      throw const FormatException('Invalid API base URL');
    }

    var root = base.path.replaceFirst(RegExp(r'/+$'), '');
    if (!root.endsWith('/api')) root = '$root/api';
    final relative = endpoint.replaceFirst(RegExp(r'^/+'), '');
    return Uri(
      scheme: base.scheme,
      userInfo: base.userInfo,
      host: base.host,
      port: base.hasPort ? base.port : null,
      path: '$root/$relative',
      queryParameters: queryParameters?.isEmpty == false
          ? queryParameters
          : null,
    );
  }
}
