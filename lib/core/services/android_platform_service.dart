import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../theme/hbkg_style.dart';

/// Permission descriptor providing friendly names and acoustic field rationale.
class AndroidPermissionInfo {
  final String permission;
  final String friendlyName;
  final int minApi;
  final String description;
  final String rationale;
  final bool isMandatory;
  final IconData icon;

  const AndroidPermissionInfo({
    required this.permission,
    required this.friendlyName,
    required this.minApi,
    required this.description,
    required this.rationale,
    required this.isMandatory,
    required this.icon,
  });

  bool isApplicable(int currentApi) => currentApi >= minApi;
}

/// Central service managing Android SDK version detection, feature gating,
/// permissions rationales, and graceful degradation across Android 10-15 (API 29-35).
class AndroidPlatformService {
  // Test injection override for SDK integer
  static int? _overrideSdkInt;
  static bool? _overrideIsAndroid;

  /// Sets mock values for unit and widget testing.
  @visibleForTesting
  static void setMockEnvironment({int? sdkInt, bool? isAndroid}) {
    _overrideSdkInt = sdkInt;
    _overrideIsAndroid = isAndroid;
  }

  /// Resets test injection overrides.
  @visibleForTesting
  static void resetMockEnvironment() {
    _overrideSdkInt = null;
    _overrideIsAndroid = null;
  }

  /// Whether the host application is currently running on Android.
  static bool get isAndroid {
    if (_overrideIsAndroid != null) return _overrideIsAndroid!;
    if (kIsWeb) return false;
    return Platform.isAndroid;
  }

  /// The Android SDK integer (e.g. 29 for Android 10, 34 for Android 14).
  /// In non-Android environments, defaults to 0.
  static int get sdkInt {
    if (_overrideSdkInt != null) return _overrideSdkInt!;
    if (!isAndroid) return 0;
    // Default modern target baseline (Android 14 / API 34) when running on device without platform channel query
    return 34;
  }

  /// Human-readable OS and platform description.
  static String get platformDescription {
    if (!isAndroid) {
      if (kIsWeb) return 'Web Browser Runtime';
      if (Platform.isWindows) return 'Windows Workstation (x86_64)';
      if (Platform.isLinux) return 'Linux Workstation';
      if (Platform.isMacOS) return 'macOS Workstation';
      return 'Desktop Workstation';
    }

    final api = sdkInt;
    if (api >= 35) return 'Android 15 (Vanilla Ice Cream, API 35)';
    if (api == 34) return 'Android 14 (Upside Down Cake, API 34)';
    if (api == 33) return 'Android 13 (Tiramisu, API 33)';
    if (api == 32) return 'Android 12L (API 32)';
    if (api == 31) return 'Android 12 (Snow Cone, API 31)';
    if (api == 30) return 'Android 11 (Red Velvet Cake, API 30)';
    if (api == 29) return 'Android 10 (Queen Cake, API 29)';
    return 'Android (Legacy API $api)';
  }

  // ==========================================
  // Android Version Gating Checks (API 29-35)
  // ==========================================

  /// Android 10+ (API 29+): Scoped storage, dark theme baseline, and TLS 1.3.
  static bool get isAtLeastAndroid10 => isAndroid && sdkInt >= 29;

  /// Android 11+ (API 30+): One-time permissions and wireless debugging.
  static bool get isAtLeastAndroid11 => isAndroid && sdkInt >= 30;

  /// Android 12+ (API 31+): Material You / Dynamic Colors and precise vs approximate location.
  static bool get isAtLeastAndroid12 => isAndroid && sdkInt >= 31;

  /// Android 13+ (API 33+): NEARBY_WIFI_DEVICES and POST_NOTIFICATIONS runtime permissions.
  static bool get isAtLeastAndroid13 => isAndroid && sdkInt >= 33;

  /// Android 14+ (API 34+): Selected photos access and non-linear font scaling.
  static bool get isAtLeastAndroid14 => isAndroid && sdkInt >= 34;

