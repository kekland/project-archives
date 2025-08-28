import 'package:flutter/cupertino.dart';
import 'package:granite/src/editable/editor.dart';

class EditableKey<T extends EditableWidgetState> extends LabeledGlobalKey<T> {
  EditableKey({
    required this.id,
  }) : super(id);

  final String id;

  static EditableKey generate() {
    return EditableKey(id: UniqueKey().toString());
  }
}

abstract class EditableWidget<TProps> extends StatefulWidget {
  const EditableWidget({
    required EditableKey super.key,
    required this.initialData,
  });

  final TProps initialData;
}

abstract class EditableWidgetState<TProps> extends State<EditableWidget<TProps>> {
  EditorState? _editor;
  late TProps _data;

  EditableKey get key => widget.key as EditableKey;

  TProps get data => _data;

  set data(TProps value) {
    _data = value;
    setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _data = widget.initialData;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final editor = EditorWidget.of(context);

    if (_editor != editor) {
      _editor?.detach(this);
      _editor = editor;
      _editor?.attach(this);
    }
  }

  @override
  void dispose() {
    _editor?.detach(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return buildEditable(context);
  }

  Widget buildEditable(BuildContext context);
}
