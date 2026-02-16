import 'package:flutter/material.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(const AmblyoReaderApp());
}

class AmblyoReaderApp extends StatelessWidget {
  const AmblyoReaderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Amblyo Reader',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}
