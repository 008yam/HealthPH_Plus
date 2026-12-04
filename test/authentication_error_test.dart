import 'package:flutter_test/flutter_test.dart';
import 'package:healthphplus/login_page.dart';
import 'package:healthphplus/services/healthph_api_services.dart';
import 'package:healthphplus/services/profile_store.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const registrationProfile = UserProfile(
  fullName: 'Test User',
  email: 'person@example.test',
  roleId: 'user',
  role: 'User',
  language: 'English',
  regionCode: 'NCR',
  regionLabel: 'National Capital Region',
  province: 'Metro Manila',
  city: 'Manila',
  barangay: 'Barangay 1',
);

Future<MobileAuthenticationException> captureFailure(
  Future<Object?> Function() request,
) async {
  try {
    await request();
    fail('Expected authentication request to fail.');
  } on MobileAuthenticationException catch (error) {
    return error;
  }
}

void main() {
  test('registration conflict never exposes email existence', () async {
    final api = HealthPhApiService(
      baseUrl: 'https://example.test',
      client: MockClient(
        (_) async => http.Response('{"detail":"Email already exists"}', 409),
      ),
    );

    final error = await captureFailure(
      () => api.registerMobileUser(registrationProfile, 'Password1!'),
    );
    final message = friendlyAuthenticationError(error, registering: true);

    expect(error.failure, MobileAuthenticationFailure.rejectedRegistration);
    expect(message.toLowerCase(), isNot(contains('email')));
    expect(message.toLowerCase(), isNot(contains('already exists')));
  });

  test(
    'server failure is reported as unavailable, not duplicate email',
    () async {
      final api = HealthPhApiService(
        baseUrl: 'https://example.test',
        client: MockClient(
          (_) async => http.Response('Service Unavailable', 503),
        ),
      );

      final error = await captureFailure(
        () => api.registerMobileUser(registrationProfile, 'Password1!'),
      );
      final message = friendlyAuthenticationError(error, registering: true);

      expect(error.failure, MobileAuthenticationFailure.unavailable);
      expect(message, contains('temporarily unavailable'));
      expect(message.toLowerCase(), isNot(contains('email')));
    },
  );

  test('offline request produces a connection-specific message', () async {
    final api = HealthPhApiService(
      baseUrl: 'https://example.test',
      client: MockClient((_) async => throw http.ClientException('Offline')),
    );

    final error = await captureFailure(
      () => api.loginMobileUser(
        email: 'person@example.test',
        password: 'Password1!',
      ),
    );

    expect(error.failure, MobileAuthenticationFailure.network);
    expect(
      friendlyAuthenticationError(error, registering: false),
      contains('Unable to reach HealthPH+'),
    );
  });

  test(
    'login rejection does not identify email or password separately',
    () async {
      final api = HealthPhApiService(
        baseUrl: 'https://example.test',
        client: MockClient(
          (_) async => http.Response('{"detail":"Invalid credentials"}', 401),
        ),
      );

      final error = await captureFailure(
        () => api.loginMobileUser(
          email: 'person@example.test',
          password: 'Password1!',
        ),
      );
      final message = friendlyAuthenticationError(error, registering: false);

      expect(error.failure, MobileAuthenticationFailure.invalidCredentials);
      expect(message, 'Unable to sign in with those credentials.');
      expect(message.toLowerCase(), isNot(contains('email')));
      expect(message.toLowerCase(), isNot(contains('password')));
    },
  );

  test(
    'legacy duplicate text still maps to a generic registration failure',
    () {
      final message = friendlyAuthenticationError(
        Exception('Email already exists'),
        registering: true,
      );

      expect(message.toLowerCase(), isNot(contains('email')));
      expect(message.toLowerCase(), isNot(contains('already exists')));
    },
  );
}
