import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'chat_service.dart';
import 'chat_screen.dart'; // <-- NUEVO

void main() {
  // 1. Inicializa el ChatService y conecta al servidor Socket.IO
  final chatService = ChatService();
  chatService.connect();

  runApp(
    // 2. Envuelve la aplicación con el Provider para que todos los widgets puedan acceder al servicio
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
      // 3. Reemplaza "Hello World!" con la pantalla de chat
      home: ChatScreen(), 
    );
  }
}