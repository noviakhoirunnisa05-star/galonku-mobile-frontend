import 'package:flutter/material.dart';
import 'features/auth/presentation/screens/login_screen.dart';
import 'features/auth/presentation/screens/register_screen.dart';
import 'features/cart/presentation/screens/cart_screen.dart' hide CheckoutScreen;
import 'features/chatbot/presentation/screens/chatbot_screen.dart';
import 'features/checkout/presentation/screens/checkout_screen.dart';
import 'features/profile/presentation/screens/profile_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GalonKu',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0061D5)),
        useMaterial3: true,
      ),
      initialRoute: '/login',
      routes: {
        '/login': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/cart': (context) => const CartScreen(),
        '/checkout': (context) => const CheckoutScreen(),
        '/chatbot': (context) => const ChatbotScreen(),
        '/profile': (context) => const ProfileScreen(),
        // Fallback sementara jika tombol bottom bar menekan route fitur teman yang belum di-merge
        '/dashboard': (context) => const CartScreen(),
        '/products': (context) => const CartScreen(),
        '/history': (context) => const ProfileScreen(),
      },
    );
  }
}