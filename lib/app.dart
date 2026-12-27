import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/fuel_repository.dart';
import 'screens/home_screen.dart';
import 'theme/app_theme.dart';

class AppScope extends InheritedNotifier<FuelRepository> {
  const AppScope({
    super.key,
    required FuelRepository repository,
    required super.child,
  }) : super(notifier: repository);

  static FuelRepository of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope tidak ditemukan');
    return scope!.notifier!;
  }
}

class LogBbmApp extends StatefulWidget {
  const LogBbmApp({super.key, required this.repository});

  final FuelRepository repository;

  @override
  State<LogBbmApp> createState() => _LogBbmAppState();
}

class _LogBbmAppState extends State<LogBbmApp> {
  @override
  void initState() {
    super.initState();
    widget.repository.load();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      repository: widget.repository,
      child: MaterialApp(
        title: 'Log BBM',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        locale: const Locale('id', 'ID'),
        supportedLocales: const [Locale('id', 'ID')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (context, child) {
          return ColoredBox(
            color: AppColors.frame,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: ColoredBox(
                  color: AppColors.background,
                  child: child ?? const SizedBox.shrink(),
                ),
              ),
            ),
          );
        },
        home: const HomeScreen(),
      ),
    );
  }
}
