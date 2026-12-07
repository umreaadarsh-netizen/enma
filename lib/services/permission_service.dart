import 'package:material_ui/material_ui.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

import '../widgets/permission_explainer_sheet.dart';

class RunPermissionResult {
  const RunPermissionResult({
    required this.canRecord,
    required this.hasBackgroundLocation,
    required this.hasActivityRecognition,
    this.failureMessage,
    this.permanentlyDenied = false,
  });

  final bool canRecord;
  final bool hasBackgroundLocation;
  final bool hasActivityRecognition;
  final String? failureMessage;
  final bool permanentlyDenied;
}

/// Requests location, background location, notification, and activity permissions
/// with clear pre-prompt explanations.
class PermissionService {
  static Future<bool> hasForegroundLocation() async {
    return Permission.locationWhenInUse.isGranted;
  }

  static Future<RunPermissionResult> ensureRunPermissions(
    BuildContext context,
  ) async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (context.mounted) {
        final openLoc = await PermissionExplainerSheet.show(
          context,
          icon: Icons.gps_off_rounded,
          title: 'Turn on device GPS',
          description:
              'Location services are currently switched off. Enable GPS so ENMA can map your route and pace.',
          primaryLabel: 'Open Location Settings',
          secondaryLabel: 'Cancel',
        );
        if (openLoc) {
          await Geolocator.openLocationSettings();
        }
      }
      final recheck = await Geolocator.isLocationServiceEnabled();
      if (!recheck) {
        return const RunPermissionResult(
          canRecord: false,
          hasBackgroundLocation: false,
          hasActivityRecognition: false,
          failureMessage: 'Enable device GPS to start recording your run.',
        );
      }
    }

    // 1. Foreground location
    var locStatus = await Permission.locationWhenInUse.status;
    if (!locStatus.isGranted) {
      if (!context.mounted) {
        return const RunPermissionResult(
          canRecord: false,
          hasBackgroundLocation: false,
          hasActivityRecognition: false,
        );
      }
      final proceed = await PermissionExplainerSheet.show(
        context,
        icon: Icons.location_on_rounded,
        title: 'Allow location access',
        description:
            'ENMA needs GPS location while using the app to trace your route, measure distance, and calculate live pace. All data stays on your phone.',
        primaryLabel: 'Allow Location',
        secondaryLabel: 'Cancel',
      );
      if (!proceed) {
        return const RunPermissionResult(
          canRecord: false,
          hasBackgroundLocation: false,
          hasActivityRecognition: false,
          failureMessage: 'Location access is required to record a run.',
        );
      }
      locStatus = await Permission.locationWhenInUse.request();
    }

    if (!locStatus.isGranted) {
      return RunPermissionResult(
        canRecord: false,
        hasBackgroundLocation: false,
        hasActivityRecognition: false,
        permanentlyDenied: locStatus.isPermanentlyDenied,
        failureMessage: locStatus.isPermanentlyDenied
            ? 'Location permission was denied permanently. Enable it in App Settings to record runs.'
            : 'Location permission is required to record runs.',
      );
    }

    // 2. Background location (needed when screen is off)
    var bgStatus = await Permission.locationAlways.status;
    if (!bgStatus.isGranted && context.mounted) {
      final proceedBg = await PermissionExplainerSheet.show(
        context,
        icon: Icons.screen_lock_portrait_rounded,
        title: 'Keep tracking with screen off',
        description:
            'To keep recording GPS points when you lock your phone or switch apps, choose "Allow all the time" on the next screen.',
        primaryLabel: 'Continue',
        secondaryLabel: 'While using only',
      );
      if (proceedBg) {
        bgStatus = await Permission.locationAlways.request();
      }
    }

    // 3. Notifications (for Android 13+ foreground service notification)
    var notifStatus = await Permission.notification.status;
    if (!notifStatus.isGranted &&
        !notifStatus.isPermanentlyDenied &&
        context.mounted) {
      final proceedNotif = await PermissionExplainerSheet.show(
        context,
        icon: Icons.notifications_active_rounded,
        title: 'Allow run status notification',
        description:
            'Android requires an ongoing notification while ENMA records GPS in the background so the OS does not pause your run.',
        primaryLabel: 'Allow Notifications',
        secondaryLabel: 'Skip',
      );
      if (proceedNotif) {
        notifStatus = await Permission.notification.request();
      }
    }

    // 4. Activity recognition (pedometer step counter)
    var activityStatus = await Permission.activityRecognition.status;
    if (!activityStatus.isGranted &&
        !activityStatus.isPermanentlyDenied &&
        context.mounted) {
      final proceedAct = await PermissionExplainerSheet.show(
        context,
        icon: Icons.directions_run_rounded,
        title: 'Count your steps',
        description:
            'Allow physical activity permission so ENMA can read the built-in step counter during your runs.',
        primaryLabel: 'Allow Step Counter',
        secondaryLabel: 'Skip',
      );
      if (proceedAct) {
        activityStatus = await Permission.activityRecognition.request();
      }
    }

    return RunPermissionResult(
      canRecord: true,
      hasBackgroundLocation: bgStatus.isGranted,
      hasActivityRecognition: activityStatus.isGranted,
    );
  }
}
