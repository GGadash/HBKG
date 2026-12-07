import 'dart:async';
import '../network/webxi_client.dart';

/// Observed physical display state of the SLM hardware
enum DisplayPhysicalState {
  awake,
  asleep,
  unknown,
}

/// Requested display action
enum DisplayAction {
  screenOn,
  screenOff,
}

/// Execution status of the display control action
enum DisplayActionStatus {
  idle,
  sending,
  requestedUnverified,
  confirmed,
  unsupported,
  failed,
  disconnected,
}

/// Underlying control method detected or used
enum DisplayControlMethod {
  documentedDirectApi,
  documentedSetting,
  virtualSimulation,
  unsupported,
}

/// Capability report for SLM physical display control
class SlmDisplayCapability {
  final bool canWakeDirectly;
  final bool canSleepDirectly;
  final bool canConfigurePowerDisplayOff;
  final bool canReadPhysicalDisplayState;
  final DisplayControlMethod method;
  final int? currentPowerDisplayOffMinutes;
  final String? firmwareVersion;
  final String? firmwareVariant;
  final String? documentationReference;

  const SlmDisplayCapability({
    required this.canWakeDirectly,
    required this.canSleepDirectly,
    required this.canConfigurePowerDisplayOff,
    required this.canReadPhysicalDisplayState,
    required this.method,
    this.currentPowerDisplayOffMinutes,
    this.firmwareVersion,
    this.firmwareVariant,
    this.documentationReference,
  });

  String get summary {
    if (method == DisplayControlMethod.virtualSimulation) {
      return 'Demo Virtual Twin (Physical display simulated)';
    }
    if (canSleepDirectly && canWakeDirectly) {
      return 'Direct Web-XI Display Control Supported';
    }
    if (canConfigurePowerDisplayOff) {
      final timeoutStr = currentPowerDisplayOffMinutes == 0
          ? 'Never'
          : '${currentPowerDisplayOffMinutes ?? "?"} min';
      return 'Native Power Management Active (Auto-off: $timeoutStr)';
    }
    return 'Display Control Unsupported on this connection';
  }
}

/// Detailed result returned after requesting a display action
class DisplayActionResult {
  final DisplayAction action;
  final DisplayActionStatus status;
  final DisplayPhysicalState observedState;
  final String message;
  final int? currentTimeoutMinutes;
  final bool canApplyShortTimeout;

  const DisplayActionResult({
    required this.action,
    required this.status,
    required this.observedState,
    required this.message,
    this.currentTimeoutMinutes,
    this.canApplyShortTimeout = false,
  });

  bool get isSuccess =>
      status == DisplayActionStatus.confirmed ||
      status == DisplayActionStatus.requestedUnverified;
}

/// Service dedicated to independent control and state reporting of the
/// physical display of the HBK 2255 / B&K 2245 Sound Level Meter.
///
/// STRICT ARCHITECTURAL CONSTRAINTS:
/// 1. Completely independent of Find/Locate SLM (Action=Identify).
///    Does NOT invoke, reuse, or trigger Action=Identify or identifyDevice().
/// 2. Controls only the instrument's physical display, not measurement or app state.
/// 3. Cross-firmware compatible: does not hardcode firmware version numbers.
/// 4. Does not invent fabricated API endpoints.
/// 5. In Demo mode, cleanly simulates the physical screen state (awake / asleep).
class SlmDisplayControlService {
  final WebXiClient _webXiClient;

  // Cached capability detection
  SlmDisplayCapability? _cachedCapability;
  DateTime? _capabilityTimestamp;

  // Lock to serialize concurrent display control requests
  bool _isRequestInProgress = false;

  SlmDisplayControlService({required WebXiClient webXiClient})
      // ignore: prefer_initializing_formals
      : _webXiClient = webXiClient;

