import 'package:flutter/material.dart';

class MaterialWrapper extends StatelessWidget {
  const MaterialWrapper({
    super.key,
    required this.child,
    this.wrapWithNavigator = true,
  });

  final bool wrapWithNavigator;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DefaultTextEditingShortcuts(
      child: Shortcuts(
        shortcuts: WidgetsApp.defaultShortcuts,
        child: Actions(
          actions: WidgetsApp.defaultActions,
          child: Localizations(
            locale: const Locale('en', 'US'),
            delegates: const [
              DefaultWidgetsLocalizations.delegate,
              DefaultMaterialLocalizations.delegate,
            ],
            child: ListTileTheme(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Material(
                type: MaterialType.transparency,
                clipBehavior: Clip.none,
                child: wrapWithNavigator
                    ? Navigator(
                        onPopPage: (route, result) => route.didPop(result),
                        pages: [
                          MaterialPage(child: child),
                        ],
                      )
                    : child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
