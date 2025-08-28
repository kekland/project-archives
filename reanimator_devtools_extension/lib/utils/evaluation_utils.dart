import 'dart:ui' as ui;

import 'package:collection/collection.dart';
import 'package:devtools_app_shared/service.dart';
import 'package:devtools_extensions/devtools_extensions.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
import 'package:vm_service/vm_service.dart' as vm;

part 'animation_data.dart';
part 'animation_controller_data.dart';
part 'curved_animation_data.dart';

extension ServiceManagerExt on ServiceManager {
  String get _mainIsolateId {
    final isolate = isolateManager.mainIsolate.value;
    if (isolate == null) throw StateError('No main isolate available');
    return isolate.id!;
  }

  Future<vm.IdZone> createIdZoneOnMainIsolate(String backingBufferKind, String idAssignmentPolicy, int capacity) async {
    return service!.createIdZone(_mainIsolateId, backingBufferKind, idAssignmentPolicy, capacity: capacity);
  }

  Future<vm.ClassRef> getClassOnMainIsolate(String className, {String? idZoneId}) async {
    final classes = await service!.getClassList(_mainIsolateId);
    return classes.classes!.firstWhere(
      (classRef) => classRef.name == className,
      orElse: () => throw Exception('Class $className not found on main isolate'),
    );
  }

  Future<vm.InstanceSet> getInstancesOnMainIsolate(String objectId, {String? idZoneId}) async {
    return service!.getInstances(
      _mainIsolateId,
      objectId,
      1000,
      idZoneId: idZoneId,
      includeImplementers: true,
      includeSubclasses: true,
    );
  }

  Future<vm.Obj> getObjectOnMainIsolate(String id, {String? idZoneId}) async {
    return service!.getObject(_mainIsolateId, id, idZoneId: idZoneId);
  }

  Future<vm.Response> evaluateOnMainIsolate(
    String targetId,
    String expression, {
    Map<String, String>? scope,
    String? idZoneId,
  }) async {
    return service!.evaluate(
      _mainIsolateId,
      targetId,
      expression,
      scope: scope,
      idZoneId: idZoneId,
    );
  }
}

extension InstanceExt on vm.Instance {
  vm.InstanceRef? getField(String name) {
    final field = fields?.firstWhereOrNull((field) => field.name == name);
    return field?.value is vm.InstanceRef ? field!.value as vm.InstanceRef : null;
  }
}

extension InstanceRefExt on vm.InstanceRef {
  Future<T?> resolve<T>() async {
    if (kind == vm.InstanceKind.kNull) return null;

    // Try to synchronously resolve well-known types.
    T? syncResult = switch (classRef?.name) {
      '_Smi' => int.parse(valueAsString!) as T,
      '_Double' => double.parse(valueAsString!) as T,
      '_Int' => int.parse(valueAsString!) as T,
      '_String' => valueAsString! as T,
      '_OneByteString' => valueAsString! as T,
      'bool' => (valueAsString! == 'true') as T,
      _ => null,
    };

    if (syncResult != null) return syncResult;

    // If the type is not well-known, we need to fetch the full object and parse the fields.
    final instance = await serviceManager.getObjectOnMainIsolate(id!) as vm.Instance;

    // A shorthand for getting a typed field value from the instance.
    Future<R?> f<R>(String fieldName) async {
      vm.InstanceRef? ref;
      ref =
          instance.getField(fieldName) ?? await serviceManager.evaluateOnMainIsolate(id!, fieldName) as vm.InstanceRef?;

      if (ref == null) return null;
      if (R == vm.InstanceRef) return ref as R;
      return ref.resolve<R>();
    }

    final className = instance.classRef?.name;
    final result = switch (className) {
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
      'Duration' => Duration(microseconds: await f('_duration')),
      'AnimationBehavior' => AnimationBehavior.values[await f('index') as int],
      'AnimationStatus' => AnimationStatus.values[await f('index') as int],
      'AnimationController' => await AnimationControllerData.resolve(f),
      '_InterpolationSimulation' => await InterpolationSimulation.resolve(f),
      '_RepeatingSimulation' => await RepeatingSimulation.resolve(f),
      'CurvedAnimation' => await CurvedAnimationData.resolve(f),

      _ => throw Exception('Unsupported type: $T for class $className'),
    };

    return result as T?;
  }
}

String toEvalString(dynamic value) {
  if (value == null) return 'null';

  String c(String constructor, {List<dynamic> args = const [], Map<String, dynamic> namedArgs = const {}}) {
    final str = StringBuffer(constructor);
    str.write('(');
    for (final arg in args) {
      str.write(toEvalString(arg));
      str.write(', ');
    }

    for (final entry in namedArgs.entries) {
      str.write(entry.key);
      str.write(': ');
      str.write(toEvalString(entry.value));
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
