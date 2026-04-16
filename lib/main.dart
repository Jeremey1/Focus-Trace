import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/session_provider.dart';
import 'screens/home_screen.dart';
import 'services/app_update_service.dart';
import 'services/focus_tone_service.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FocusTraceApp());
}

class FocusTraceApp extends StatelessWidget {
  const FocusTraceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SessionProvider()),
        ChangeNotifierProvider(create: (_) => FocusToneService()),
        ChangeNotifierProvider(create: (_) => AppUpdateService()..load()),
      ],
      child: MaterialApp(
        title: 'FocusTrace',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.system,
        home: const HomeScreen(),
      ),
    );
  }
}
