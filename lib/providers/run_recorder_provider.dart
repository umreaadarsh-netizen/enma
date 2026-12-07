import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:pedometer/pedometer.dart';

import '../models/route_point.dart';
import '../models/run_record.dart';
import '../services/elevation_smoother.dart';
import '../services/unit_formatter.dart';
import '../theme/enma_colors.dart';

enum RunStatus { idle, recording, paused }

enum GpsSignalState { searching, weak, strong, unavailable }

class RunRecorderState {
  const RunRecorderState({
    this.status = RunStatus.idle,
    this.gpsState = GpsSignalState.searching,
    this.currentLatLng,
    this.lastAccuracyMeters,
    this.routePoints = const [],
    this.elapsedSeconds = 0,
    this.distanceMeters = 0.0,
    this.currentPaceSecPerKm = 0.0,
    this.elevationGainMeters = 0.0,
    this.maxElevationMeters = 0.0,
    this.steps = 0,
    this.startedAt,
    this.errorMessage,
  });

  final RunStatus status;
  final GpsSignalState gpsState;
  final LatLng? currentLatLng;
  final double? lastAccuracyMeters;
  final List<RoutePoint> routePoints;
  final int elapsedSeconds;
  final double distanceMeters;
  final double currentPaceSecPerKm;
  final double elevationGainMeters;
  final double maxElevationMeters;
  final int steps;
  final DateTime? startedAt;
  final String? errorMessage;

  bool get isActive => status != RunStatus.idle;

  double get avgPaceSecPerKm {
    if (distanceMeters < 10 || elapsedSeconds <= 0) return 0;
    return elapsedSeconds / (distanceMeters / 1000.0);
  }

