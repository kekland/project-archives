import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

part '../gen/base_editable_container_state.gen.dart';

class EditableContainer extends SelectionContainer {
  const EditableContainer({
    super.key,
    required super.delegate,
    required super.child,
    super.registrar,
  });

  const EditableContainer.disabled({
    super.key,
    required super.child,
  }) : super.disabled();

  static SelectionRegistrar? maybeOf(BuildContext context) {
    final SelectionRegistrarScope? scope = context.dependOnInheritedWidgetOfExactType<SelectionRegistrarScope>();
    return scope?.registrar;
  }

  bool get _disabled => delegate == null;

  @override
  EditableContainerState createState() => EditableContainerState();
}

class EditableContainerState extends BaseEditableContainerState {}
