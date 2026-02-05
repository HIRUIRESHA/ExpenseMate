import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:projects/pages/LoginPage.dart';
import 'package:projects/pages/MainNavigationPage.dart';
import 'package:projects/pages/SignUpPage.dart';
import 'package:projects/pages/WelcomePage.dart';
import 'package:projects/pages/HomePage.dart';

import 'package:projects/services/NotificationService.dart';

import 'package:timezone/data/latest.dart' as tz;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp();

  // Initialize Timezones for notifications
  tz.initializeTimeZones();

  // Initialize Notifications
  final notificationService = NotificationService();
  await notificationService.init();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ExpenseMate',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: FirebaseAuth.instance.currentUser == null
          ? const WelcomePage()
          : const MainNavigationPage(),
      routes: {
        '/welcome': (context) => const WelcomePage(),
        '/login': (context) => const LoginPage(),
        '/signup': (context) => const SignUpPage(),
        '/main': (context) => const MainNavigationPage(),
        '/home': (context) => HomePage(),
      },
    );
  }
}
