import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ecopoint_mobile/features/auth/presentation/auth_flow.dart';
import 'package:ecopoint_mobile/main.dart';

void main() {
  testWidgets('onboarding leads to the welcome screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const EcoPointApp());

    expect(find.text('Menabung Dengan Sampah'), findsOneWidget);

    await tester.drag(
      find.byKey(const Key('onboarding-pages')),
      const Offset(-700, 0),
    );
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const Key('onboarding-pages')),
      const Offset(-700, 0),
    );
    await tester.pumpAndSettle();

    expect(find.text('Lingkungan bersih'), findsOneWidget);
    await tester.tap(find.byKey(const Key('onboarding-enter')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('welcome-login')), findsOneWidget);
    expect(find.byKey(const Key('welcome-register')), findsOneWidget);
  });

  testWidgets('login form validates required credentials', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Username wajib diisi'), findsOneWidget);
    expect(find.text('Password wajib diisi'), findsOneWidget);
  });
}
