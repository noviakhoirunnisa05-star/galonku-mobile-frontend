import 'package:flutter/material.dart';
import 'package:galonku_mobile_frontend/features/auth/presentation/screens/register_screen.dart';
import 'package:galonku_mobile_frontend/features/cart/presentation/screens/cart_screen.dart';
import 'package:galonku_mobile_frontend/features/chatbot/presentation/screens/chatbot_screen.dart';
import 'package:galonku_mobile_frontend/features/checkout/presentation/screens/checkout_screen.dart';
import 'package:galonku_mobile_frontend/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:galonku_mobile_frontend/features/delivery/presentation/screens/delivery_method_screen.dart';
import 'package:galonku_mobile_frontend/features/history/presentation/screens/order_history_screen.dart';
import 'package:galonku_mobile_frontend/features/profile/presentation/screens/profile_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'GalonKu',
      theme: ThemeData(
        fontFamily: 'Sans-Serif',
        primarySwatch: Colors.blue,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0061D5)),
        useMaterial3: true,
      ),
      // Sementara untuk mengetes Metode Pengiriman; kembalikan ke DashboardScreen() jika sudah selesai
      home: const DeliveryMethodScreen(),
      routes: {
        '/dashboard': (context) => const DashboardScreen(),
        '/delivery-method': (context) => const DeliveryMethodScreen(),
        '/register': (context) => const RegisterScreen(),
        '/cart': (context) => const CartScreen(),
        '/checkout': (context) => const CheckoutScreen(),
        '/history': (context) => const OrderHistoryScreen(),
        '/profile': (context) => const ProfileScreen(),
        '/chatbot': (context) => const ChatbotScreen(),
      },
    );
  }
}