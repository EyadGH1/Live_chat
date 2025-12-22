import 'package:flutter/material.dart';
import 'package:namer_app/router.dart';
import 'package:provider/provider.dart';
import 'services/chat_service.dart';
import 'services/auth_service.dart';

void main() async {
  // Required to ensure Flutter is ready before calling async services
  WidgetsFlutterBinding.ensureInitialized();

  final chatService = ChatService();

  // We don't call .connect() here because the user might not be logged in yet.
  // Instead, the ChatService will handle connection once it has user data.
  final authService = AuthService();
  await authService.clearUserData();
  
  runApp(
    ChangeNotifierProvider(
      create: (context) => chatService,
      child: const MainApp(),
    ),
  );
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
        routerConfig: router,
        title: 'LiveChat App',
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark());
  }
}
