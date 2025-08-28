import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:reanimator/src/service/extensions.dart';
import 'package:reanimator/src/service/vm_service.dart';
import 'package:vm_service/vm_service.dart' as vm;

Future<T?> resolveValue<T>(VmService service, vm.InstanceRef ref) async {
  if (ref.kind == vm.InstanceKind.kNull) return null;

  T? result = switch (ref.classRef?.name) {
    '_Double' => double.parse(ref.valueAsString!) as T,
    '_Int' => int.parse(ref.valueAsString!) as T,
    '_String' => ref.valueAsString! as T,
    '_Bool' => (ref.valueAsString! == 'true') as T,
    _ => null,
  };

  if (result != null) return result;

  final instance = await service.getInstanceFromRef(ref);
  final className = instance.classRef?.name;

  Future<R?> f<R>(String fieldName) => resolveValue<R>(service, instance.getField(fieldName)!);

  return switch (className) {
        'Offset' => Offset(await f('_dx'), await f('_dy')),
        'Cubic' => Cubic(await f('a'), await f('b'), await f('c'), await f('d')),
        'ThreePointCubic' => ThreePointCubic(
          await f('a1'),
          await f('b1'),
          await f('midpoint'),
          await f('a2'),
          await f('b2'),
        ),
        '_Linear' => Curves.linear,
        '_DecelerateCurve' => Curves.decelerate,
        '_BounceInCurve' => Curves.bounceIn,
        '_BounceOutCurve' => Curves.bounceOut,
        '_BounceInOutCurve' => Curves.bounceInOut,
        '_AlwaysDismissedAnimation' => kAlwaysDismissedAnimation,
        '_AlwaysCompleteAnimation' => kAlwaysCompleteAnimation,
        'SawTooth' => SawTooth(await f('count')),
        'Interval' => Interval(await f('begin'), await f('end'), curve: await f('curve')),
        'Split' => Split(await f('split'), beginCurve: await f('beginCurve'), endCurve: await f('endCurve')),
        'Threshold' => Threshold(await f('threshold')),
        'FlippedCurve' => FlippedCurve(await f('curve')),
        'ElasticInCurve' => ElasticInCurve(await f('period')),
        'ElasticOutCurve' => ElasticOutCurve(await f('period')),
        'ElasticInOutCurve' => ElasticInOutCurve(await f('period')),

        _ => throw Exception('Unsupported type: $T for class $className'),
      }
      as T;
}

String resolveExpression(dynamic value) {
  if (value == null) return 'null';

  String c(String constructor, {List<dynamic> args = const [], Map<String, dynamic> namedArgs = const {}}) {
    final str = StringBuffer(constructor);
    str.write('(');
    for (final arg in args) {
      str.write(resolveExpression(arg));
      str.write(', ');
    }

    for (final entry in namedArgs.entries) {
      str.write(entry.key);
      str.write(': ');
      str.write(resolveExpression(entry.value));
      str.write(', ');
    }

    str.write(')');
    return str.toString();
  }

  return switch (value) {
    String v => v,
    num v => v.toString(),
    bool v => v.toString(),
    Offset v => c('Offset', args: [v.dx, v.dy]),
    Cubic v => c('Cubic', args: [v.a, v.b, v.c, v.d]),
    ThreePointCubic v => c('ThreePointCubic', args: [v.a1, v.b1, v.midpoint, v.a2, v.b2]),
    Curves.linear => 'Curves.linear',
    Curves.decelerate => 'Curves.decelerate',
    Curves.bounceIn => 'Curves.bounceIn',
    Curves.bounceOut => 'Curves.bounceOut',
    Curves.bounceInOut => 'Curves.bounceInOut',
    kAlwaysDismissedAnimation => 'kAlwaysDismissedAnimation',
    kAlwaysCompleteAnimation => 'kAlwaysCompleteAnimation',
    SawTooth v => c('SawTooth', args: [v.count]),
    Interval v => c('Interval', args: [v.begin, v.end], namedArgs: {'curve': v.curve}),
    Split v => c('Split', args: [v.split], namedArgs: {'beginCurve': v.beginCurve, 'endCurve': v.endCurve}),
    Threshold v => c('Threshold', args: [v.threshold]),
    FlippedCurve v => c('FlippedCurve', args: [v.curve]),
    ElasticInCurve v => c('ElasticInCurve', args: [v.period]),
    ElasticOutCurve v => c('ElasticOutCurve', args: [v.period]),
    ElasticInOutCurve v => c('ElasticInOutCurve', args: [v.period]),

    _ => throw Exception('Unsupported value type: ${value.runtimeType}'),
  };
}

class InterpolationSimulation extends Simulation {
  InterpolationSimulation(this.begin, this.end, Duration duration, this.curve, double scale)
    : assert(duration.inMicroseconds > 0),
      durationInSeconds = (duration.inMicroseconds * scale) / Duration.microsecondsPerSecond;

  final double durationInSeconds;
  final double begin;
  final double end;
  final Curve curve;

  @override
  double x(double timeInSeconds) {
    final double t = clampDouble(timeInSeconds / durationInSeconds, 0.0, 1.0);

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
  RepeatingSimulation(
    double initialValue,
    this.min,
    this.max,
    this.reverse,
    Duration period,
    this.count,
  ) : assert(count == null || count > 0, 'Count shall be greater than zero if not null'),
      periodInSeconds = period.inMicroseconds / Duration.microsecondsPerSecond,
      initialT = (max == min)
          ? 0.0
          : ((clampDouble(initialValue, min, max) - min) / (max - min)) *
                (period.inMicroseconds / Duration.microsecondsPerSecond) {
    assert(periodInSeconds > 0.0);
    assert(initialT >= 0.0);
  }

  final double min;
  final double max;
  final bool reverse;
  final int? count;

  final double periodInSeconds;
  final double initialT;

  late final double _exitTimeInSeconds = (count! * periodInSeconds) - initialT;

  @override
  double x(double timeInSeconds) {
    assert(timeInSeconds >= 0.0);

    final double totalTimeInSeconds = timeInSeconds + initialT;
    final double t = (totalTimeInSeconds / periodInSeconds) % 1.0;
    final bool isPlayingReverse = (totalTimeInSeconds ~/ periodInSeconds).isOdd;

    if (reverse && isPlayingReverse) {
      return lerpDouble(max, min, t)!;
    } else {
      return lerpDouble(min, max, t)!;
    }
  }

  @override
  double dx(double timeInSeconds) => (max - min) / periodInSeconds;

  @override
  bool isDone(double timeInSeconds) {
    return count != null && (timeInSeconds >= _exitTimeInSeconds);
  }
}
