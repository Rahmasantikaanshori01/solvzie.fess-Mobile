import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/main.dart';
import 'package:mobile/features/splash/splash_screen.dart';

void main() {
  testWidgets('Solvzie.fess app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.byType(MaterialApp), findsOneWidget);

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.title, 'Solvzie.fess');

    expect(find.byType(SplashScreen), findsOneWidget);
  });
}
