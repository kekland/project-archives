import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:liquid_glass/liquid_glass_container.dart';

class LiquidGlassScope extends SingleChildRenderObjectWidget {
  const LiquidGlassScope({super.key, required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) {
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    return LiquidGlassScopeRenderObject(pixelRatio: pixelRatio);
  }

  @override
  void updateRenderObject(
    BuildContext context,
    LiquidGlassScopeRenderObject renderObject,
  ) {
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    renderObject.pixelRatio = pixelRatio;
  }
}

class LiquidGlassScopeRenderObject extends RenderProxyBox {
  LiquidGlassScopeRenderObject({required double pixelRatio})
      : _pixelRatio = pixelRatio;

  double _pixelRatio;
  double get pixelRatio => _pixelRatio;
  set pixelRatio(double value) {
    if (_pixelRatio == value) return;
    _pixelRatio = value;
    markNeedsPaint();
  }

  Size get _scaledSize => size * _pixelRatio;

  final _containers = <LiquidGlassContainerRenderObject>[];
  ui.FragmentProgram? _program;

  void attachContainer(LiquidGlassContainerRenderObject container) {
    _containers.add(container);
  }

  void detachContainer(LiquidGlassContainerRenderObject container) {
    _containers.remove(container);
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _loadProgram();
  }

  Future<void> _loadProgram() async {
    _program = await ui.FragmentProgram.fromAsset(
      'lib/shaders/liquid_glass.frag',
    );

    markNeedsPaint();
  }

  final _layerHandle = LayerHandle<OffsetLayer>(OffsetLayer());

  @override
  void dispose() {
    _layerHandle.layer = null;
    super.dispose();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    context.pushLayer(
      _layerHandle.layer!,
      (context, offset) {
        super.paint(context, offset);
      },
      offset,
    );

    final background = _paintBlurredBackground(
      _layerHandle.layer!.toImageSync(Offset.zero & size),
    );

    if (_program == null) return;
    final containers = _paintBlurredContainers();

    final shader = _program!.fragmentShader();
    shader.setImageSampler(0, containers);
    shader.setImageSampler(1, background);
    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);

    final paint = Paint()
      ..shader = shader
      ..blendMode = BlendMode.srcOver;

    context.canvas.drawRect(
      Rect.fromLTWH(offset.dx, offset.dy, size.width, size.height),
      paint,
    );

    for (final container in _containers) {
      container.paintInner(
        context,
        offset + container.localToGlobal(Offset.zero, ancestor: this),
      );
    }
  }

  ui.Image _paintBlurredBackground(ui.Image background) {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final filter = ui.ImageFilter.blur(sigmaX: 4.0, sigmaY: 4.0);
    final paint = Paint()
      ..imageFilter = filter
      ..blendMode = BlendMode.srcOver;

    canvas.scale(_pixelRatio, _pixelRatio);
    canvas.drawImage(background, Offset.zero, paint);

    final picture = recorder.endRecording();
    return picture.toImageSync(
      _scaledSize.width.toInt(),
      _scaledSize.height.toInt(),
    );
  }

  ui.Image _paintBlurredContainers() {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final filter = ui.ImageFilter.blur(sigmaX: 8.0, sigmaY: 8.0);
    final paint = Paint()
      ..color = Colors.red
      ..imageFilter = filter
      ..blendMode = BlendMode.hue;

    canvas.scale(_pixelRatio, _pixelRatio);

    for (final container in _containers) {
      final size = container.size;
      final offset = container.localToGlobal(Offset.zero, ancestor: this);

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(offset.dx, offset.dy, size.width, size.height),
          Radius.circular(128.0),
        ),
        paint,
      );
    }

    final picture = recorder.endRecording();
    return picture.toImageSync(
      _scaledSize.width.toInt(),
      _scaledSize.height.toInt(),
    );
  }
}