  /// Inspects physical display control capabilities of the connected instrument
  Future<SlmDisplayCapability> inspectCapabilities({
    required bool isConnected,
    required bool isDemo,
    String? firmwareVersion,
    String? firmwareVariant,
  }) async {
    if (isDemo) {
      return SlmDisplayCapability(
        canWakeDirectly: true,
        canSleepDirectly: true,
        canConfigurePowerDisplayOff: true,
        canReadPhysicalDisplayState: true,
        method: DisplayControlMethod.virtualSimulation,
        currentPowerDisplayOffMinutes: 2,
        firmwareVersion: 'DEMO-SIM',
        firmwareVariant: 'VIRTUAL-TWIN',
        documentationReference: 'HBKG Interactive Simulator',
      );
    }

    if (!isConnected) {
      return const SlmDisplayCapability(
        canWakeDirectly: false,
        canSleepDirectly: false,
        canConfigurePowerDisplayOff: false,
        canReadPhysicalDisplayState: false,
        method: DisplayControlMethod.unsupported,
      );
    }

    // Reuse cache if fresh (< 30 seconds)
    if (_cachedCapability != null &&
        _capabilityTimestamp != null &&
        DateTime.now().difference(_capabilityTimestamp!).inSeconds < 30) {
      return _cachedCapability!;
    }

    // Query native auto screen-off timeout: /WebXi/Applications/SLM/Setup/PowerDisplayOff
    // Values: 0 = Never, 1 = 2 min, 2 = 5 min, 3 = 10 min
    int? currentTimeoutMinutes;
    bool canConfigurePowerDisplayOff = false;
    final rawTimeout = await _webXiClient.fetchPowerDisplayOff();
    if (rawTimeout != null) {
      canConfigurePowerDisplayOff = true;
      currentTimeoutMinutes = _rawCodeToMinutes(rawTimeout);
    }

    final cap = SlmDisplayCapability(
      canWakeDirectly: false,
      canSleepDirectly: false,
      canConfigurePowerDisplayOff: canConfigurePowerDisplayOff,
      canReadPhysicalDisplayState: false,
      method: canConfigurePowerDisplayOff
          ? DisplayControlMethod.documentedSetting
          : DisplayControlMethod.unsupported,
      currentPowerDisplayOffMinutes: currentTimeoutMinutes,
      firmwareVersion: firmwareVersion,
      firmwareVariant: firmwareVariant,
      documentationReference: 'HBK Open Interface BZ-7400 / Web-XI',
    );

    _cachedCapability = cap;
    _capabilityTimestamp = DateTime.now();
    return cap;
  }

  /// Requests turning ON the physical SLM display without changing brightness,
  /// colour scheme, measurement state, or invoking the Find/Locate LED ring.
  Future<DisplayActionResult> requestScreenOn({
    required bool isConnected,
    required bool isDemo,
    String? firmwareVersion,
  }) async {
    if (_isRequestInProgress) {
      return const DisplayActionResult(
        action: DisplayAction.screenOn,
        status: DisplayActionStatus.sending,
        observedState: DisplayPhysicalState.unknown,
        message: 'A display control command is already in progress.',
      );
    }

    _isRequestInProgress = true;
    try {
      if (isDemo) {
        return const DisplayActionResult(
          action: DisplayAction.screenOn,
          status: DisplayActionStatus.confirmed,
          observedState: DisplayPhysicalState.awake,
          message: 'Virtual SLM Display: Screen turned ON (illuminated).',
        );
      }

      if (!isConnected) {
        return const DisplayActionResult(
          action: DisplayAction.screenOn,
          status: DisplayActionStatus.disconnected,
          observedState: DisplayPhysicalState.unknown,
          message: 'Instrument is disconnected. Connect to SLM first.',
        );
      }

      // Check if direct display wake is exposed by this firmware
      // Note: We deliberately DO NOT call Action=Identify or identifyDevice().
      // Direct LCD wake is currently pending manufacturer API support.
      final fw = firmwareVersion ?? '1.3.x';
      return DisplayActionResult(
        action: DisplayAction.screenOn,
        status: DisplayActionStatus.unsupported,
        observedState: DisplayPhysicalState.unknown,
        message:
            'A direct physical Screen-On command (independent of Find/Locate LED ring) '
            'could not be found yet in the current Web-XI REST API, and may not be available yet on firmware $fw.\n\n'
            '• Status: Investigation is ongoing; once the direct endpoint or parameter is found or made available, it will be fully implemented.\n'
            '• Hardware Behaviour: When the SLM screen is asleep, pressing any physical key locally (or sending a remote dummy key pulse) wakes the physical display without executing an action.\n'
            '• You can test the experimental Remote Key Pulse in the dialog below to attempt waking the physical screen.',
      );
    } finally {
      _isRequestInProgress = false;
    }
  }

