import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/app_services.dart';
import '../screens/splash_screen.dart';
import 'theme.dart';

class FridgeApp extends StatelessWidget {
  const FridgeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: AppServices.instance,
      child: Consumer<AppServices>(
        builder: (context, app, _) {
          return MaterialApp(
            title: "What's in My Fridge?",
            debugShowCheckedModeBanner: false,
            themeMode: app.themeMode,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            home: const SplashScreen(),
          );
        },
      ),
    );
  }
}
