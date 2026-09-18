import 'package:flutter/material.dart';
import '../constants/app_constants.dart';

class SafetyInterlock {
  /// Evaluates an operation and executes it only if the requisite safety confirmations pass.
  static Future<bool> confirmAction({
    required BuildContext context,
    required String actionName,
    required String description,
    required SafetyLevel level,
  }) async {
    switch (level) {
      case SafetyLevel.level1ReadOnly:
        return true;

      case SafetyLevel.level2SafeWrite:
        return await _showSingleConfirmation(context, actionName, description);

      case SafetyLevel.level3Consequential:
        return await _showDoubleConfirmation(context, actionName, description);

      case SafetyLevel.level4CriticalBlocked:
        await _showBlockedCriticalDialog(context, actionName, description);
        return false;
    }
  }

  static Future<bool> _showSingleConfirmation(
      BuildContext context, String action, String desc) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.info_outline, color: Color(0xFF00E676)),
            const SizedBox(width: 8),
            Text('Confirm: $action'),
          ],
        ),
        content: Text(desc),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Proceed'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  static Future<bool> _showDoubleConfirmation(
      BuildContext context, String action, String desc) async {
    final step1 = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: Color(0xFFFF9100)),
            const SizedBox(width: 8),
            const Text('Consequential Change (Step 1/2)'),
          ],
        ),
        content: Text(
            '$desc\n\nThis will modify instrument configuration or active measurement state.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFFF9100)),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Continue'),
          ),
        ],
      ),
    );

    if (step1 != true || !context.mounted) return false;

    // Second confirmation step
    final step2 = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.shield_outlined, color: Color(0xFFFF5252)),
            const SizedBox(width: 8),
            const Text('Final Confirmation (Step 2/2)'),
          ],
        ),
        content: Text(
            'Are you strictly certain you want to execute "$action"? This action cannot be easily undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Back / Abort'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFFF5252)),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Confirm & Apply'),
          ),
        ],
      ),
    );

    return step2 ?? false;
  }

  static Future<void> _showBlockedCriticalDialog(
      BuildContext context, String action, String desc) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.block, color: Color(0xFFFF5252)),
            const SizedBox(width: 8),
            const Text('Remote Action Blocked (Level 4)'),
          ],
        ),
        content: Text(
            'Action: "$action"\n\n$desc\n\nFor safety and acoustic compliance, critical system-level and calibration changes cannot be performed remotely via HBKG.\n\nPlease perform this operation directly on the physical sound level meter.'),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Understood'),
          ),
        ],
      ),
    );
  }
}