  RunRecorderState copyWith({
    RunStatus? status,
    GpsSignalState? gpsState,
    LatLng? currentLatLng,
    double? lastAccuracyMeters,
    List<RoutePoint>? routePoints,
    int? elapsedSeconds,
    double? distanceMeters,
    double? currentPaceSecPerKm,
    double? elevationGainMeters,
    double? maxElevationMeters,
    int? steps,
    DateTime? startedAt,
    String? errorMessage,
    bool clearError = false,
  }) {
    return RunRecorderState(
      status: status ?? this.status,
      gpsState: gpsState ?? this.gpsState,
      currentLatLng: currentLatLng ?? this.currentLatLng,
      lastAccuracyMeters: lastAccuracyMeters ?? this.lastAccuracyMeters,
      routePoints: routePoints ?? this.routePoints,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
      distanceMeters: distanceMeters ?? this.distanceMeters,
      currentPaceSecPerKm: currentPaceSecPerKm ?? this.currentPaceSecPerKm,
      elevationGainMeters: elevationGainMeters ?? this.elevationGainMeters,
      maxElevationMeters: maxElevationMeters ?? this.maxElevationMeters,
      steps: steps ?? this.steps,
      startedAt: startedAt ?? this.startedAt,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Manages live GPS foreground tracking, elevation smoothing, pedometer steps, and run timer.
class RunRecorderNotifier extends Notifier<RunRecorderState> {
  static const double _maxAccuracyMeters = 25.0;
  static const double _maxSpeedMetersPerSec = 12.0;

  StreamSubscription<Position>? _positionSub;
  StreamSubscription<ServiceStatus>? _serviceStatusSub;
  StreamSubscription<StepCount>? _stepSub;
  Timer? _timer;
  final ElevationSmoother _elevationSmoother = ElevationSmoother();

  int? _stepSegmentBaseline;
  int _accumulatedStepsBeforePause = 0;

  @override
  RunRecorderState build() {
    ref.onDispose(_disposeStreams);
    return const RunRecorderState();
  }

  void _disposeStreams() {
    _timer?.cancel();
    _positionSub?.cancel();
    _serviceStatusSub?.cancel();
    _stepSub?.cancel();
  }

  /// Obtains a quick initial GPS fix when location permission is already granted.
  Future<void> fetchInitialLocation() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        state = state.copyWith(gpsState: GpsSignalState.unavailable);
        return;
      }
      final perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        return;
      }
      final last = await Geolocator.getLastKnownPosition();
      if (last != null) {
        state = state.copyWith(
          currentLatLng: LatLng(last.latitude, last.longitude),
          lastAccuracyMeters: last.accuracy,
          gpsState: _classifySignal(last.accuracy),
        );
      }
      final current = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 8),
        ),
      );
      state = state.copyWith(
        currentLatLng: LatLng(current.latitude, current.longitude),
        lastAccuracyMeters: current.accuracy,
        gpsState: _classifySignal(current.accuracy),
        clearError: true,
      );
    } catch (_) {
      // Non-fatal: keep searching cleanly.
    }
  }

  Future<void> startRun({required bool enableSteps}) async {
    _disposeStreams();
    _elevationSmoother.reset();
    _stepSegmentBaseline = null;
    _accumulatedStepsBeforePause = 0;

    final now = DateTime.now();
    state = RunRecorderState(
      status: RunStatus.recording,
      gpsState: state.currentLatLng != null
          ? state.gpsState
          : GpsSignalState.searching,
      currentLatLng: state.currentLatLng,
      lastAccuracyMeters: state.lastAccuracyMeters,
      startedAt: now,
    );

    _startTimer();
    _startPositionStream();
    if (enableSteps) {
      _startStepStream();
    }
  }

  void pauseRun() {
    if (state.status != RunStatus.recording) return;
    _timer?.cancel();
    _accumulatedStepsBeforePause = state.steps;
    _stepSegmentBaseline = null;
    state = state.copyWith(
      status: RunStatus.paused,
      currentPaceSecPerKm: 0,
    );
  }

  void resumeRun() {
    if (state.status != RunStatus.paused) return;
    _stepSegmentBaseline = null;
    state = state.copyWith(status: RunStatus.recording, clearError: true);
    _startTimer();
  }

  /// Ends tracking and returns the completed [RunRecord] for the summary screen.
  RunRecord stopAndBuildRun({required double weightKg}) {
    _disposeStreams();
    final now = DateTime.now();
    final started = state.startedAt ?? now;
    final distance = state.distanceMeters;
    final duration = state.elapsedSeconds;
    final avgPace = state.avgPaceSecPerKm;
    final calories = UnitFormatter.estimateCalories(
      distanceMeters: distance,
      weightKg: weightKg,
    );

    final record = RunRecord(
      title: RunRecord.defaultTitleForTime(started),
      startedAt: started,
      endedAt: now,
      distanceMeters: distance,
      durationSeconds: duration,
      avgPaceSecondsPerKm: avgPace,
      elevationGainMeters: state.elevationGainMeters,
      maxElevationMeters: state.maxElevationMeters,
      steps: state.steps,
      calories: calories,
      points: List<RoutePoint>.unmodifiable(state.routePoints),
    );

    final lastCenter = state.currentLatLng;
    final lastGps = state.gpsState;
    _elevationSmoother.reset();
    _stepSegmentBaseline = null;
    _accumulatedStepsBeforePause = 0;

    state = RunRecorderState(
      status: RunStatus.idle,
      gpsState: lastGps,
      currentLatLng: lastCenter,
    );

    return record;
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (state.status == RunStatus.recording) {
        state = state.copyWith(elapsedSeconds: state.elapsedSeconds + 1);
      }
    });
  }

  void _startPositionStream() {
    final LocationSettings settings;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      settings = AndroidSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 3,
        intervalDuration: const Duration(seconds: 2),
        foregroundNotificationConfig: const ForegroundNotificationConfig(
          notificationTitle: 'ENMA • Run in progress',
          notificationText: 'Recording GPS route, pace, and elevation',
          enableWakeLock: true,
          setOngoing: true,
          color: EnmaColors.accent,
        ),
      );
    } else {
      settings = const LocationSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 3,
      );
    }

    _positionSub = Geolocator.getPositionStream(
      locationSettings: settings,
    ).listen(
      _onPosition,
      onError: (Object error) {
        state = state.copyWith(
          gpsState: GpsSignalState.searching,
          errorMessage: 'GPS signal interrupted. Waiting to reconnect...',
        );
      },
    );

    if (!kIsWeb) {
      try {
        _serviceStatusSub = Geolocator.getServiceStatusStream().listen(
          (status) {
            if (status == ServiceStatus.disabled) {
              state = state.copyWith(
                gpsState: GpsSignalState.unavailable,
                errorMessage:
                    'GPS turned off. Re-enable Location to keep tracking.',
              );
            } else if (status == ServiceStatus.enabled) {
              state = state.copyWith(
                gpsState: GpsSignalState.searching,
                clearError: true,
              );
            }
          },
          onError: (_) {},
        );
      } catch (_) {
        // Ignore on platforms without service status stream.
      }
    }
  }

  void _onPosition(Position position) {
    final signal = _classifySignal(position.accuracy);

    // Filter out inaccurate GPS samples (> 25m).
    if (position.accuracy.isNaN || position.accuracy > _maxAccuracyMeters) {
      state = state.copyWith(
        gpsState: GpsSignalState.searching,
        lastAccuracyMeters: position.accuracy,
      );
      return;
    }

    final latLng = LatLng(position.latitude, position.longitude);

    // Always update live dot when paused, but do not append route or distance.
    if (state.status != RunStatus.recording) {
      state = state.copyWith(
        currentLatLng: latLng,
        lastAccuracyMeters: position.accuracy,
        gpsState: signal,
        clearError: true,
      );
      return;
    }

    // Filter impossible GPS speed jumps (> 12 m/s).
    if (position.speed.isFinite && position.speed > _maxSpeedMetersPerSec) {
      return;
    }

    final points = state.routePoints;
    var addedDistance = 0.0;
    var computedPace = state.currentPaceSecPerKm;

    if (points.isNotEmpty) {
      final prev = points.last;
      final segMeters = Geolocator.distanceBetween(
        prev.latitude,
        prev.longitude,
        position.latitude,
        position.longitude,
      );
      final dtMillis =
          position.timestamp.difference(prev.timestamp).inMilliseconds;
      final dtSec = dtMillis / 1000.0;

      if (dtSec > 0.2) {
        final impliedSpeed = segMeters / dtSec;
        if (impliedSpeed > _maxSpeedMetersPerSec) {
          // Impossible jump: discard noisy GPS spike.
          return;
        }
      }

      if (segMeters < 1.0) {
        // Minimal movement: update location dot without bloating route array.
        state = state.copyWith(
          currentLatLng: latLng,
          lastAccuracyMeters: position.accuracy,
          gpsState: signal,
          currentPaceSecPerKm: position.speed > 0.5
              ? 1000.0 / position.speed
              : 0,
          clearError: true,
        );
        return;
      }

      addedDistance = segMeters;
      final speedMps = position.speed > 0.4
          ? position.speed
          : (dtSec > 0 ? segMeters / dtSec : 0.0);
      computedPace = speedMps > 0.4 ? 1000.0 / speedMps : 0.0;
    }

    _elevationSmoother.addSample(position.altitude);

    final nextPoint = RoutePoint(
      latitude: position.latitude,
      longitude: position.longitude,
      altitude: position.altitude,
      accuracy: position.accuracy,
      speed: position.speed.isFinite && position.speed >= 0
          ? position.speed
          : 0,
      timestamp: position.timestamp,
    );

    state = state.copyWith(
      currentLatLng: latLng,
      lastAccuracyMeters: position.accuracy,
      gpsState: signal,
      routePoints: [...points, nextPoint],
      distanceMeters: state.distanceMeters + addedDistance,
      currentPaceSecPerKm: computedPace,
      elevationGainMeters: _elevationSmoother.totalGainMeters,
      maxElevationMeters: _elevationSmoother.maxElevationMeters,
      clearError: true,
    );
  }

  void _startStepStream() {
    try {
      _stepSub = Pedometer.stepCountStream.listen(
        (StepCount event) {
          if (state.status != RunStatus.recording) return;
          _stepSegmentBaseline ??= event.steps;
          final delta = event.steps - _stepSegmentBaseline!;
          if (delta >= 0) {
            state = state.copyWith(
              steps: _accumulatedStepsBeforePause + delta,
            );
          }
        },
        onError: (_) {
          // Step sensor unavailable on some devices/emulators: continue silently.
        },
      );
    } catch (_) {
      // Ignore pedometer initialization errors gracefully.
    }
  }

  GpsSignalState _classifySignal(double accuracy) {
    if (accuracy.isNaN || accuracy <= 0 || accuracy > _maxAccuracyMeters) {
      return GpsSignalState.searching;
    }
    if (accuracy <= 12.0) return GpsSignalState.strong;
    return GpsSignalState.weak;
  }
}

final runRecorderProvider =
    NotifierProvider<RunRecorderNotifier, RunRecorderState>(
  RunRecorderNotifier.new,
);
