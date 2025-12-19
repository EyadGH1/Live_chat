import 'package:flutter/material.dart';
import 'package:namer_app/router.dart';
import 'package:provider/provider.dart';
import 'services/chat_service.dart';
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
    return MaterialApp.router(
      routerConfig: router,
      title: 'LiveChat App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark()
    );
  }
}