  /// Android 15+ (API 35+): Edge-to-edge layout enforcement and Private Space.
  static bool get isAtLeastAndroid15 => isAndroid && sdkInt >= 35;

  // ==========================================
  // Feature Support Capabilities
  // ==========================================

  /// Material You Dynamic Theming is supported on Android 12+ (API 31+).
  static bool get isDynamicColorSupported => isAtLeastAndroid12;

  /// Direct Wi-Fi Access Point discovery without location tracking (Android 13+).
  static bool get isNearbyWifiDevicesSupported => isAtLeastAndroid13;

  /// System notification permission prompt (Android 13+).
  static bool get isPostNotificationsSupported => isAtLeastAndroid13;

  /// Returns clear, audible field guidance for version-dependent features.
  static String getFeatureGuidance(String featureKey) {
    switch (featureKey) {
      case 'dynamic_color':
        return isDynamicColorSupported
            ? 'Dynamic Color (Material You) active and aligned with Android system palette.'
            : 'Dynamic Color requires Android 12 or newer (API 31+). Active palette: HBKG High-Contrast.';

      case 'nearby_wifi':
        return isNearbyWifiDevicesSupported
            ? 'Nearby Wi-Fi Devices active: Discovers HBK 2255 AP without location tracking.'
            : 'Android 10–12 utilizes Location Services for Wi-Fi SSID discovery without tracking.';

      case 'notifications':
        return isPostNotificationsSupported
            ? 'Notification permissions enabled for acoustic integration and export complete alerts.'
            : 'Notifications enabled automatically on Android 10–12.';

      case 'wake_lock':
        return 'Screen Wake Lock keeps the mobile display illuminated during long tripod monitoring.';

      case 'gps_geotag':
        return 'Fine Location injects high-precision GPS coordinates into Web-XI Slot 1 metadata.';

      default:
        return 'Standard acoustic measurement capability active.';
    }
  }

  // ==========================================
  // Registered Android Field Permissions
  // ==========================================

  /// Complete list of Android permissions registered for HBKG Field Companion.
  static List<AndroidPermissionInfo> getRegisteredPermissions() {
    return const [
      AndroidPermissionInfo(
        permission: 'android.permission.INTERNET',
        friendlyName: 'Network Communication (HTTP / WebSocket)',
        minApi: 1,
        description: 'Direct REST and live binary frame streaming with physical SLM hardware.',
        rationale: 'Mandatory for communicating with HBK 2255 / B&K 2245 instrument over Wi-Fi AP or field LAN.',
        isMandatory: true,
        icon: Icons.wifi,
      ),
      AndroidPermissionInfo(
        permission: 'android.permission.ACCESS_NETWORK_STATE',
        friendlyName: 'Network State & Connectivity',
        minApi: 1,
        description: 'Detects active Wi-Fi, Ethernet, and Mobile Hotspot gateway interfaces.',
        rationale: 'Used by the Subnet Scanner to discover SLM IP addresses across local interfaces.',
        isMandatory: true,
        icon: Icons.network_check,
      ),
      AndroidPermissionInfo(
        permission: 'android.permission.NEARBY_WIFI_DEVICES',
        friendlyName: 'Nearby Wi-Fi Devices (Android 13+)',
        minApi: 33,
        description: 'Detects and pairs directly with instrument built-in Access Point (SSID: HBK 2255).',
        rationale: 'Allows connecting to the SLM without requesting physical GPS location on Android 13+.',
        isMandatory: false,
        icon: Icons.wifi_find,
      ),
      AndroidPermissionInfo(
        permission: 'android.permission.ACCESS_FINE_LOCATION',
        friendlyName: 'Precise GPS Location',
        minApi: 1,
        description: 'Acquires latitude, longitude, and elevation coordinates for field surveys.',
        rationale: 'Enables 1-tap geolocation injection into Web-XI Metadata Slot 1 for ISO 1996 audit compliance.',
        isMandatory: false,
        icon: Icons.gps_fixed,
      ),
      AndroidPermissionInfo(
        permission: 'android.permission.WAKE_LOCK',
        friendlyName: 'Screen Wake Lock & Keep-Awake',
        minApi: 1,
        description: 'Prevents the mobile device screen from sleeping during long acoustic measurements.',
        rationale: 'Essential for tripod field monitoring and continuous LCD frame streaming.',
        isMandatory: false,
        icon: Icons.screen_lock_portrait,
      ),
      AndroidPermissionInfo(
        permission: 'android.permission.POST_NOTIFICATIONS',
        friendlyName: 'Notification Alerts (Android 13+)',
        minApi: 33,
        description: 'Dispatches measurement completion and file export status notifications.',
        rationale: 'Alerts the consultant when an automated integration interval finishes in the background.',
        isMandatory: false,
        icon: Icons.notifications_active_outlined,
      ),
    ];
  }

