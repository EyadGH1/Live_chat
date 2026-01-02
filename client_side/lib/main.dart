import 'package:flutter/material.dart';
import 'package:namer_app/router.dart';
import 'package:provider/provider.dart';
import 'theme/theme_provider.dart';
import 'theme/app_theme.dart';
import 'services/chat_service.dart';
import 'services/auth_service.dart';

void main() async {
  // Required to ensure Flutter is ready before calling async services
  WidgetsFlutterBinding.ensureInitialized();

  //await AuthService().clearUserData();

  final chatService = ChatService();
  
  runApp(
    MultiProvider(providers: [
      ChangeNotifierProvider(create: (_) => chatService),
      ChangeNotifierProvider(create: (_) => ThemeProvider()),
    ],
    child: const MainApp(),
    ),
  );
}

class MainApp extends StatelessWidget { 
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, _) {
        return MaterialApp.router(
          routerConfig: router,
          title: 'LiveChat App',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeProvider.themeMode,
        );
      },
    );
  }
}