import 'package:flutter/material.dart';
import 'core/state/eko_app_state.dart';
import 'core/theme/eko_theme.dart';
import 'features/auth/presentation/screens/login_screen.dart';

void main() {
  runApp(const EkoMobileApp());
}

class EkoMobileApp extends StatefulWidget {
  const EkoMobileApp({
    super.key,
    this.useMockData = false,
  });

  final bool useMockData;

  @override
  State<EkoMobileApp> createState() => _EkoMobileAppState();
}

class _EkoMobileAppState extends State<EkoMobileApp> {
  ThemeMode _themeMode = ThemeMode.light;
  late final EkoAppState _appState;

  @override
  void initState() {
    super.initState();
    _appState = EkoAppState(useMockData: widget.useMockData);
  }

  void _toggleTheme() {
    setState(() {
      _themeMode =
          _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EKO+',
      debugShowCheckedModeBanner: false,
      theme: EkoTheme.light,
      darkTheme: EkoTheme.dark,
      themeMode: _themeMode,
      scrollBehavior: const EkoScrollBehavior(),
      home: LoginScreen(
        appState: _appState,
        isDarkMode: _themeMode == ThemeMode.dark,
        onToggleTheme: _toggleTheme,
      ),
    );
  }
}

class EkoScrollBehavior extends MaterialScrollBehavior {
  const EkoScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return child;
  }

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    if (details.direction == AxisDirection.left ||
        details.direction == AxisDirection.right) {
      return child;
    }
    return super.buildScrollbar(context, child, details);
  }
}
