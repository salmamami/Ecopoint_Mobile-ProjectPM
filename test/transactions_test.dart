import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:ecopoint_mobile/features/auth/data/auth_api.dart';
import 'package:ecopoint_mobile/features/home/presentation/home_screen.dart';
import 'package:ecopoint_mobile/features/transactions/data/transactions_api.dart';
import 'package:ecopoint_mobile/features/transactions/presentation/transaction_flow.dart';

const _customerId = '89eb2546-8388-4a2d-b1ab-d387f8a6c712';
const _customerSession = AuthSession(
  accessToken: 'customer-token',
  user: AuthUser(
    id: _customerId,
    username: 'nasabah',
    email: 'nasabah@example.com',
    role: 'CUSTOMER',
    partnerId: 'partner-1',
    partnerName: 'Bank Eco',
  ),
);

void main() {
  test('customer QR payload accepts only EcoPoint customer identifiers', () {
    final payload = customerQrPayload(_customerId);

    expect(parseCustomerQr(payload), _customerId);
    expect(
      parseCustomerQr('https://example.com/customer/$_customerId'),
      isNull,
    );
    expect(parseCustomerQr('ecopoint://customer/not-an-id'), isNull);
  });

  testWidgets('customer can open their deposit QR from the home navigation', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(
          session: _customerSession,
          onLogout: () {},
          isLoggingOut: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.qr_code_scanner_rounded).last);
    await tester.pumpAndSettle();

    expect(
      find.text('Tunjukkan QR ini ke mitra untuk setor sampah'),
      findsOneWidget,
    );
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.text('nasabah'), findsOneWidget);
  });

  testWidgets('customer transaction history displays real deposit records', (
    WidgetTester tester,
  ) async {
    final service = _FakeTransactionsService(
      deposits: [
        WasteDeposit(
          id: 'deposit-1',
          customerId: _customerId,
          customerName: 'nasabah',
          partnerName: 'Bank Eco',
          weightKg: 1.25,
          createdAt: DateTime.utc(2026, 12, 10, 10, 30),
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DepositHistoryScreen(
            session: _customerSession,
            isPartner: false,
            transactionsService: service,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Total 1,25 Kg'), findsOneWidget);
    expect(find.text('Bank Eco'), findsOneWidget);
    expect(find.text('1,25 Kg'), findsOneWidget);
  });
}

class _FakeTransactionsService implements TransactionsService {
  _FakeTransactionsService({required this.deposits});

  final List<WasteDeposit> deposits;

  @override
  Future<DepositMember> findMember({
    required String customerId,
    required String accessToken,
  }) async => throw UnimplementedError();

  @override
  Future<List<WasteDeposit>> listDeposits({
    required String accessToken,
  }) async => deposits;

  @override
  Future<WasteDeposit> recordDeposit({
    required String customerId,
    required double weightKg,
    required String accessToken,
  }) async => throw UnimplementedError();
}
