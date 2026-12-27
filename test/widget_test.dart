import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ethiomarket_price/main.dart';

void main() {
  testWidgets('EthioMarketApp renders', (WidgetTester tester) async {
    await tester.pumpWidget(const EthioMarketApp());
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
