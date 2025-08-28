import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:granite/src/editable/_editable.dart';
import 'package:granite/src/editable/editable_widget.dart';
import 'package:granite/src/editable/implementations/editable_table.dart';
import 'package:granite/src/editable/selectable_adapter.dart';

class EditorWidget extends StatefulWidget {
  const EditorWidget({super.key});

  static EditorState of(BuildContext context) {
    return context.findAncestorStateOfType<EditorState>()!;
  }

  @override
  State<EditorWidget> createState() => EditorState();
}

class EditorState extends State<EditorWidget> {
  final _editables = <EditableKey, EditableWidgetState>{};

  void attach(EditableWidgetState editable) {
    assert(!_editables.containsKey(editable.key));
    _editables[editable.key] = editable;
  }

  void detach(EditableWidgetState editable) {
    assert(_editables.containsKey(editable.key));
    _editables.remove(editable.key);
  }

  @override
  Widget build(BuildContext context) {
    TextSelectionDelegate;
    return EditableArea(
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8.0,
          children: [
            EditableParagraph(
              key: EditableKey.generate(),
              initialData: ParagraphProps(text: 'test\nI\'m a new line'),
            ),
            EditableParagraph(
              key: EditableKey.generate(),
              initialData: ParagraphProps(text: 'hello world'),
            ),
            EditableParagraph(
              key: EditableKey.generate(),
              initialData: ParagraphProps(text: 'hi'),
            ),
            EditableParagraph(
              key: EditableKey.generate(),
              initialData: ParagraphProps(text: ''),
            ),
            SelectableAdapter(
              child: SelectionContainer(
                delegate: EditableRegionContainerDelegate(),
                child: Table(
                  border: TableBorder.all(
                    color: Colors.white,
                  ),
                  children: List.generate(3, (row) {
                    return TableRow(
                      children: List.generate(3, (column) {
                        return Text('Cell $row, $column');
                      }),
                    );
                  }),
                ),
              )
            ),
          ],
        ),
      ),
    );
  }
}
