import 'dart:async';

import 'package:devtools_extensions/devtools_extensions.dart';
import 'package:flutter/widgets.dart';
import 'package:reanimator_devtools_extension/proxies/animation_proxy.dart';
import 'package:reanimator_devtools_extension/utils/evaluation_utils.dart';
import 'package:vm_service/vm_service.dart' as vm;

class Reanimator extends ChangeNotifier {
  Reanimator() {
    _onConnectedStateChanged();
    serviceManager.connectedState.addListener(_onConnectedStateChanged);
  }

  @override
  void dispose() {
    serviceManager.service!.streamCancel('Timeline');
    _subscription?.cancel();
    _subscription = null;
    serviceManager.connectedState.removeListener(_onConnectedStateChanged);
    super.dispose();
  }

  StreamSubscription? _subscription;
  bool get _isVmServiceConnected => serviceManager.connectedState.value.connected;

  void reassemble() {
    _loadInstances();
  }

  void _onConnectedStateChanged() {
    if (_isVmServiceConnected) {
      _subscription = serviceManager.service!.onEvent('Timeline').listen(_onEvent);
      try {
        serviceManager.service!.streamListen('Timeline');
      } catch (e) {
        // Ignore
      }
      _loadInstances();
    } else {
      serviceManager.service?.streamCancel('Timeline');
      _subscription?.cancel();
      _subscription = null;
      _idZone = null;
    }
  }

  void _onEvent(vm.Event event) {
    final reanimatorEvents = event.timelineEvents!.where((v) => v.json?['name'].startsWith('reanimator.'));

    for (final e in reanimatorEvents) {
      final name = e.json?['name'] as String?;
      final data = e.json?['args'] as Map<String, dynamic>?;

      if (name == 'reanimator.update') {
        final hashCode = data!['hashCode'] as int;
        _proxies[hashCode]?.refresh();
      }
    }
  }

  Iterable<AnimationProxy<dynamic, dynamic>> get proxies => _proxies.values;

  final _proxies = <int, AnimationProxy<dynamic, dynamic>>{};
  final _pendingPushes = <int, (vm.Instance, AnimationData)>{};
  bool _pushData(vm.Instance instance, AnimationData data) {
    bool tryPush() {
      if (_proxies.containsKey(instance.identityHashCode)) {
        _proxies[instance.identityHashCode]!.updateWith(data);
        return true;
      }

      AnimationProxy? proxy;

      if (data is CurvedAnimationData) {
        final parent = _proxies[data.parentHashCode];
        if (parent == null) return false;

        proxy = CurvedAnimationProxy(
          instance: instance,
          parent: parent as AnimationProxy<double, dynamic>,
          data: data,
          idZone: _idZone,
        );
      } else if (data is AnimationControllerData) {
        proxy = AnimationControllerProxy(
          instance: instance,
          data: data,
          idZone: _idZone,
        );
      }

      if (proxy == null) return false;
      _proxies[instance.identityHashCode!] = proxy;
      return true;
    }

    final success = tryPush();
    if (!success) _pendingPushes[instance.identityHashCode!] = (instance, data);
    notifyListeners();

    return success;
  }

  void _tryPushPending() {
    var didSucceed = false;

    while (true) {
      didSucceed = false;

      for (final e in _pendingPushes.entries) {
        final (instance, data) = e.value;
        if (_pushData(instance, data)) {
          _pendingPushes.remove(e.key);
          didSucceed = true;
          break;
        }
      }

      if (!didSucceed) break;
    }
  }

  vm.IdZone? _idZone;

  Future<void> _loadInstances() async {
    if (!_isVmServiceConnected) return;
    _idZone ??= await serviceManager.createIdZoneOnMainIsolate(
      vm.IdZoneBackingBufferKind.kRing,
      vm.IdAssignmentPolicy.kReuseExisting,
      4096,
    );

    final animationClass = await serviceManager.getClassOnMainIsolate('Animation');
    final instances = await serviceManager.getInstancesOnMainIsolate(animationClass.id!, idZoneId: _idZone?.id);

    for (final i in instances.instances!) {
      final ref = i as vm.InstanceRef;
      final className = ref.classRef?.name;

      if (className == 'AnimationController') {
        final instance = await serviceManager.getObjectOnMainIsolate(ref.id!, idZoneId: _idZone?.id) as vm.Instance;
        final data = await instance.resolve() as AnimationControllerData;
        _pushData(instance, data);
      } else if (className == 'CurvedAnimation') {
        final instance = await serviceManager.getObjectOnMainIsolate(ref.id!, idZoneId: _idZone?.id) as vm.Instance;
        final data = await instance.resolve() as CurvedAnimationData;
        _pushData(instance, data);
      }
    }

    _tryPushPending();
    notifyListeners();
  }
}