  /// Requests turning OFF the physical SLM display immediately without interrupting
  /// measurements, audio/video recording, connectivity, or remote operations.
  Future<DisplayActionResult> requestScreenOff({
    required bool isConnected,
    required bool isDemo,
    String? firmwareVersion,
  }) async {
    if (_isRequestInProgress) {
      return const DisplayActionResult(
        action: DisplayAction.screenOff,
        status: DisplayActionStatus.sending,
        observedState: DisplayPhysicalState.unknown,
        message: 'A display control command is already in progress.',
      );
    }

    _isRequestInProgress = true;
    try {
      if (isDemo) {
        return const DisplayActionResult(
          action: DisplayAction.screenOff,
          status: DisplayActionStatus.confirmed,
          observedState: DisplayPhysicalState.asleep,
          message:
              'Virtual SLM Display: Screen turned OFF (low-power sleep mode). '
              'Remote measurements and streaming continue unaffected.',
        );
      }

      if (!isConnected) {
        return const DisplayActionResult(
          action: DisplayAction.screenOff,
          status: DisplayActionStatus.disconnected,
          observedState: DisplayPhysicalState.unknown,
          message: 'Instrument is disconnected. Connect to SLM first.',
        );
      }

      // Fetch current auto screen-off timeout
      final rawTimeout = await _webXiClient.fetchPowerDisplayOff();
      final timeoutMin = rawTimeout != null ? _rawCodeToMinutes(rawTimeout) : null;
      final fw = firmwareVersion ?? '1.3.x';

      final timeoutLabel = timeoutMin == null
          ? 'Unknown'
          : (timeoutMin == 0 ? 'Never' : '$timeoutMin minutes');

      return DisplayActionResult(
        action: DisplayAction.screenOff,
        status: DisplayActionStatus.unsupported,
        observedState: DisplayPhysicalState.unknown,
        currentTimeoutMinutes: timeoutMin,
        canApplyShortTimeout: true,
        message:
            'A direct 0-second physical Screen-Off command could not be found yet in the current Web-XI REST API, '
            'and may not be available yet on firmware $fw.\n\n'
            '• Mobile App Analysis: Apps like ENP (iOS) turn off the SLM display in seconds upon connection; they likely invoke a BLE GATT low-power profile or an internal idle trigger that could not be found yet via HTTP Web-XI. Once identified or available, it will be directly implemented.\n'
            '• Current native auto-sleep timeout: $timeoutLabel.\n'
            '• You can configure the instrument to use the shortest native auto-sleep timeout (2 minutes) below.\n'
            '• Remote control, data streaming, and active measurements continue running normally while the screen is off.',
      );
    } finally {
      _isRequestInProgress = false;
    }
  }

  /// Attempts an experimental remote hardware wake pulse using a safe remote keyUp signal.
  /// On physical HBK 2255, an asleep screen awakens upon key event without modifying parameters.
  Future<bool> attemptExperimentalKeyWake() async {
    return await _webXiClient.sendKey('Up');
  }

  /// Sets native SLM auto screen-off timeout via /WebXi/Applications/SLM/Setup/PowerDisplayOff
  /// [minutes]: 0 = Never, 2 = 2 min, 5 = 5 min, 10 = 10 min
  Future<bool> setNativePowerDisplayOffTimeout(int minutes) async {
    final rawCode = _minutesToRawCode(minutes);
    final ok = await _webXiClient.setPowerDisplayOff(rawCode);
    if (ok) {
      _cachedCapability = null; // Invalidate cache
    }
    return ok;
  }

  /// Converts raw HBK 2255 Setup/PowerDisplayOff enum to minutes
  /// 0 = Never (0 min)
  /// 1 = 2 min
  /// 2 = 5 min
  /// 3 = 10 min
  static int _rawCodeToMinutes(int code) {
    switch (code) {
      case 0:
        return 0; // Never
      case 1:
        return 2;
      case 2:
        return 5;
      case 3:
        return 10;
      default:
        return 10;
    }
  }

  /// Converts minutes to raw HBK 2255 Setup/PowerDisplayOff enum
  static int _minutesToRawCode(int minutes) {
    if (minutes <= 0) return 0; // Never
    if (minutes <= 2) return 1; // 2 min
    if (minutes <= 5) return 2; // 5 min
    return 3; // 10 min
  }
}
