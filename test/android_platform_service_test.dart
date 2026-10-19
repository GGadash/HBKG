import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hbkg/app.dart';
import 'package:hbkg/core/services/android_platform_service.dart';
import 'package:hbkg/features/settings/settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'hbkg_disclaimer_accepted_v1': true});
    AndroidPlatformService.resetMockEnvironment();
  });

  tearDown(() {
    AndroidPlatformService.resetMockEnvironment();
  });

  group('Milestone 10: Android Platform Services, Permissions & Version Gating Tests', () {
    test('Non-Android / Desktop Host platform identification', () {
      AndroidPlatformService.setMockEnvironment(isAndroid: false, sdkInt: 0);

      expect(AndroidPlatformService.isAndroid, isFalse);
      expect(AndroidPlatformService.sdkInt, equals(0));
      expect(AndroidPlatformService.isAtLeastAndroid10, isFalse);
      expect(AndroidPlatformService.isAtLeastAndroid12, isFalse);
      expect(AndroidPlatformService.isAtLeastAndroid13, isFalse);
      expect(AndroidPlatformService.platformDescription, contains('Workstation'));
    });

    test('Android 10 (API 29) Baseline capability gating and fallback messages', () {
      AndroidPlatformService.setMockEnvironment(isAndroid: true, sdkInt: 29);

      expect(AndroidPlatformService.isAndroid, isTrue);
      expect(AndroidPlatformService.sdkInt, equals(29));
      expect(AndroidPlatformService.isAtLeastAndroid10, isTrue);
      expect(AndroidPlatformService.isAtLeastAndroid11, isFalse);
      expect(AndroidPlatformService.isAtLeastAndroid12, isFalse);
      expect(AndroidPlatformService.isAtLeastAndroid13, isFalse);
      expect(AndroidPlatformService.platformDescription, equals('Android 10 (Queen Cake, API 29)'));

      // Dynamic colors not available on Android 10
      expect(AndroidPlatformService.isDynamicColorSupported, isFalse);
      expect(AndroidPlatformService.getFeatureGuidance('dynamic_color'), contains('requires Android 12 or newer'));

      // Nearby Wi-Fi Devices fallback to Location services
      expect(AndroidPlatformService.isNearbyWifiDevicesSupported, isFalse);
      expect(AndroidPlatformService.getFeatureGuidance('nearby_wifi'), contains('Location Services'));
    });

    test('Android 12 (API 31) Material You Dynamic Theming gating', () {
      AndroidPlatformService.setMockEnvironment(isAndroid: true, sdkInt: 31);

      expect(AndroidPlatformService.isAtLeastAndroid10, isTrue);
      expect(AndroidPlatformService.isAtLeastAndroid11, isTrue);
      expect(AndroidPlatformService.isAtLeastAndroid12, isTrue);
      expect(AndroidPlatformService.isAtLeastAndroid13, isFalse);
      expect(AndroidPlatformService.platformDescription, equals('Android 12 (Snow Cone, API 31)'));

      // Dynamic color is supported
      expect(AndroidPlatformService.isDynamicColorSupported, isTrue);
      expect(AndroidPlatformService.getFeatureGuidance('dynamic_color'), contains('Material You'));
    });

    test('Android 13 (API 33) Runtime Permissions gating', () {
      AndroidPlatformService.setMockEnvironment(isAndroid: true, sdkInt: 33);

      expect(AndroidPlatformService.isAtLeastAndroid13, isTrue);
      expect(AndroidPlatformService.isNearbyWifiDevicesSupported, isTrue);
      expect(AndroidPlatformService.isPostNotificationsSupported, isTrue);
      expect(AndroidPlatformService.platformDescription, equals('Android 13 (Tiramisu, API 33)'));

      // Guidance reflects native Android 13 capabilities
      expect(AndroidPlatformService.getFeatureGuidance('nearby_wifi'), contains('without location tracking'));
      expect(AndroidPlatformService.getFeatureGuidance('notifications'), contains('Notification permissions enabled'));
    });

    test('Android 14 (API 34) & Android 15 (API 35) platform descriptions', () {
      AndroidPlatformService.setMockEnvironment(isAndroid: true, sdkInt: 34);
      expect(AndroidPlatformService.isAtLeastAndroid14, isTrue);
      expect(AndroidPlatformService.isAtLeastAndroid15, isFalse);
      expect(AndroidPlatformService.platformDescription, equals('Android 14 (Upside Down Cake, API 34)'));

      AndroidPlatformService.setMockEnvironment(isAndroid: true, sdkInt: 35);
      expect(AndroidPlatformService.isAtLeastAndroid14, isTrue);
      expect(AndroidPlatformService.isAtLeastAndroid15, isTrue);
      expect(AndroidPlatformService.platformDescription, equals('Android 15 (Vanilla Ice Cream, API 35)'));
    });

    test('Registered permissions catalog integrity and applicability', () {
      final permissions = AndroidPlatformService.getRegisteredPermissions();

      expect(permissions.length, equals(6));
      expect(permissions.any((p) => p.permission == 'android.permission.INTERNET'), isTrue);
      expect(permissions.any((p) => p.permission == 'android.permission.ACCESS_NETWORK_STATE'), isTrue);
      expect(permissions.any((p) => p.permission == 'android.permission.NEARBY_WIFI_DEVICES'), isTrue);
      expect(permissions.any((p) => p.permission == 'android.permission.ACCESS_FINE_LOCATION'), isTrue);
      expect(permissions.any((p) => p.permission == 'android.permission.WAKE_LOCK'), isTrue);
      expect(permissions.any((p) => p.permission == 'android.permission.POST_NOTIFICATIONS'), isTrue);

      for (final p in permissions) {
        expect(p.friendlyName.isNotEmpty, isTrue);
        expect(p.description.isNotEmpty, isTrue);
        expect(p.rationale.isNotEmpty, isTrue);
      }

      // Check applicability on API 29 vs API 33
      final nearbyWifi = permissions.firstWhere((p) => p.permission == 'android.permission.NEARBY_WIFI_DEVICES');
      expect(nearbyWifi.isApplicable(29), isFalse);
      expect(nearbyWifi.isApplicable(33), isTrue);
      expect(nearbyWifi.isApplicable(34), isTrue);
    });

    testWidgets('Settings Screen renders Android Platform & Field Permissions card',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      AndroidPlatformService.setMockEnvironment(isAndroid: true, sdkInt: 34);

      await tester.pumpWidget(const HbkgApp(initialIndex: 10));
      await tester.pumpAndSettle();

      expect(find.byType(SettingsScreen), findsOneWidget);

      // Scroll to Android Platform Card
      final settingsScrollable = find.descendant(of: find.byType(SettingsScreen), matching: find.byType(Scrollable)).first;
      final androidCardTitle = find.text('Android Platform & Field Permissions');
      await tester.scrollUntilVisible(androidCardTitle, 200, scrollable: settingsScrollable);
      expect(androidCardTitle, findsOneWidget);

      // Verify platform description & feature pills
      expect(find.text('Android 14 (Upside Down Cake, API 34)'), findsOneWidget);
      expect(find.text('Dynamic Colors: '), findsOneWidget);
      expect(find.text('Nearby Wi-Fi: '), findsOneWidget);
      expect(find.text('Notifications: '), findsOneWidget);
      expect(find.text('Wake Lock: '), findsOneWidget);

      // Verify Permissions Hub button
      final hubButton = find.widgetWithText(FilledButton, 'Permissions Hub');
      expect(hubButton, findsOneWidget);
    });

    testWidgets('Tapping Permissions Hub opens modal sheet with rationales and privacy safeguards',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      AndroidPlatformService.setMockEnvironment(isAndroid: true, sdkInt: 34);

      await tester.pumpWidget(const HbkgApp(initialIndex: 10));
      await tester.pumpAndSettle();

      // Scroll to Permissions Hub button
      final settingsScrollable = find.descendant(of: find.byType(SettingsScreen), matching: find.byType(Scrollable)).first;
      final hubButton = find.widgetWithText(FilledButton, 'Permissions Hub');
      await tester.scrollUntilVisible(hubButton, 200, scrollable: settingsScrollable);
      await tester.tap(hubButton);
      await tester.pumpAndSettle();

      // Verify Modal Bottom Sheet is open
      expect(find.text('Android Platform & Permissions'), findsOneWidget);
      expect(find.textContaining('Network Communication'), findsOneWidget);
      expect(find.textContaining('Strict Acoustic Privacy'), findsOneWidget);

      final modalScrollable = find.descendant(
        of: find.byType(DraggableScrollableSheet),
        matching: find.byType(Scrollable),
      ).first;
      await tester.scrollUntilVisible(find.textContaining('Nearby Wi-Fi Devices'), 100, scrollable: modalScrollable);
      expect(find.textContaining('Nearby Wi-Fi Devices'), findsOneWidget);

      // Close modal
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
      expect(find.text('Strict Acoustic Privacy'), findsNothing);
    });
  });
}
