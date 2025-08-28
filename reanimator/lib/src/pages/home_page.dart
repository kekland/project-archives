import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:graphite/graphite.dart';
import 'package:reanimator/src/service/vm_service.dart';

// ignore: unnecessary_nullable_for_final_variable_declarations
const String? _kDebugForcedUrl = 'ws://127.0.0.1:58403/YNlTDIWvsnc=/ws';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final service = VmService.listen(context);

    return Scaffold(
      appBar: AppBar(
        title: Text('Re-animator'),
        centerTitle: false,
        actions: [
          IconButton(
            icon: service.isConnected ? Icon(Icons.cloud_done_rounded) : Icon(Icons.cloud_sync_rounded),
            onPressed: () async {
              if (service.isConnected) {
                await service.refresh();
                return;
              }

              final String url;

              if (kDebugMode && _kDebugForcedUrl != null) {
                url = _kDebugForcedUrl!;
              } else {
                final clipboard = await Clipboard.getData(Clipboard.kTextPlain);
                if (clipboard == null || clipboard.text == null) return;
                url = clipboard.text!.trim();
              }

              await service.connect(url);
            },
          ),
          const SizedBox(width: 8.0),
        ],
      ),
      body: service.isConnected
          ? InteractiveViewer(
              boundaryMargin: const EdgeInsets.all(double.infinity),
              constrained: false,
              minScale: 0.01,
              maxScale: 100.0,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  ListenableBuilder(
                    listenable: service.reanimator,
                    builder: (context, _) => ReanimatorBody(module: service.reanimator),
                  ),
                ],
              ),
            )
          : null,
    );
  }
}

class ReanimatorBody extends StatelessWidget {
  const ReanimatorBody({super.key, required this.module});

  final ReanimatorModule module;

  @override
  Widget build(BuildContext context) {
    final list = module.animations.map((e) {
      return NodeInput(
        id: e.instance.id!,
        next: [
          for (final c in e.children) EdgeInput(outcome: c.instance.id!, type: EdgeArrowType.one),
        ],
      );
    });

    return DirectGraph(
      list: list.toList(),
      orientation: MatrixOrientation.Vertical,
      nodeBuilder: (context, node) {
        return AnimationProxyWidget(
          animation: module.animations.firstWhere((e) => e.instance.id == node.id),
        );
      },
      styleBuilder: (e) => EdgeStyle(
        tipLength: 0.0,
        linePaint: Paint()
          ..color = Colors.white
          ..strokeWidth = 0.0
          ..style = PaintingStyle.stroke,
        lineStyle: LineStyle.solid,
      ),
      defaultCellSize: Size(320.0, 128.0),
      cellPadding: EdgeInsets.all(16.0),
    );
  }
}

class AnimationProxyWidget extends StatelessWidget {
  const AnimationProxyWidget({super.key, required this.animation});

  final AnimationProxy animation;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: animation,
      builder: (context, _) {
        if (animation is AnimationControllerProxy) {
          final controller = animation as AnimationControllerProxy;
          return Card(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: Icon(Icons.animation_rounded),
                  title: Text('Animation Controller'),
                  subtitle: Text(controller.instance.identityHashCode!.toRadixString(16)),
                ),
                Slider(
                  value: controller.value,
                  min: 0.0,
                  max: 1.0,
                  padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
                  onChanged: (value) {
                    controller.value = value;
                  },
                ),
              ],
            ),
          );
        } else if (animation is CurvedAnimationProxy) {
          final curvedAnimation = animation as CurvedAnimationProxy;
          return Card(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: Icon(Icons.linear_scale_rounded),
                  title: Text('Curved Animation'),
                  subtitle: Text(curvedAnimation.instance.identityHashCode!.toRadixString(16)),
                ),
                Slider(
                  value: curvedAnimation.value,
                  min: 0.0,
                  max: 1.0,
                  padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
                  onChanged: null,
                ),
              ],
            ),
          );
        }

        return Card(
          child: ListTile(
            leading: Icon(Icons.question_mark_rounded),
            title: Text('Unknown Animation Type'),
            subtitle: Text(animation.instance.identityHashCode!.toRadixString(16)),
          ),
        );
      },
    );
  }
}
