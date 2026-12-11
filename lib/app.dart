import 'package:booking_futsal/core/router/app_router.dart';
import 'package:booking_futsal/core/theme/app_theme.dart';
import 'package:flutter/material.dart';

class BookingFutsalApp extends StatelessWidget {
  const BookingFutsalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Booking Futsal',
      theme: AppTheme.light,
      routerConfig: appRouter,
      debugShowCheckedModeBanner: false,
    );
  }
}
