import 'package:flutter/material.dart';

import 'features/auth/presentation/auth_flow.dart';

void main() {
  runApp(const EcoPointApp());
}

class EcoPointApp extends StatelessWidget {
  const EcoPointApp({super.key});

  @override
  Widget build(BuildContext context) {
    const primaryGreen = Color(0xFF2D7A40);

    return MaterialApp(
      title: 'EcoPoint',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: primaryGreen),
        fontFamily: 'Poppins',
        scaffoldBackgroundColor: Colors.white,
        useMaterial3: false,
      ),
      home: const IntroCarousel(),
    );
  }
}
