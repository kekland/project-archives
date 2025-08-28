part of 'evaluation_utils.dart';

class AnimationControllerData extends AnimationData with EquatableMixin {
  const AnimationControllerData._({
    required this.lowerBound,
    required this.upperBound,
    required this.debugLabel,
    required this.animationBehavior,
    required this.duration,
    required this.reverseDuration,
    required this.simulation,
    required this.value,
    required this.velocity,
    required this.lastElapsedDuration,
    required this.isAnimating,
    required this.status,
    required this.lastReportedStatus,
  });

  static Future<AnimationControllerData> resolve(Future<T?> Function<T>(String) f) async {
    return AnimationControllerData._(
      lowerBound: await f('lowerBound'),
      upperBound: await f('upperBound'),
      debugLabel: await f('debugLabel'),
      animationBehavior: await f('animationBehavior'),
      duration: await f('duration'),
      reverseDuration: await f('reverseDuration'),
      simulation: await f('_simulation'),
      value: await f('value'),
      velocity: await f('velocity'),
      lastElapsedDuration: await f('lastElapsedDuration'),
      isAnimating: await f('isAnimating'),
      status: await f('status'),
      lastReportedStatus: await f('_lastReportedStatus'),
    );
  }

  final double lowerBound;
  final double upperBound;
  final String? debugLabel;
  final AnimationBehavior animationBehavior;
  final Duration? duration;
  final Duration? reverseDuration;
  final Simulation? simulation;
  final double value;
  final double velocity;
  final Duration? lastElapsedDuration;
  final bool isAnimating;
  final AnimationStatus status;
  final AnimationStatus lastReportedStatus;

  @override
  List<Object?> get props => [
    lowerBound,
    upperBound,
    debugLabel,
    animationBehavior,
    duration,
    reverseDuration,
    simulation,
    value,
    velocity,
    lastElapsedDuration,
    isAnimating,
    status,
    lastReportedStatus,
  ];
}

class InterpolationSimulation extends Simulation {
  InterpolationSimulation._({
    required this.durationInSeconds,
    required this.begin,
    required this.end,
    required this.curve,
  });

  static Future<InterpolationSimulation> resolve(Future<T?> Function<T>(String) f) async {
    return InterpolationSimulation._(
      durationInSeconds: await f('_durationInSeconds'),
      begin: await f('_begin'),
      end: await f('_end'),
      curve: await f('_curve'),
    );
  }

  final double durationInSeconds;
  final double begin;
  final double end;
  final Curve curve;

  @override
  double x(double timeInSeconds) {
    final double t = ui.clampDouble(timeInSeconds / durationInSeconds, 0.0, 1.0);
    return switch (t) {
      0.0 => begin,
      1.0 => end,
      _ => begin + (end - begin) * curve.transform(t),
    };
  }

  @override
  double dx(double timeInSeconds) {
    final double epsilon = tolerance.time;
    return (x(timeInSeconds + epsilon) - x(timeInSeconds - epsilon)) / (2 * epsilon);
  }

  @override
  bool isDone(double timeInSeconds) => timeInSeconds > durationInSeconds;
}

class RepeatingSimulation extends Simulation {
  RepeatingSimulation._({
    required this.min,
    required this.max,
    required this.reverse,
    required this.count,
    required this.periodInSeconds,
    required this.initialT,
  });

  static Future<RepeatingSimulation> resolve(Future<T?> Function<T>(String) f) async {
    return RepeatingSimulation._(
      min: await f('min'),
      max: await f('max'),
      reverse: await f('reverse'),
      count: await f('count'),
      periodInSeconds: await f('_periodInSeconds'),
      initialT: await f('_initialT'),
    );
  }

  final double min;
  final double max;
  final bool reverse;
  final int? count;

  final double periodInSeconds;
  final double initialT;

  late final double exitTimeInSeconds = (count! * periodInSeconds) - initialT;

  @override
  double x(double timeInSeconds) {
    assert(timeInSeconds >= 0.0);

    final double totalTimeInSeconds = timeInSeconds + initialT;
    final double t = (totalTimeInSeconds / periodInSeconds) % 1.0;
    final bool isPlayingReverse = (totalTimeInSeconds ~/ periodInSeconds).isOdd;

    if (reverse && isPlayingReverse) {
      return ui.lerpDouble(max, min, t)!;
    } else {
      return ui.lerpDouble(min, max, t)!;
    }
  }

  @override
  double dx(double timeInSeconds) => (max - min) / periodInSeconds;

  @override
  bool isDone(double timeInSeconds) {
    return count != null && (timeInSeconds >= exitTimeInSeconds);
  }
}
