import 'package:flutter/material.dart';

import 'screens/home_screen.dart';

void main() {
  runApp(const AppVentasTienda());
}

class AppVentasTienda extends StatelessWidget {
  const AppVentasTienda({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ventas Tienda',
      theme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}
