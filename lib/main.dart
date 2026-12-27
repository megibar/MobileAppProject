import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/theme/app_theme.dart';
import 'providers/market_provider.dart';
import 'screens/splash_screen.dart';

void main() {
  runApp(const EthioMarketApp());
}

class EthioMarketApp extends StatelessWidget {
  const EthioMarketApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => MarketProvider(),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'EthioMarket Price',
        theme: AppTheme.lightTheme,
        home: const SplashScreen(),
      ),
    );
  }
}
