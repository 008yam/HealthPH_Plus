import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthphplus/data/app_taxonomy.dart';
import 'package:healthphplus/login_page.dart';
import 'package:healthphplus/pages/settings_page.dart';
import 'package:healthphplus/services/profile_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

UserProfile guestProfile() => const UserProfile(
  fullName: 'Guest User',
  email: AppTaxonomy.guestEmail,
  roleId: 'guest',
  role: 'Guest Tester',
  language: 'English',
  regionCode: '',
  regionLabel: '',
  province: '',
  city: '',
  barangay: '',
);

UserProfile registeredProfile() => const UserProfile(
  id: 'MUSER-000001',
  fullName: 'Registered User',
  email: 'registered@example.test',
  accessToken: 'token',
  roleId: 'citizen',
  role: 'Citizen',
  language: 'English',
  regionCode: 'NCR',
  regionLabel: 'National Capital Region',
  province: 'Metro Manila',
  city: 'Manila',
  barangay: 'Barangay 1',
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'coach_mark_seen_settings_profile_v5': true,
    });
    ProfileStore.instance.clearProfile();
  });

  tearDown(ProfileStore.instance.clearProfile);

  testWidgets('guest profile confirms before login without account section', (
    tester,
  ) async {
    ProfileStore.instance.saveProfile(guestProfile());
    await tester.pumpWidget(const MaterialApp(home: SettingsPage()));
    await tester.pump();

    expect(find.text('Account'), findsNothing);
    expect(find.text('Proceed to Login'), findsNothing);
    expect(find.text('Logout'), findsNothing);

    await tester.tap(find.text('Guest User'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Proceed to Login'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(LoginPage), findsOneWidget);
    expect(ProfileStore.instance.profile, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('registered profile keeps logout action', (tester) async {
    ProfileStore.instance.saveProfile(registeredProfile());
    await tester.pumpWidget(const MaterialApp(home: SettingsPage()));
    await tester.pump();

    expect(find.text('Logout'), findsOneWidget);
    expect(find.text('Proceed to Login'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
