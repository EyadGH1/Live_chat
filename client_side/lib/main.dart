import 'package:flutter/material.dart';
import 'package:namer_app/home_screen.dart';
import 'package:provider/provider.dart';
import 'chat_service.dart';
import 'chat_screen.dart';
import 'login_screen.dart';

void main() {
  final chatService = ChatService();
  chatService.connect();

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
    return MaterialApp(
      title: 'LiveChat App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      //home: const LoginScreen(),
      home: const HomeScreen(),
      // home: ChatScreen(),
    );
  }
}
