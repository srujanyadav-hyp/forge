import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mybucket/screens/splash_screen.dart';

void main() {
  testWidgets('Splash renders branding', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SplashScreen(next: const SizedBox.shrink()),
      ),
    );
    await tester.pump();
    expect(find.text('MyBucket'), findsOneWidget);
  });
}
