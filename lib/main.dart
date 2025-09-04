import 'package:flutter/material.dart';
import 'package:flutter_pemula/screen/home.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter CRUD',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color.fromARGB(255, 209, 97, 32)),
        useMaterial3: true,
        
      ),
      home: const Home(title: 'CRUD Basic Flutter Laravel'),
      debugShowCheckedModeBanner: false,
    );
  }
}