  // ==========================================
  // Interactive Permissions Modal Sheet
  // ==========================================

  /// Displays an informative modal bottom sheet explaining the application permissions.
  static void showAndroidPermissionsModal(BuildContext context) {
    final permissions = getRegisteredPermissions();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currentApi = sdkInt;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.75,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          builder: (ctx, scrollController) {
            return Container(
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF13171F) : Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Column(
                children: [
                  // Drag Handle Pill
                  Center(
                    child: Container(
                      margin: const EdgeInsets.only(top: 10, bottom: 8),
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white24 : Colors.black26,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),

                  // Header
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: HbkgColors.greenLive.withValues(alpha: 0.15),
                          child: const Icon(Icons.security, color: HbkgColors.greenLive, size: 20),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Android Platform & Permissions',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                              ),
                              Text(
                                platformDescription,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: HbkgColors.adaptiveTextSecondary(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, size: 20),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),

                  // Permissions List
                  Expanded(
                    child: ListView.separated(
                      controller: scrollController,
                      padding: const EdgeInsets.all(16.0),
                      itemCount: permissions.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (ctx, index) {
                        final p = permissions[index];
                        final isApplicable = isAndroid ? p.isApplicable(currentApi) : true;

                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isDark ? Colors.white.withValues(alpha: 0.03) : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isDark ? Colors.white10 : const Color(0xFFE2E8F0),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CircleAvatar(
                                radius: 16,
                                backgroundColor: isApplicable
                                    ? HbkgColors.greenLive.withValues(alpha: 0.15)
                                    : Colors.grey.withValues(alpha: 0.15),
                                child: Icon(
                                  p.icon,
                                  size: 16,
                                  color: isApplicable ? HbkgColors.greenLive : Colors.grey,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            p.friendlyName,
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                          ),
                                        ),
                                        if (p.isMandatory)
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                            decoration: BoxDecoration(
                                              color: HbkgColors.greenDark.withValues(alpha: 0.15),
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: const Text('REQUIRED',
                                                style: TextStyle(
                                                    fontSize: 9,
                                                    fontWeight: FontWeight.bold,
                                                    color: HbkgColors.greenLive)),
                                          )
                                        else
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                            decoration: BoxDecoration(
                                              color: Colors.white10,
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: Text(p.minApi > 1 ? 'API ${p.minApi}+' : 'OPTIONAL',
                                                style: const TextStyle(
                                                    fontSize: 9,
                                                    fontWeight: FontWeight.bold,
                                                    color: Colors.white70)),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      p.description,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: HbkgColors.adaptiveTextSecondary(context),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Acoustic Rationale: ${p.rationale}',
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        fontStyle: FontStyle.italic,
                                        color: HbkgColors.greenLive,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),

                  // Privacy Safeguard Banner
                  Container(
                    margin: const EdgeInsets.all(16.0),
                    padding: const EdgeInsets.all(12.0),
                    decoration: BoxDecoration(
                      color: HbkgColors.greenDark.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: HbkgColors.greenDark.withValues(alpha: 0.3)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.verified_user_outlined, color: HbkgColors.greenLive, size: 20),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Strict Acoustic Privacy: All communications occur directly with the physical SLM over local Wi-Fi or USB. Zero cloud telemetry or external location tracking.',
                            style: TextStyle(fontSize: 11, color: Colors.white70),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
