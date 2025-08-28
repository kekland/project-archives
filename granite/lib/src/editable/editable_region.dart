import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:vector_math/vector_math_64.dart';

part '../gen/base_editable_region.gen.dart';

class EditableRegion extends SelectableRegion {
  const EditableRegion({
    super.key,
    required super.focusNode,
    required super.selectionControls,
    required super.child,
    super.contextMenuBuilder,
    super.magnifierConfiguration,
    super.onSelectionChanged,
  });

  @override
  EditableRegionState createState() => EditableRegionState();
}

class EditableRegionState extends BaseEditableRegionState {
  bool get _hasFocus => widget.focusNode.hasFocus;

  @override
  EditableRegionContainerDelegate get _selectionDelegate => super._selectionDelegate as EditableRegionContainerDelegate;

  @override
  void _createSelectionDelegate() => _selectionDelegate = EditableRegionContainerDelegate();

  @override
  void _handleFocusChanged() {
    super._handleFocusChanged();

    if (_hasFocus) {
      _showHandles();
    } else {
      _selectionOverlay?.hideHandles();
    }
  }

  @override
  void _updateSelectedContentIfNeeded() {
    super._updateSelectedContentIfNeeded();
  }

  @override
  void hideToolbar([bool hideHandles = true]) {
    _selectionOverlay?.hideToolbar();
  }

  void _granularlyMoveSelection(TextGranularity granularity, bool forward) {
    _selectionDelegate.dispatchCustomSelectionEvent(
      GranularlyMoveSelectionEvent(granularity, forward),
    );
  }

  @override
  Map<Type, Action<Intent>> get _customActions => {
        ExtendSelectionByCharacterIntent: Action.overridable(
          defaultAction: _CustomGranularlyExtendCaretSelectionAction(this, granularity: TextGranularity.character),
          context: context,
        ),
      };

  // @override
  // Widget build(BuildContext context) {
  //   return Actions(
  //     actions: {},
  //     child: super.build(context),
  //   );
  // }
}

class _CustomGranularlyExtendCaretSelectionAction<T extends DirectionalCaretMovementIntent>
    extends _NonOverrideAction<T> {
  _CustomGranularlyExtendCaretSelectionAction(this.state, {required this.granularity});

  final EditableRegionState state;
  final TextGranularity granularity;

  @override
  void invokeAction(T intent, [BuildContext? context]) {
    if (intent.collapseSelection) {
      state._granularlyMoveSelection(granularity, intent.forward);
      return;
    }

    state._granularlyExtendSelection(granularity, intent.forward);
  }
}

class EditableRegionContainerDelegate extends _SelectableRegionContainerDelegate {
  void dispatchCustomSelectionEvent(CustomSelectionEvent event) {
    SelectionEvent;
    if (event is GranularlyMoveSelectionEvent) {
      _handleGranularlyMoveSelection(event);
    }
  }

  void _handleGranularlyMoveSelection(GranularlyMoveSelectionEvent event) {}
}

abstract class CustomSelectionEvent {
  const CustomSelectionEvent();
}

class GranularlyMoveSelectionEvent extends CustomSelectionEvent {
  const GranularlyMoveSelectionEvent(this.granularity, this.forward);

  final TextGranularity granularity;
  final bool forward;
}

abstract class EditableSelectionHandler extends SelectionHandler {
  SelectionResult dispatchCustomSelectionEvent(CustomSelectionEvent event);
}

mixin Editable on Selectable implements EditableSelectionHandler {}

abstract class MultiEditableSelectionContainerDelegate extends _CustomMultiSelectableSelectionContainerDelegate
    implements EditableSelectionHandler {
  @override
  SelectionResult dispatchCustomSelectionEvent(CustomSelectionEvent event) {
    selectables.sort(compareOrder);

    final result = switch (event) {
      GranularlyMoveSelectionEvent e => handleGranularlyMoveSelection(e),
      _ => throw UnimplementedError(),
    };

    _updateSelectionGeometry();
    return result;
  }

  SelectionResult dispatchCustomSelectionEventToChild(Selectable selectable, CustomSelectionEvent event) {
    if (selectable is EditableSelectionHandler) {
      return (selectable as EditableSelectionHandler).dispatchCustomSelectionEvent(event);
    }

    throw UnimplementedError();
  }

  SelectionResult handleGranularlyMoveSelection(GranularlyMoveSelectionEvent event) {
    // TODO
    return SelectionResult.none;
  }
}
