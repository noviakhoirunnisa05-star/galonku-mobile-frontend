import 'package:flutter/material.dart';
 Fira
import 'features/auth/presentation/screens/login_screen.dart';
import 'features/auth/presentation/screens/register_screen.dart';
import 'features/cart/presentation/screens/cart_screen.dart' hide CheckoutScreen;
import 'features/chatbot/presentation/screens/chatbot_screen.dart';
import 'features/checkout/presentation/screens/checkout_screen.dart';
import 'features/profile/presentation/screens/profile_screen.dart';

laudy
import 'package:galonku_mobile_frontend/features/auth/presentation/screens/register_screen.dart';
import 'package:galonku_mobile_frontend/features/cart/presentation/screens/cart_screen.dart';
import 'package:galonku_mobile_frontend/features/chatbot/presentation/screens/chatbot_screen.dart';
import 'package:galonku_mobile_frontend/features/checkout/presentation/screens/checkout_screen.dart';
import 'package:galonku_mobile_frontend/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:galonku_mobile_frontend/features/delivery/presentation/screens/delivery_method_screen.dart';
import 'package:galonku_mobile_frontend/features/history/presentation/screens/order_history_screen.dart';
import 'package:galonku_mobile_frontend/features/profile/presentation/screens/profile_screen.dart';
 main



import 'features/onboarding/presentation/screens/onboarding_screen.dart';
import 'features/auth/presentation/screens/login_screen.dart';
import 'features/auth/presentation/screens/register_screen.dart';

import 'features/dashboard/presentation/screens/dashboard_screen.dart';
import 'features/product/presentation/screens/product_list_screen.dart';
import 'features/cart/presentation/screens/cart_screen.dart';


import 'features/checkout/presentation/screens/checkout_screen.dart';
import 'features/delivery/presentation/screens/delivery_method_screen.dart';
import 'features/payment/presentation/screens/qris_payment_screen.dart';


import 'features/order_tracking/presentation/screens/order_tracking_screen.dart';
import 'features/history/presentation/screens/order_history_screen.dart';
import 'features/profile/presentation/screens/profile_screen.dart';
import 'features/chatbot/presentation/screens/chatbot_screen.dart';
 main

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
 laudy
      debugShowCheckedModeBanner: false,
      title: 'GalonKu',
      theme: ThemeData(
        fontFamily: 'Sans-Serif',
        primarySwatch: Colors.blue,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0061D5)),
        useMaterial3: true,
      ),
 Fira
      initialRoute: '/login',
      routes: {
        '/login': (context) => const LoginScreen(),

      // Sementara untuk mengetes Metode Pengiriman; kembalikan ke DashboardScreen() jika sudah selesai
      home: const DeliveryMethodScreen(),
      routes: {
        '/dashboard': (context) => const DashboardScreen(),
        '/delivery-method': (context) => const DeliveryMethodScreen(),

      // ==========================================
      // APP CONFIGURATION
      // ==========================================
      title: 'GalonKu',
      debugShowCheckedModeBanner: false,

      // ==========================================
      // THEME
      // ==========================================
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0756C9),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),

      // ==========================================
      // ROUTING ALUR APLIKASI
      // ==========================================
      initialRoute: '/onboarding',
      routes: {
        '/onboarding': (context) => const OnboardingScreen(),
        '/login': (context) => const LoginScreen(),
 main
 main
        '/register': (context) => const RegisterScreen(),
        '/dashboard': (context) => const DashboardScreen(),
        '/products': (context) => const ProductListScreen(),
        '/cart': (context) => const CartScreen(),
        '/checkout': (context) => const CheckoutScreen(),
 Fira

 laudy

       '/delivery': (context) => const DeliveryMethodScreen(),
        '/payment': (context) => const QrisPaymentScreen(),
        '/tracking': (context) => const OrderTrackingScreen(),
 main
        '/history': (context) => const OrderHistoryScreen(),
        '/profile': (context) => const ProfileScreen(),
 main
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