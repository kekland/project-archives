import 'package:devtools_extensions/devtools_extensions.dart';
import 'package:flutter/widgets.dart';
import 'package:reanimator_devtools_extension/utils/evaluation_utils.dart';
import 'package:vm_service/vm_service.dart' as vm;

abstract class AnimationProxy<T, TData extends AnimationData> extends Animation<T> with ChangeNotifier {
  AnimationProxy._({
    required this.instance,
    vm.IdZone? idZone,
  }) {
    _registerRemoteListener(idZone);
  }

  Future<void> _registerRemoteListener(vm.IdZone? idZone) async {
    _remoteListenerClosure =
        await serviceManager.evaluateOnMainIsolate(
              instance.id!,
              '() => FlutterTimeline.instantSync("reanimator.update", arguments: {"hashCode": hashCode})',
              idZoneId: idZone?.id,
            )
            as vm.InstanceRef;

    await serviceManager.evaluateOnMainIsolate(
      instance.id!,
      'addListener(l)',
      scope: {'l': _remoteListenerClosure!.id!},
    );
  }

  Future<void> _unregisterRemoteListener() async {
    if (_remoteListenerClosure == null) return;
    await serviceManager.evaluateOnMainIsolate(
      instance.id!,
      'removeListener(l)',
      scope: {'l': _remoteListenerClosure!.id!},
    );
    _remoteListenerClosure = null;
  }

  final vm.Instance instance;
  vm.InstanceRef? _remoteListenerClosure;
  final children = <AnimationProxy>[];

  void attachChild(AnimationProxy child) {
    children.add(child);
    notifyListeners();
  }

  void detachChild(AnimationProxy child) {
    children.remove(child);
    notifyListeners();
  }

  @override
  void dispose() {
    _unregisterRemoteListener();
    children.clear();
    super.dispose();
  }

  bool _isRefreshing = false;
  Future<void> refresh() async {
    if (_isRefreshing) return;
    _isRefreshing = true;
    try {
      await refreshImpl();
    } finally {
      _isRefreshing = false;
      notifyListeners();
    }
  }

  Future<void> refreshImpl();
  void updateWith(TData data);
}

class CurvedAnimationProxy extends AnimationProxy<double, CurvedAnimationData>
    with AnimationWithParentMixin<double>
    implements CurvedAnimation {
  CurvedAnimationProxy({
    required super.instance,
    required this.parent,
    required this.data,
    super.idZone,
  }) : super._() {
    parent.attachChild(this);
  }

  CurvedAnimationData data;

  @override
  Curve get curve => data.curve;

  @override
  set curve(Curve value) {
    serviceManager.evaluateOnMainIsolate(
      instance.id!,
      'curve = ${toEvalString(value)}',
    );
  }

  @override
  Curve? get reverseCurve => data.reverseCurve;

  @override
  set reverseCurve(Curve? value) {
    serviceManager.evaluateOnMainIsolate(
      instance.id!,
      'reverseCurve = ${toEvalString(value)}',
    );
  }

  @override
  bool get isDisposed => false;

  @override
  set isDisposed(bool value) {}

  @override
  double get value => data.value;

  @override
  void dispose() {
    parent.detachChild(this);
    isDisposed = true;
    super.dispose();
  }

  @override
  final AnimationProxy<double, dynamic> parent;

  @override
  Future<void> refreshImpl() async => updateWith(await instance.resolve() as CurvedAnimationData);

  @override
  void updateWith(CurvedAnimationData data) {
    this.data = data;
    notifyListeners();
  }
}

class AnimationControllerProxy extends AnimationProxy<double, AnimationControllerData>
    with AnimationEagerListenerMixin, AnimationLocalListenersMixin, AnimationLocalStatusListenersMixin
    implements AnimationController {
  AnimationControllerProxy({
    required super.instance,
    required this.data,
    super.idZone,
  }) : super._();

  AnimationControllerData data;

  @override
  Duration? get duration => data.duration;

  @override
  Duration? get reverseDuration => data.reverseDuration;

  @override
  double get value => data.value;

  @override
  AnimationBehavior get animationBehavior => data.animationBehavior;

  @override
  String? get debugLabel => data.debugLabel;

  @override
  bool get isAnimating => data.isAnimating;

  @override
  bool get isCompleted => status.isCompleted;

  @override
  bool get isDismissed => status.isDismissed;

  @override
  bool get isForwardOrCompleted => status.isForwardOrCompleted;

  @override
  Duration? get lastElapsedDuration => data.lastElapsedDuration;

  @override
  double get lowerBound => data.lowerBound;

  @override
  AnimationStatus get status => data.status;

  @override
  double get upperBound => data.upperBound;

  @override
  double get velocity => data.lowerBound;

  @override
  Future<void> refreshImpl() async => updateWith(await instance.resolve() as AnimationControllerData);

  @override
  void updateWith(AnimationControllerData data) {
    this.data = data;
    notifyListeners();
  }

  @override
  TickerFuture animateBack(double target, {Duration? duration, Curve curve = Curves.linear}) =>
      throw UnimplementedError();

  @override
  TickerFuture animateBackWith(Simulation simulation) => throw UnimplementedError();

  @override
  TickerFuture animateTo(double target, {Duration? duration, Curve curve = Curves.linear}) =>
      throw UnimplementedError();

  @override
  TickerFuture animateWith(Simulation simulation) => throw UnimplementedError();

  @override
  Animation<U> drive<U>(Animatable<U> child) => throw UnimplementedError();

  @override
  TickerFuture fling({
    double velocity = 1.0,
    SpringDescription? springDescription,
    AnimationBehavior? animationBehavior,
  }) => throw UnimplementedError();

  @override
  TickerFuture forward({double? from}) => throw UnimplementedError();

  @override
  TickerFuture repeat({double? min, double? max, bool reverse = false, Duration? period, int? count}) =>
      throw UnimplementedError();

  @override
  void reset() => throw UnimplementedError();

  @override
  void resync(TickerProvider vsync) => throw UnimplementedError();

  @override
  TickerFuture reverse({double? from}) => throw UnimplementedError();

  @override
  void stop({bool canceled = true}) => throw UnimplementedError();

  @override
  TickerFuture toggle({double? from}) => throw UnimplementedError();

  @override
  Animation<double> get view => this;

  @override
  set duration(Duration? duration) {}

  @override
  set reverseDuration(Duration? reverseDuration) {}

  @override
  set value(double newValue) {
    serviceManager.evaluateOnMainIsolate(
      instance.id!,
      'SchedulerBinding.instance.addPostFrameCallback((_) => value = $newValue)',
    );

    serviceManager.evaluateOnMainIsolate(
      instance.id!,
      'SchedulerBinding.instance.scheduleForcedFrame()',
    );
  }
}
