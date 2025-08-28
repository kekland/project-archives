part of 'vm_service.dart';

class ReanimatorModule extends ChangeNotifier {
  ReanimatorModule({required VmService vm}) : _service = vm {
    _initialize();
  }

  final VmService _service;
  late final StreamSubscription _subscription;
  late final vm.IdZone? idZone;

  List<AnimationProxy> _animations = [];
  List<AnimationProxy> get animations => _animations;

  Future<void> _initialize() async {
    idZone = await _service.service!.createIdZone(
      _service.mainIsolateId,
      vm.IdZoneBackingBufferKind.kRing,
      vm.IdAssignmentPolicy.kReuseExisting,
      capacity: 512,
    );
    // idZone = null;

    _subscription = _service.service!.onEvent('Timeline').listen(_onEvent);
    await _service.service!.streamListen('Timeline');

    await refresh();
  }

  @override
  void dispose() {
    _service.service!.streamCancel('Timeline');
    if (idZone?.id != null) _service.service!.deleteIdZone(_service.mainIsolateId, idZone!.id!);

    _subscription.cancel();
    _animations.clear();
    super.dispose();
  }

  void _onEvent(vm.Event event) {
    final reanimatorEvents = event.timelineEvents!.where((v) => v.json?['name'].startsWith('reanimator.'));

    for (final e in reanimatorEvents) {
      final name = e.json?['name'] as String?;
      final data = e.json?['args'] as Map<String, dynamic>?;

      if (name == 'reanimator.update') {
        final id = data!['id'] as String;
        _animations.firstWhereOrNull((v) => v.instance.id == id)?.refresh();
      }
    }
  }

  Future<void> refresh() async {
    final classes = await _service.service!.getClassList(_service.mainIsolateId);

    vm.ClassRef findClass(String name) => classes.classes!.firstWhere(
      (c) => c.name == name,
      orElse: () => throw Exception('$name class not found'),
    );

    final animationClassRef = findClass('Animation');

    final response = await _service.service!.getInstances(
      _service.mainIsolateId,
      animationClassRef.id!,
      1000,
      includeImplementers: true,
      includeSubclasses: true,
      idZoneId: idZone?.id,
    );

    final futures = response.instances!.cast<vm.InstanceRef>().map(
      (r) async => switch (r.classRef!.name) {
        'AnimationController' => AnimationControllerProxy(
          service: _service,
          instance: await _service.getInstanceFromRef(r, idZoneId: idZone?.id),
        )..initialize(),
        'CurvedAnimation' => CurvedAnimationProxy(
          service: _service,
          instance: await _service.getInstanceFromRef(r, idZoneId: idZone?.id),
        )..initialize(),
        'ProxyAnimation' => ProxyAnimationProxy(
          service: _service,
          instance: await _service.getInstanceFromRef(r, idZoneId: idZone?.id),
        )..initialize(),
        _ => null,
      },
    );

    for (final a in _animations) a.dispose();
    _animations.clear();
    _animations = (await Future.wait(futures)).nonNulls.toList();

    AnimationProxy? findParent(vm.InstanceRef ref) {
      if (ref.classRef?.name == '_AlwaysDismissedAnimation') {
        return ConstantAnimationProxy(
          service: _service,
          instance: vm.Instance(id: '0'),
          animation: kAlwaysDismissedAnimation,
        );
      } else if (ref.classRef?.name == '_AlwaysDismissedAnimation') {
        return ConstantAnimationProxy(
          service: _service,
          instance: vm.Instance(id: '0'),
          animation: kAlwaysDismissedAnimation,
        );
      }

      return _animations.firstWhereOrNull(
        (a) => a.instance.identityHashCode == ref.identityHashCode,
      );
    }

    for (final animation in _animations) {
      if (animation is CurvedAnimationProxy) {
        animation.parent = findParent(animation.parentRef)!;
        animation.parent.children.add(animation);
      } else if (animation is ProxyAnimationProxy) {
        animation.parent = findParent(animation.parentRef!)!;
        animation.parent?.children.add(animation);
      }
    }

    notifyListeners();
  }
}

abstract class AnimationProxy extends ChangeNotifier {
  AnimationProxy({
    required this.service,
    required this.instance,
  });

  final VmService service;
  final vm.Instance instance;

  List<AnimationProxy> children = [];

  @mustCallSuper
  Future<AnimationProxy> initialize() async {
    await service.service!.evaluate(
      service.mainIsolateId,
      instance.id!,
      'addListener(() => FlutterTimeline.instantSync("reanimator.update", arguments: {"id": "${instance.id}"}))',
    );

    return this;
  }

  Future<void> refresh() async {}
}

class ConstantAnimationProxy extends AnimationProxy {
  ConstantAnimationProxy({
    required super.service,
    required super.instance,
    required this.animation,
  });

  late Animation animation;
}

/// [ProxyAnimation]
class ProxyAnimationProxy extends AnimationProxy {
  ProxyAnimationProxy({
    required super.service,
    required super.instance,
  });

  late AnimationProxy? parent;
  late vm.InstanceRef? parentRef;

  @override
  Future<ProxyAnimationProxy> initialize() async {
    parentRef = instance.getField('_parent');
    await super.initialize();

    return this;
  }
}

class CurvedAnimationProxy extends AnimationProxy {
  CurvedAnimationProxy({
    required super.service,
    required super.instance,
  });

  late AnimationProxy parent;
  late vm.InstanceRef parentRef;
  late Curve curve;
  Curve? reverseCurve;
  late double _value;
  double get value => _value;

  @override
  Future<CurvedAnimationProxy> initialize() async {
    parentRef = instance.getField('parent')!;
    await refresh();
    await super.initialize();

    return this;
  }

  @override
  Future<void> refresh() async {
    curve = await resolveValue(service, await instance.getUpToDateField(service, 'curve'));
    reverseCurve = await resolveValue(service, await instance.getUpToDateField(service, 'reverseCurve'));
    _value = await resolveValue(service, await instance.getUpToDateField(service, 'value'));

    notifyListeners();
  }
}

class AnimationControllerProxy extends AnimationProxy {
  AnimationControllerProxy({
    required super.service,
    required super.instance,
  });

  late double _value;
  double get value => _value;
  set value(double newValue) {
    _value = newValue;
    service.service!.evaluate(
      service.mainIsolateId,
      instance.id!,
      'SchedulerBinding.instance.addPostFrameCallback((_) => this.value = $_value)',
    );
    service.service!.evaluate(service.mainIsolateId, instance.id!, 'SchedulerBinding.instance.scheduleForcedFrame()');
    notifyListeners();
  }

  @override
  Future<AnimationControllerProxy> initialize() async {
    await refresh();
    await super.initialize();
    return this;
  }

  @override
  Future<void> refresh() async {
    _value = await resolveValue(service, await instance.getUpToDateField(service, '_value'));
    notifyListeners();
  }
}
