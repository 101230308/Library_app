import 'package:flutter/material.dart';
import 'package:library_app/screens/AdminDashboard.dart';
import 'package:library_app/screens/LibraryDashboard.dart';
import 'package:library_app/screens/login.dart';
import 'package:library_app/screens/register.dart';

void main() {
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home:
          LibraryDashboard(), // Change this to AdminDashboard() if you want to test the admin dashboard
    );
  }
}
