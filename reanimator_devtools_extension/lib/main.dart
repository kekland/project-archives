import 'package:devtools_app_shared/ui.dart';
import 'package:devtools_app_shared/utils.dart';
import 'package:devtools_extensions/devtools_extensions.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:reanimator_devtools_extension/proxies/animation_proxy.dart';
import 'package:reanimator_devtools_extension/reanimator.dart';
import 'package:graphite/graphite.dart';
import 'package:reanimator_devtools_extension/widgets/curve_editor_widget.dart';
import 'package:reanimator_devtools_extension/widgets/curve_preview_graph_widget.dart';
import 'package:reanimator_devtools_extension/widgets/windows/window_root_navigator.dart';

void main() {
  setGlobal(IdeTheme, getIdeTheme());
  EquatableConfig.stringify = true;
  runApp(const ReanimatorExtension());
}

class ReanimatorExtension extends StatelessWidget {
  const ReanimatorExtension({super.key});

  @override
  Widget build(BuildContext context) {
    return DevToolsExtension(
      child: Stack(
        children: [
          InteractiveViewer(
            boundaryMargin: const EdgeInsets.all(double.infinity),
            constrained: false,
            minScale: 0.01,
            maxScale: 100.0,
            child: ReanimatorPage(),
          ),
          WindowRootNavigator(),
        ],
      ),
    );
  }
}

class ReanimatorPage extends StatefulWidget {
  const ReanimatorPage({super.key});

  @override
  State<ReanimatorPage> createState() => _ReanimatorPageState();
}

class _ReanimatorPageState extends State<ReanimatorPage> {
  final reanimator = Reanimator();

  @override
  void dispose() {
    reanimator.dispose();
    super.dispose();
  }

  @override
  void reassemble() {
    super.reassemble();
    reanimator.reassemble();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: reanimator,
      builder: (context, child) {
        context.watch<Reanimator>();

        final list = reanimator.proxies.map((e) {
          return NodeInput(
            id: e.instance.id!,
            size: switch (e) {
              AnimationControllerProxy _ => const NodeSize(width: 480.0, height: 240.0),
              CurvedAnimationProxy _ => const NodeSize(width: 320.0, height: 156.0),
              _ => null,
            },
            next: [
              for (final c in e.children)
                EdgeInput(
                  outcome: c.instance.id!,
                  type: EdgeArrowType.one,
                ),
            ],
          );
        });

        if (list.isEmpty) return const Center(child: Text('No animations found'));

        return DirectGraph(
          list: list.toList(),
          orientation: MatrixOrientation.Vertical,
          nodeBuilder: (context, node) {
            final proxy = reanimator.proxies.firstWhere((e) => e.instance.id == node.id);

            return switch (proxy) {
              AnimationControllerProxy p => AnimationControllerProxyWidget(proxy: p),
              CurvedAnimationProxy p => CurvedAnimationProxyWidget(proxy: p),
              _ => Placeholder(),
            };
          },
          styleBuilder: (e) => EdgeStyle(
            tipLength: 0.0,
            linePaint: Paint()
              ..color = Colors.white
              ..strokeWidth = 0.0
              ..style = PaintingStyle.stroke,
            lineStyle: LineStyle.solid,
          ),
          defaultCellSize: Size(480.0, 160.0),
          cellPadding: EdgeInsets.all(16.0),
        );
      },
    );
  }
}

class AnimationControllerProxyWidget extends StatelessWidget {
  const AnimationControllerProxyWidget({super.key, required this.proxy});

  final AnimationControllerProxy proxy;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: proxy,
      builder: (context, _) => AnimationProxyTemplateWidget(
        proxy: proxy,
        children: [
          ListTile(
            leading: const Icon(Icons.animation_rounded),
            title: Text(proxy.debugLabel ?? 'Controller'),
            subtitle: Text('(#${shortHash(proxy.instance.identityHashCode!)})'),
            trailing: Chip(
              avatar: Icon(switch (proxy.status) {
                AnimationStatus.forward => Icons.play_arrow_rounded,
                AnimationStatus.reverse => Icons.arrow_back_rounded,
                AnimationStatus.completed => Icons.check_rounded,
                AnimationStatus.dismissed => Icons.stop_rounded,
              }),
              label: Text(proxy.status.name),
            ),
          ),
          Column(
            children: [
              // todo: unbounded
              Slider(
                value: proxy.value,
                onChanged: (v) => proxy.value = v,
                min: proxy.lowerBound,
                max: proxy.upperBound,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class CurvedAnimationProxyWidget extends StatelessWidget {
  const CurvedAnimationProxyWidget({super.key, required this.proxy});

  final CurvedAnimationProxy proxy;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: proxy,
      builder: (context, _) => AnimationProxyTemplateWidget(
        proxy: proxy,
        onTap: () {
          showCurveEditorWindow(
            context,
            initialCurve: proxy.curve,
            onCurveChanged: (c) => proxy.curve = c,
          );
        },
        children: [
          ListTile(
            onTap: () {
              showCurveEditorWindow(
                context,
                initialCurve: proxy.curve,
                onCurveChanged: (c) => proxy.curve = c,
              );
            },
            dense: true,
            leading: CurvePreviewGraphWidget(
              size: 24.0,
              transform: proxy.curve.transform,
              curveColor: Colors.blue,
            ),
            title: Text('Curved'),
            subtitle: Text(findCurveName(proxy.data.curve)),
          ),
          ListTile(
            onTap: () => showCurveEditorWindow(
              context,
              initialCurve: proxy.reverseCurve,
              onCurveChanged: (c) => proxy.reverseCurve = c,
            ),
            dense: true,
            leading: CurvePreviewGraphWidget(
              size: 24.0,
              transform: proxy.reverseCurve?.transform ?? proxy.curve.transform,
              curveColor: Colors.red,
            ),
            title: Text('Reverse curve'),
            subtitle: Text(proxy.reverseCurve != null ? findCurveName(proxy.reverseCurve) : 'None'),
          ),
          Slider(value: proxy.value, onChanged: null, min: 0.0, max: 1.0),
        ],
      ),
    );
  }
}

class AnimationProxyTemplateWidget extends StatelessWidget {
  const AnimationProxyTemplateWidget({
    super.key,
    required this.proxy,
    this.onTap,
    this.children = const [],
  });

  final VoidCallback? onTap;
  final AnimationProxy<dynamic, dynamic> proxy;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        child: OutlineDecoration(
          child: Column(
            children: [
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}
