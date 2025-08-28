import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:granite/src/editable/editable_widget.dart';

part '../gen/custom_editable_text.gen.dart';

class ParagraphProps {
  const ParagraphProps({
    required this.text,
  });

  final String text;

  ParagraphProps copyWith({
    String? text,
  }) {
    return ParagraphProps(
      text: text ?? this.text,
    );
  }
}

class EditableParagraph extends EditableWidget<ParagraphProps> {
  const EditableParagraph({
    required super.key,
    super.initialData = const ParagraphProps(text: ''),
  });

  @override
  State<StatefulWidget> createState() => EditableParagraphState();
}

class EditableParagraphState extends EditableWidgetState<ParagraphProps> {
  @override
  Widget buildEditable(BuildContext context) {
    return ColoredBox(
      color: Colors.red.withValues(alpha: 0.1),
      child: CustomEditableText(
        data.text,
        textWidthBasis: TextWidthBasis.parent,
      ),
    );
  }
}
