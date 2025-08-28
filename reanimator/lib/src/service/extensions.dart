import 'package:collection/collection.dart';
import 'package:reanimator/src/service/vm_service.dart';
import 'package:vm_service/vm_service.dart' as vm;
import 'dart:developer';

extension InstanceExt on vm.Instance {
  vm.InstanceRef? getField(String name) {
    final field = fields?.firstWhereOrNull((field) => field.name == name);
    return field?.value is vm.InstanceRef ? field!.value as vm.InstanceRef : null;
  }

  Future<vm.InstanceRef> getUpToDateField(VmService service, String name) async {
    final result = await service.service!.evaluate(
      service.mainIsolateId,
      id!,
      name,
    );

    return result as vm.InstanceRef;
  }
}
