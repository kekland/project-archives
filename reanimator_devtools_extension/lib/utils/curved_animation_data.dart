part of 'evaluation_utils.dart';

class CurvedAnimationData extends AnimationData with EquatableMixin {
  const CurvedAnimationData._({
    required this.parentHashCode,
    required this.curve,
    required this.reverseCurve,
    required this.curveDirection,
    required this.value,
  });

  static Future<CurvedAnimationData> resolve(Future<T?> Function<T>(String) f) async {
    return CurvedAnimationData._(
      parentHashCode: (await f<vm.InstanceRef>('parent'))!.identityHashCode!,
      curve: await f('curve'),
      reverseCurve: await f('reverseCurve'),
      curveDirection: await f('_curveDirection'),
      value: await f('value'),
    );
  }

  final int parentHashCode;
  final Curve curve;
  final Curve? reverseCurve;
  final AnimationStatus? curveDirection;
  final double value;

  @override
  List<Object?> get props => [
    parentHashCode,
    curve,
    reverseCurve,
    curveDirection,
    value,
  ];
}
