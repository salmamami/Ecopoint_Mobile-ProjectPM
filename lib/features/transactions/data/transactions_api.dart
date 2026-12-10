import 'package:http/http.dart' as http;

import '../../auth/data/auth_api.dart';

class DepositMember {
  const DepositMember({
    required this.id,
    required this.username,
    required this.totalWeightKg,
  });

  final String id;
  final String username;
  final double totalWeightKg;

  factory DepositMember.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final username = json['username'];
    final totalWeightKg = json['totalWeightKg'];
    if (id is! String || username is! String || totalWeightKg is! num) {
      throw const AuthApiException('Data nasabah dari server tidak valid.');
    }
    return DepositMember(
      id: id,
      username: username,
      totalWeightKg: totalWeightKg.toDouble(),
    );
  }
}

class WasteDeposit {
  const WasteDeposit({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.weightKg,
    required this.createdAt,
    this.partnerName,
  });

  final String id;
  final String customerId;
  final String customerName;
  final double weightKg;
  final DateTime createdAt;
  final String? partnerName;

  factory WasteDeposit.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final customerId = json['customerId'];
    final customerName = json['customerName'];
    final weightKg = json['weightKg'];
    final createdAt = json['createdAt'];
    final partnerName = json['partnerName'];
    if (id is! String ||
        customerId is! String ||
        customerName is! String ||
        weightKg is! num ||
        createdAt is! String ||
        (partnerName != null && partnerName is! String)) {
      throw const AuthApiException('Data transaksi dari server tidak valid.');
    }
    final parsedDate = DateTime.tryParse(createdAt);
    if (parsedDate == null) {
      throw const AuthApiException(
        'Tanggal transaksi dari server tidak valid.',
      );
    }
    return WasteDeposit(
      id: id,
      customerId: customerId,
      customerName: customerName,
      weightKg: weightKg.toDouble(),
      createdAt: parsedDate,
      partnerName: partnerName is String ? partnerName : null,
    );
  }
}

abstract interface class TransactionsService {
  Future<DepositMember> findMember({
    required String customerId,
    required String accessToken,
  });

  Future<WasteDeposit> recordDeposit({
    required String customerId,
    required double weightKg,
    required String accessToken,
  });

  Future<List<WasteDeposit>> listDeposits({required String accessToken});
}

class TransactionsApi implements TransactionsService {
  TransactionsApi({http.Client? client, String? baseUrl})
    : _client = EcoPointApiClient(baseUrl: baseUrl, client: client);

  final EcoPointApiClient _client;

  @override
  Future<DepositMember> findMember({
    required String customerId,
    required String accessToken,
  }) async {
    final response = await _client.get(
      '/members/$customerId',
      accessToken: accessToken,
    );
    return DepositMember.fromJson(_responseData(response));
  }

  @override
  Future<WasteDeposit> recordDeposit({
    required String customerId,
    required double weightKg,
    required String accessToken,
  }) async {
    final response = await _client.post(
      '/deposits',
      body: {'customerId': customerId, 'weightKg': weightKg},
      accessToken: accessToken,
    );
    return WasteDeposit.fromJson(_responseData(response));
  }

  @override
  Future<List<WasteDeposit>> listDeposits({required String accessToken}) async {
    final response = await _client.get('/deposits', accessToken: accessToken);
    final data = response['data'];
    if (data is! List) {
      throw const AuthApiException('Daftar transaksi dari server tidak valid.');
    }
    return data
        .map((item) {
          if (item is! Map<String, dynamic>) {
            throw const AuthApiException(
              'Data transaksi dari server tidak valid.',
            );
          }
          return WasteDeposit.fromJson(item);
        })
        .toList(growable: false);
  }

  Map<String, dynamic> _responseData(Map<String, dynamic> response) {
    final data = response['data'];
    if (data is! Map<String, dynamic>) {
      throw const AuthApiException('Respons dari server tidak valid.');
    }
    return data;
  }
}
