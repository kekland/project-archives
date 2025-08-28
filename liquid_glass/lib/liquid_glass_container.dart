import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:liquid_glass/liquid_glass_scope.dart';

class LiquidGlassContainer extends SingleChildRenderObjectWidget {
  const LiquidGlassContainer({super.key, required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) {
    return LiquidGlassContainerRenderObject();
  }
}

class LiquidGlassContainerRenderObject extends RenderProxyBox {
  LiquidGlassScopeRenderObject? _scope;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);

    RenderObject? parent = this.parent;
    while (parent != null) {
      if (parent is LiquidGlassScopeRenderObject) {
        _scope = parent;
        break;
      }
      parent = parent.parent;
    }

    _scope?.attachContainer(this);
  }

  @override
  void detach() {
    _scope?.detachContainer(this);
    _scope = null;
    super.detach();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    return;
  }

  void paintInner(PaintingContext context, Offset offset) {
    super.paint(context, offset);
  }
}
