import 'dart:math';

import 'package:flutter/material.dart';
import 'package:liquid_glass/liquid_glass_container.dart';
import 'package:liquid_glass/liquid_glass_scope.dart';

void main() {
  runApp(const DemoApp());
}

class DemoApp extends StatelessWidget {
  const DemoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Liquid Glass Demo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.blue),
      home: DemoPage(),
    );
  }
}

class DemoPage extends StatefulWidget {
  const DemoPage({super.key});

  @override
  State<DemoPage> createState() => _DemoPageState();
}

class _DemoPageState extends State<DemoPage> {
  Offset? _circlePosition;
  int _bg = 0;

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerHover: (event) {
        setState(() {
          _circlePosition = event.localPosition;
        });
      },
      child: LiquidGlassScope(
        child: Scaffold(
          backgroundColor: Colors.black,
          body: Stack(
            children: [
              if (_bg == 0)
                Positioned.fill(
                  child: Image.network(
                    'https://images.pexels.com/photos/4017166/pexels-photo-4017166.jpeg?cs=srgb&dl=pexels-jenny-uhling-2262740-4017166.jpg&fm=jpg',
                    fit: BoxFit.cover,
                  ),
                )
              else if (_bg == 1)
                Positioned.fill(
                  child: Column(
                    children: [
                      Expanded(child: Container(color: Colors.white)),
                      Expanded(child: Container(color: Colors.grey.shade900)),
                    ],
                  ),
                )
              else if (_bg == 2)
                Positioned.fill(
                  child: ExampleAppPage(),
                ),
              OverflowBar(
                children: [
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _bg = (_bg - 1) % 3;
                      });
                    },
                    child: const Text('Previous'),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _bg = (_bg + 1) % 3;
                      });
                    },
                    child: const Text('Next'),
                  ),
                ],
              ),
              Positioned(
                left: (_circlePosition?.dx ?? 0) - 50,
                top: (_circlePosition?.dy ?? 0) - 50,
                child: LiquidGlassContainer(
                  child: Container(
                    width: 100.0,
                    height: 100.0,
                    alignment: Alignment.center,
                    // child: Text('Drag!'),
                  ),
                ),
              ),
              Center(
                child: LiquidGlassContainer(
                  child: Container(
                    width: 200.0,
                    height: 100.0,
                    alignment: Alignment.center,
                    // child: Text('Big container'),
                  ),
                ),
              ),
              Positioned(
                bottom: 16.0,
                right: 16.0,
                child: LiquidGlassContainer(
                  child: Container(
                    width: 64.0,
                    height: 64.0,
                    alignment: Alignment.center,
                    child: Icon(Icons.add_rounded, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ExampleAppPage extends StatelessWidget {
  const ExampleAppPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: ThemeData.dark(),
      child: Scaffold(
        appBar: AppBar(title: const Text('Example App')),
        body: ListView.builder(
          itemCount: 100,
          itemBuilder: (context, index) {
            return ListTile(
              title: Text('Item $index'),
              subtitle: Text('This is the subtitle for item $index'),
              leading: Icon(Icons.star),
              trailing: Icon(Icons.arrow_forward),
            );
          },
        ),
      ),
    );
  }
}

class _DemoPage2 extends StatefulWidget {
  const _DemoPage2({super.key});

  @override
  State<_DemoPage2> createState() => __DemoPage2State();
}

class __DemoPage2State extends State<_DemoPage2> with TickerProviderStateMixin {
  final _ballRadii = <double>[];
  final _ballControllers = <AnimationController>[];
  final _ballAnimations = <Animation<Offset>>[];
  final _ballTweens = <Tween<Offset>>[];

  @override
  void initState() {
    super.initState();
    final random = Random();

    for (int i = 0; i < 20; i++) {
      final radius = random.nextDouble() * 60 + 35;
      _ballRadii.add(radius);

      final controller = AnimationController(
        vsync: this,
        duration: Duration(milliseconds: random.nextInt(2000) + 1000),
      );
      _ballControllers.add(controller);

      final tween = Tween<Offset>(
        begin: Offset.zero,
        end: Offset(
          random.nextDouble() * 2 - 1,
          random.nextDouble() * 2 - 1,
        ),
      );
      _ballTweens.add(tween);

      final animation = tween.animate(CurvedAnimation(
        parent: controller,
        curve: Curves.easeInOut,
      ));
      _ballAnimations.add(animation);

      controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    for (final controller in _ballControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LiquidGlassScope(
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              'https://images.pexels.com/photos/4017166/pexels-photo-4017166.jpeg?cs=srgb&dl=pexels-jenny-uhling-2262740-4017166.jpg&fm=jpg',
              fit: BoxFit.fill,
            ),
            ...List.generate(_ballRadii.length, (index) {
              return Center(
                child: AnimatedBuilder(
                  animation: _ballControllers[index],
                  builder: (context, child) {
                    return FractionalTranslation(
                      translation: _ballAnimations[index].value * 4,
                      child: LiquidGlassContainer(
                        child: Container(
                          width: _ballRadii[index] * 2,
                          height: _ballRadii[index] * 2,
                        ),
                      ),
                    );
                  },
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
