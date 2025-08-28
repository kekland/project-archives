import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:reanimator/src/pages/home_page.dart';
import 'package:reanimator/src/service/vm_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ReanimatorApp());
}

class ReanimatorApp extends StatelessWidget {
  const ReanimatorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => VmService(),
      child: MaterialApp(
        title: 'Reanimator',
        debugShowCheckedModeBanner: false,
        theme: ThemeData.from(
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.purple,
            brightness: Brightness.dark,
            dynamicSchemeVariant: DynamicSchemeVariant.expressive,
          ),
        ),
        home: HomePage(),
      ),
    );
  }
}
