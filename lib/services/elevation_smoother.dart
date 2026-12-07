import 'dart:collection';

/// Smooths noisy GPS altitude readings and accumulates positive elevation gain.
class ElevationSmoother {
  ElevationSmoother({
    this.windowSize = 5,
    this.gainThresholdMeters = 1.8,
  });

  final int windowSize;
  final double gainThresholdMeters;

  final Queue<double> _window = Queue<double>();
  double? _lastCountedElevation;
  double _totalGainMeters = 0.0;
  double _maxElevationMeters = double.negativeInfinity;

  double get totalGainMeters => _totalGainMeters;
  double get maxElevationMeters =>
      _maxElevationMeters.isFinite ? _maxElevationMeters : 0.0;

  void addSample(double rawAltitude) {
    if (rawAltitude.isNaN || rawAltitude.isInfinite) return;
    _window.addLast(rawAltitude);
    if (_window.length > windowSize) {
      _window.removeFirst();
    }

    final smoothed =
        _window.reduce((a, b) => a + b) / _window.length;

    if (smoothed > _maxElevationMeters) {
      _maxElevationMeters = smoothed;
    }

    if (_lastCountedElevation == null) {
      _lastCountedElevation = smoothed;
      return;
    }

    final delta = smoothed - _lastCountedElevation!;
    if (delta >= gainThresholdMeters) {
      _totalGainMeters += delta;
      _lastCountedElevation = smoothed;
    } else if (delta <= -gainThresholdMeters) {
      // Track descent baseline so subsequent climbs count accurately.
      _lastCountedElevation = smoothed;
    }
  }

  void reset() {
    _window.clear();
    _lastCountedElevation = null;
    _totalGainMeters = 0.0;
    _maxElevationMeters = double.negativeInfinity;
  }
}
