import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../auth/data/auth_api.dart';
import '../data/transactions_api.dart';

const _green = Color(0xFF2D7A40);
const _deepGreen = Color(0xFF08663E);
const _paleGreen = Color(0xFFEAF7E8);
const _ink = Color(0xFF11102F);
const _muted = Color(0xFF737887);

String customerQrPayload(String customerId) =>
    'ecopoint://customer/$customerId';

String? parseCustomerQr(String value) {
  final uri = Uri.tryParse(value);
  if (uri == null ||
      uri.scheme != 'ecopoint' ||
      uri.host != 'customer' ||
      uri.pathSegments.length != 1) {
    return null;
  }
  final customerId = uri.pathSegments.single;
  final uuidPattern = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[1-8][0-9a-fA-F]{3}-[89abAB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$',
  );
  return uuidPattern.hasMatch(customerId) ? customerId : null;
}

class CustomerQrScreen extends StatelessWidget {
  const CustomerQrScreen({super.key, required this.session});

  final AuthSession session;

  @override
  Widget build(BuildContext context) {
    final user = session.user;
    return Container(
      color: _deepGreen,
      child: SafeArea(
        top: false,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 28),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(26),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    radius: 34,
                    backgroundColor: _paleGreen,
                    child: Text(
                      user.username.substring(0, 1).toUpperCase(),
                      style: const TextStyle(
                        color: _deepGreen,
                        fontSize: 24,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Profile Name',
                    style: TextStyle(color: _muted, fontSize: 15),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    user.username,
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Divider(color: Color(0xFFE5E5E5)),
                  const SizedBox(height: 14),
                  const Text(
                    'Tunjukkan QR ini ke mitra untuk setor sampah',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _ink,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      border: Border.all(color: _deepGreen, width: 2),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: QrImageView(
                      data: customerQrPayload(user.id),
                      size: 220,
                      backgroundColor: Colors.white,
                      semanticsLabel: 'QR Nasabah ${user.username}',
                      eyeStyle: const QrEyeStyle(color: _deepGreen),
                      dataModuleStyle: const QrDataModuleStyle(
                        color: _deepGreen,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PartnerScanScreen extends StatefulWidget {
  const PartnerScanScreen({
    super.key,
    required this.session,
    required this.transactionsService,
    required this.onDepositSaved,
  });

  final AuthSession session;
  final TransactionsService transactionsService;
  final VoidCallback onDepositSaved;

  @override
  State<PartnerScanScreen> createState() => _PartnerScanScreenState();
}

class _PartnerScanScreenState extends State<PartnerScanScreen> {
  final _formKey = GlobalKey<FormState>();
  final _weightController = TextEditingController();
  DepositMember? _member;
  String? _scanError;
  bool _scanLocked = false;
  bool _isLookingUp = false;
  bool _isSaving = false;

  @override
  void dispose() {
    _weightController.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_scanLocked) return;
    String? value;
    for (final barcode in capture.barcodes) {
      if (barcode.rawValue != null && barcode.rawValue!.isNotEmpty) {
        value = barcode.rawValue;
        break;
      }
    }
    if (value == null) return;

    final customerId = parseCustomerQr(value);
    setState(() {
      _scanLocked = true;
      _scanError = null;
      _isLookingUp = customerId != null;
    });

    if (customerId == null) {
      setState(() => _scanError = 'QR ini bukan QR Nasabah EcoPoint.');
      return;
    }

    try {
      final member = await widget.transactionsService.findMember(
        customerId: customerId,
        accessToken: widget.session.accessToken,
      );
      if (!mounted) return;
      setState(() {
        _member = member;
        _isLookingUp = false;
      });
    } on AuthApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isLookingUp = false;
        _scanError = error.message;
      });
    }
  }

  Future<void> _saveDeposit() async {
    if (_member == null || !(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final normalizedWeight = _weightController.text.trim().replaceAll(',', '.');
    final weightKg = double.parse(normalizedWeight);
    setState(() => _isSaving = true);
    try {
      await widget.transactionsService.recordDeposit(
        customerId: _member!.id,
        weightKg: weightKg,
        accessToken: widget.session.accessToken,
      );
      if (!mounted) return;
      widget.onDepositSaved();
    } on AuthApiException catch (error) {
      if (mounted) setState(() => _scanError = error.message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _resumeScanning() {
    setState(() {
      _scanLocked = false;
      _scanError = null;
      _isLookingUp = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final member = _member;
    if (member != null) return _buildDepositForm(member);
    return _buildScanner();
  }

  Widget _buildScanner() {
    return Stack(
      fit: StackFit.expand,
      children: [
        MobileScanner(
          onDetect: _onDetect,
          errorBuilder: (context, error) => ColoredBox(
            color: _deepGreen,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Text(
                  error.errorCode.name == 'permissionDenied'
                      ? 'Izinkan akses kamera untuk memindai QR Nasabah.'
                      : 'Kamera tidak dapat dibuka. ${error.errorDetails?.message ?? ''}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ),
          ),
        ),
        IgnorePointer(
          child: Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white, width: 4),
                borderRadius: BorderRadius.circular(24),
              ),
            ),
          ),
        ),
        Align(
          alignment: Alignment.topCenter,
          child: Container(
            margin: const EdgeInsets.all(20),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Text(
              'Arahkan kamera ke QR Nasabah',
              style: TextStyle(color: Colors.white, fontSize: 14),
            ),
          ),
        ),
        if (_isLookingUp)
          const ColoredBox(
            color: Color(0x77000000),
            child: Center(
              child: CircularProgressIndicator(color: Colors.white),
            ),
          ),
        if (_scanError != null)
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              width: double.infinity,
              margin: const EdgeInsets.all(20),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _scanError!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: _ink),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: _resumeScanning,
                    child: const Text('Coba scan lagi'),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildDepositForm(DepositMember member) {
    return Container(
      color: _deepGreen,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _resumeScanning,
                icon: const Icon(Icons.arrow_back_rounded),
                label: const Text('Scan nasabah lain'),
                style: TextButton.styleFrom(foregroundColor: Colors.white),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: _paleGreen,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 32,
                    backgroundColor: Colors.white,
                    child: Icon(Icons.person_rounded, color: _deepGreen),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Nasabah',
                          style: TextStyle(color: _muted, fontSize: 13),
                        ),
                        Text(
                          member.username,
                          style: const TextStyle(
                            color: _deepGreen,
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Total sampah ${_formatWeight(member.totalWeightKg)} Kg',
                          style: const TextStyle(color: _deepGreen),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Timbangan Sampah',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      key: const Key('deposit-weight'),
                      controller: _weightController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Berat Sampah (Kg)',
                        filled: true,
                        fillColor: const Color(0xFFF6F7F9),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 18,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: Color(0xFFE4EAF3),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: Color(0xFFE4EAF3),
                          ),
                        ),
                      ),
                      validator: (value) {
                        final normalized =
                            value?.trim().replaceAll(',', '.') ?? '';
                        final weight = double.tryParse(normalized);
                        if (weight == null || !weight.isFinite || weight <= 0) {
                          return 'Masukkan berat lebih dari 0 Kg';
                        }
                        if (normalized.split('.').length > 1 &&
                            normalized.split('.').last.length > 3) {
                          return 'Maksimal 3 angka di belakang koma';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),
                    if (_scanError != null) ...[
                      Text(
                        _scanError!,
                        style: const TextStyle(color: Colors.red),
                      ),
                      const SizedBox(height: 10),
                    ],
                    SizedBox(
                      height: 56,
                      child: ElevatedButton(
                        key: const Key('deposit-submit'),
                        onPressed: _isSaving ? null : _saveDeposit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _deepGreen,
                          foregroundColor: Colors.white,
                          shape: const StadiumBorder(),
                        ),
                        child: _isSaving
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'SIMPAN',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DepositHistoryScreen extends StatefulWidget {
  const DepositHistoryScreen({
    super.key,
    required this.session,
    required this.isPartner,
    required this.transactionsService,
  });

  final AuthSession session;
  final bool isPartner;
  final TransactionsService transactionsService;

  @override
  State<DepositHistoryScreen> createState() => _DepositHistoryScreenState();
}

class _DepositHistoryScreenState extends State<DepositHistoryScreen> {
  late Future<List<WasteDeposit>> _depositsFuture;

  @override
  void initState() {
    super.initState();
    _depositsFuture = _loadDeposits();
  }

  Future<List<WasteDeposit>> _loadDeposits() {
    return widget.transactionsService.listDeposits(
      accessToken: widget.session.accessToken,
    );
  }

  Future<void> _refresh() async {
    final future = _loadDeposits();
    setState(() => _depositsFuture = future);
    await future;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<WasteDeposit>>(
      future: _depositsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator(color: _green));
        }
        if (snapshot.hasError) {
          final error = snapshot.error;
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.cloud_off_rounded, color: _muted, size: 42),
                  const SizedBox(height: 12),
                  Text(
                    error is AuthApiException
                        ? error.message
                        : 'Riwayat transaksi gagal dimuat.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: _muted),
                  ),
                  TextButton(
                    onPressed: () =>
                        setState(() => _depositsFuture = _loadDeposits()),
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            ),
          );
        }

        final deposits = snapshot.data ?? const <WasteDeposit>[];
        if (deposits.isEmpty) {
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(28),
              children: [
                const SizedBox(height: 100),
                const Icon(Icons.receipt_long_rounded, color: _green, size: 48),
                const SizedBox(height: 12),
                const Text(
                  'Belum ada transaksi setoran.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  widget.isPartner
                      ? 'Setoran nasabah akan tercatat di sini.'
                      : 'Setoran sampah Anda akan tercatat di sini.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: _muted, fontSize: 13),
                ),
              ],
            ),
          );
        }

        final totalWeight = deposits.fold<double>(
          0,
          (total, deposit) => total + deposit.weightKg,
        );
        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            itemCount: deposits.length + 1,
            separatorBuilder: (_, index) => index == 0
                ? const SizedBox(height: 12)
                : const Divider(height: 1),
            itemBuilder: (context, index) {
              if (index == 0) {
                return Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: _paleGreen,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.recycling_rounded, color: _deepGreen),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Total ${_formatWeight(totalWeight)} Kg',
                          style: const TextStyle(
                            color: _deepGreen,
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        '${deposits.length} setoran',
                        style: const TextStyle(color: _deepGreen),
                      ),
                    ],
                  ),
                );
              }

              final deposit = deposits[index - 1];
              final name = widget.isPartner
                  ? deposit.customerName
                  : deposit.partnerName ?? 'Setor sampah';
              return ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 4,
                  vertical: 6,
                ),
                leading: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.receipt_long_rounded,
                    color: _deepGreen,
                  ),
                ),
                title: Text(
                  name,
                  style: const TextStyle(
                    color: _ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  '${_formatTransactionDate(deposit.createdAt)}\nSetor sampah',
                  style: const TextStyle(color: _muted, height: 1.5),
                ),
                isThreeLine: true,
                trailing: Text(
                  '${_formatWeight(deposit.weightKg)} Kg',
                  style: const TextStyle(
                    color: _ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

String _formatWeight(double weight) {
  return weight
      .toStringAsFixed(3)
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '')
      .replaceAll('.', ',');
}

String _formatTransactionDate(DateTime date) {
  const months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];
  final local = date.toLocal();
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '$hour.$minute - ${local.day} ${months[local.month - 1]} ${local.year}';
}
