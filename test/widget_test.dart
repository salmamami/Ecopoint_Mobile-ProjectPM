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

  testWidgets('auth gate restores a customer session to customer home', (
    WidgetTester tester,
  ) async {
    final service = _FakeAuthService(
      session: session,
      partners: [partner],
      restoreExistingSession: true,
    );
    await tester.pumpWidget(EcoPointApp(authService: service));
    await tester.pumpAndSettle();

    expect(find.text('Halo, testuser!'), findsOneWidget);
    expect(find.text('Mitra tabungan saya'), findsOneWidget);
  });

  testWidgets('partner sessions open the partner dashboard', (
    WidgetTester tester,
  ) async {
    final partnerSession = AuthSession(
      accessToken: 'partner-token',
      user: const AuthUser(
        id: 'partner-user',
        username: 'mitra',
        email: 'mitra@example.com',
        role: 'PARTNER',
      ),
    );
    final service = _FakeAuthService(
      session: partnerSession,
      partners: [partner],
      restoreExistingSession: true,
    );
    await tester.pumpWidget(EcoPointApp(authService: service));
    await tester.pumpAndSettle();

    expect(find.text('DASHBOARD MITRA'), findsOneWidget);
    expect(find.text('Data nasabah'), findsOneWidget);
    expect(find.text('Nasabah'), findsOneWidget);
  });

  testWidgets('profile allows a user to log out', (WidgetTester tester) async {
    final service = _FakeAuthService(
      session: session,
      partners: [partner],
      restoreExistingSession: true,
    );
    await tester.pumpWidget(EcoPointApp(authService: service));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('Akun Nasabah'), findsOneWidget);

    await tester.tap(find.text('Keluar dari akun'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('welcome-login')), findsOneWidget);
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
    expect(find.text('Halo, testuser!'), findsOneWidget);
    expect(find.text('Mitra tabungan saya'), findsOneWidget);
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

  testWidgets(
    'registration reports partner loading errors and disables submit',
    (WidgetTester tester) async {
      final service = _FakeAuthService(
        session: session,
        partners: const [],
        partnerLoadError: const AuthApiException(
          'Koneksi ke server terputus. Coba lagi.',
        ),
      );
      await tester.pumpWidget(
        MaterialApp(home: RegisterScreen(authService: service)),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Daftar mitra gagal dimuat: Koneksi ke server terputus. Coba lagi.',
        ),
        findsOneWidget,
      );
      final submitButton = tester.widget<ElevatedButton>(
        find.descendant(
          of: find.byKey(const Key('register-submit')),
          matching: find.byType(ElevatedButton),
        ),
      );
      expect(submitButton.onPressed, isNull);
    },
  );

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
    expect(find.text('Halo, testuser!'), findsOneWidget);
    expect(find.text('Mitra tabungan saya'), findsOneWidget);
  });
}

class _FakeAuthService implements AuthService {
  final AuthSession session;
  final List<AuthPartner> partners;
  final bool restoreExistingSession;
  final Object? partnerLoadError;
  int loginCalls = 0;
  int registerCalls = 0;

  _FakeAuthService({
    required this.session,
    required this.partners,
    this.restoreExistingSession = false,
    this.partnerLoadError,
  });

  @override
  Future<AuthSession?> restoreSession() async =>
      restoreExistingSession ? session : null;

  @override
  Future<List<AuthPartner>> listPartners() async {
    if (partnerLoadError != null) throw partnerLoadError!;
    return partners;
  }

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
