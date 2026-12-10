import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ecopoint_mobile/features/auth/data/auth_api.dart';
import 'package:ecopoint_mobile/features/auth/presentation/auth_flow.dart';
import 'package:ecopoint_mobile/main.dart';

void main() {
  const partner = AuthPartner(id: 'partner-1', name: 'Partner Demo');
  const session = AuthSession(
    accessToken: 'test-token',
    user: AuthUser(
      id: 'user-1',
      username: 'testuser',
      email: 'test@example.com',
      role: 'CUSTOMER',
      partnerId: 'partner-1',
      partnerName: 'Partner Demo',
    ),
  );

  testWidgets('onboarding leads to the welcome screen', (
    WidgetTester tester,
  ) async {
    final service = _FakeAuthService(session: session, partners: [partner]);
    await tester.pumpWidget(EcoPointApp(authService: service));
    await tester.pumpAndSettle();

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

  testWidgets('auth gate restores an existing session', (
    WidgetTester tester,
  ) async {
    final service = _FakeAuthService(
      session: session,
      partners: [partner],
      restoreExistingSession: true,
    );
    await tester.pumpWidget(EcoPointApp(authService: service));
    await tester.pumpAndSettle();

    expect(find.text('Berhasil masuk, testuser'), findsOneWidget);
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

  testWidgets('login shows the authenticated account after success', (
    WidgetTester tester,
  ) async {
    final service = _FakeAuthService(session: session, partners: [partner]);
    await tester.pumpWidget(
      MaterialApp(home: LoginScreen(authService: service)),
    );

    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('login-username')),
        matching: find.byType(TextFormField),
      ),
      'testuser',
    );
    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('login-password')),
        matching: find.byType(TextFormField),
      ),
      'secure-password',
    );
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();

    expect(service.loginCalls, 1);
    expect(find.text('Berhasil masuk, testuser'), findsOneWidget);
    expect(find.text('Nasabah'), findsOneWidget);
  });

  testWidgets('registration lists partners returned by the auth service', (
    WidgetTester tester,
  ) async {
    final service = _FakeAuthService(session: session, partners: [partner]);
    await tester.pumpWidget(
      MaterialApp(home: RegisterScreen(authService: service)),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('register-partner')), findsOneWidget);
    await tester.tap(find.byKey(const Key('register-partner')));
    await tester.pumpAndSettle();

    expect(find.text('Partner Demo'), findsOneWidget);
  });

  testWidgets('registration submits customer details and opens the session', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(430, 950);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final service = _FakeAuthService(session: session, partners: [partner]);
    await tester.pumpWidget(
      MaterialApp(home: RegisterScreen(authService: service)),
    );
    await tester.pumpAndSettle();

    Future<void> enterField(String key, String value) {
      return tester.enterText(
        find.descendant(
          of: find.byKey(Key(key)),
          matching: find.byType(TextFormField),
        ),
        value,
      );
    }

    await enterField('register-username', 'newuser');
    await enterField('register-email', 'newuser@example.com');
    await enterField('register-password', 'secure-password');
    await enterField('register-confirm-password', 'secure-password');

    await tester.tap(find.byKey(const Key('register-partner')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Partner Demo').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('register-submit')));
    await tester.pumpAndSettle();

    expect(service.registerCalls, 1);
    expect(find.text('Berhasil masuk, testuser'), findsOneWidget);
  });
}

class _FakeAuthService implements AuthService {
  final AuthSession session;
  final List<AuthPartner> partners;
  final bool restoreExistingSession;
  int loginCalls = 0;
  int registerCalls = 0;

  _FakeAuthService({
    required this.session,
    required this.partners,
    this.restoreExistingSession = false,
  });

  @override
  Future<AuthSession?> restoreSession() async =>
      restoreExistingSession ? session : null;

  @override
  Future<List<AuthPartner>> listPartners() async => partners;

  @override
  Future<AuthSession> login({
    required String username,
    required String password,
  }) async {
    loginCalls++;
    return session;
  }

  @override
  Future<AuthSession> register({
    required String username,
    required String email,
    required String password,
    required String partnerId,
  }) async {
    registerCalls++;
    return session;
  }

  @override
  Future<void> logout() async {}
}
