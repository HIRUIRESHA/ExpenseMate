import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:projects/pages/LoginPage.dart';
import 'package:projects/pages/MainNavigationPage.dart';
import 'package:projects/pages/SignUpPage.dart';
import 'package:projects/pages/WelcomePage.dart';
import 'package:projects/pages/HomePage.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: Firebase.initializeApp(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const MaterialApp(
            home: Scaffold(
              body: Center(child: CircularProgressIndicator()),
            ),
          );
        }
        if (snapshot.hasError) {
          return MaterialApp(
            home: Scaffold(
              body: Center(child: Text('Firebase init failed: ${snapshot.error}')),
            ),
          );
        }

        return MaterialApp(
          title: 'Flutter Demo',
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
            '/home': (context) =>  HomePage(),
          },
        );
      },
    );
  }
}
