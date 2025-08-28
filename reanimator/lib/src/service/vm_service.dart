import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:reanimator/src/service/extensions.dart';
import 'package:reanimator/src/service/value_resolvers.dart';
import 'package:vm_service/vm_service.dart' as vm;
import 'package:vm_service/vm_service_io.dart' as vm;

part 'reanimator_module.dart';

class VmService extends ChangeNotifier {
  static VmService of(BuildContext context) => Provider.of<VmService>(context, listen: false);
  static VmService listen(BuildContext context) => Provider.of<VmService>(context, listen: true);

  vm.VmService? service;
  vm.VM? _vm;
  List<ChangeNotifier> _modules = [];
  String get mainIsolateId => _vm!.isolates![0].id!;

  bool get isConnected => _vm != null;
  ReanimatorModule get reanimator => _modules[0] as ReanimatorModule;

  Future<void> connect(String wsUri) async {
    if (service != null) return;

    service = await vm.vmServiceConnectUri(wsUri);
    _vm = await service!.getVM();
    _modules = [ReanimatorModule(vm: this)];

    notifyListeners();
  }

  Future<void> disconnect() async {
    if (service == null) return;

    await service!.dispose();
    service = null;
    _vm = null;
    for (final m in _modules) m.dispose();
    _modules.clear();

    notifyListeners();
  }

  Future<void> refresh() async {
    if (service == null) return;

    _vm = await service!.getVM();
    await reanimator.refresh();

    notifyListeners();
  }

  Future<vm.Instance> getInstanceFromRef(vm.InstanceRef ref, {String? idZoneId}) async {
    if (service == null) throw Exception('Service is not connected');
    return (await service!.getObject(mainIsolateId, ref.id!, idZoneId: idZoneId)) as vm.Instance;
  }

  @override
  void dispose() {
    disconnect();
    super.dispose();
  }
}
