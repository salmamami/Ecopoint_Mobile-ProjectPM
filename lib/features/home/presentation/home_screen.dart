import 'package:flutter/material.dart';

import '../../auth/data/auth_api.dart';
import '../../transactions/data/transactions_api.dart';
import '../../transactions/presentation/transaction_flow.dart';

const _green = Color(0xFF2D7A40);
const _deepGreen = Color(0xFF08663E);
const _ink = Color(0xFF11102F);
const _muted = Color(0xFF737887);
const _page = Color(0xFFF6F7F6);
const _paleGreen = Color(0xFFEAF7E8);

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.session,
    required this.onLogout,
    required this.isLoggingOut,
  });

  final AuthSession session;
  final VoidCallback onLogout;
  final bool isLoggingOut;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedTab = 0;
  int _historyRevision = 0;
  late final TransactionsService _transactionsService = TransactionsApi();

  bool get _isPartner => widget.session.user.role == 'PARTNER';

  List<_HomeTab> get _tabs => _isPartner
      ? const [
          _HomeTab('Beranda', Icons.home_rounded),
          _HomeTab('Nasabah', Icons.groups_rounded),
          _HomeTab('Scan QR', Icons.qr_code_scanner_rounded),
          _HomeTab('Transaksi', Icons.receipt_long_rounded),
          _HomeTab('Profil', Icons.person_rounded),
        ]
      : const [
          _HomeTab('Beranda', Icons.home_rounded),
          _HomeTab('Aktivitas', Icons.pie_chart_rounded),
          _HomeTab('Scan QR', Icons.qr_code_scanner_rounded),
          _HomeTab('Dompet', Icons.account_balance_wallet_rounded),
          _HomeTab('Profil', Icons.person_rounded),
        ];

  @override
  Widget build(BuildContext context) {
    final title = _selectedTab == 0 ? 'EcoPoint' : _tabs[_selectedTab].label;
    return Scaffold(
      backgroundColor: _page,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: Text(
          title,
          style: const TextStyle(
            color: _ink,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Profil',
            onPressed: () => setState(() => _selectedTab = 4),
            icon: const Icon(Icons.account_circle_outlined, color: _ink),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: _selectedTab == 0 ? _buildDashboard() : _buildSelectedTab(),
      ),
      bottomNavigationBar: _buildBottomNavigation(),
    );
  }

  Widget _buildDashboard() {
    final user = widget.session.user;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      children: [
        Text(
          'Halo, ${user.username}!',
          style: const TextStyle(
            color: _ink,
            fontSize: 22,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          _isPartner
              ? 'Kelola kegiatan bank sampah Anda.'
              : 'Yuk, mulai langkah kecil untuk lingkungan.',
          style: const TextStyle(color: _muted, fontSize: 13),
        ),
        const SizedBox(height: 20),
        if (_isPartner) _buildPartnerDashboard() else _buildCustomerDashboard(),
      ],
    );
  }

  Widget _buildCustomerDashboard() {
    final partnerName = widget.session.user.partnerName;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _WelcomeCard(
          eyebrow: 'NASABAH ECOPOINT',
          title: 'Sampahmu punya nilai.',
          subtitle: 'Setorkan sampah dan kumpulkan manfaatnya.',
          icon: Icons.recycling_rounded,
        ),
        const SizedBox(height: 20),
        const _SectionTitle(title: 'Akses cepat'),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _QuickAction(
                title: 'QR untuk setor',
                subtitle: 'Tampilkan QR nasabah',
                icon: Icons.qr_code_scanner_rounded,
                onTap: () => setState(() => _selectedTab = 2),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _QuickAction(
                title: 'Aktivitas',
                subtitle: 'Lihat riwayat',
                icon: Icons.receipt_long_rounded,
                onTap: () => setState(() => _selectedTab = 1),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        const _SectionTitle(title: 'Mitra tabungan saya'),
        const SizedBox(height: 12),
        _InfoCard(
          icon: Icons.storefront_rounded,
          title: partnerName ?? 'Mitra belum tersedia',
          subtitle: partnerName == null
              ? 'Informasi mitra belum terhubung.'
              : 'Mitra tempat akun Anda terdaftar',
        ),
        const SizedBox(height: 24),
        const _SectionTitle(title: 'Aktivitas terbaru'),
        const SizedBox(height: 12),
        const _EmptyActivityCard(
          message: 'Riwayat setoran dapat dilihat di tab Aktivitas.',
        ),
      ],
    );
  }

  Widget _buildPartnerDashboard() {
    final partnerName = widget.session.user.partnerName;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _WelcomeCard(
          eyebrow: 'DASHBOARD MITRA',
          title: partnerName ?? 'Bank sampah Anda',
          subtitle: 'Terima kasih telah menjadi bagian dari EcoPoint.',
          icon: Icons.storefront_rounded,
        ),
        const SizedBox(height: 20),
        const _SectionTitle(title: 'Ringkasan'),
        const SizedBox(height: 12),
        const Row(
          children: [
            Expanded(
              child: _MetricCard(
                label: 'Nasabah',
                value: '--',
                icon: Icons.groups_rounded,
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: _MetricCard(
                label: 'Transaksi',
                value: '--',
                icon: Icons.receipt_long_rounded,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          'Data nasabah belum tersedia. Riwayat setoran ada di menu Transaksi.',
          style: TextStyle(color: _muted, fontSize: 12),
        ),
        const SizedBox(height: 24),
        const _SectionTitle(title: 'Kelola bank sampah'),
        const SizedBox(height: 12),
        _QuickAction(
          title: 'Data nasabah',
          subtitle: 'Daftar anggota bank sampah',
          icon: Icons.groups_rounded,
          onTap: () => setState(() => _selectedTab = 1),
        ),
        const SizedBox(height: 12),
        _QuickAction(
          title: 'Transaksi',
          subtitle: 'Pantau setoran dan aktivitas',
          icon: Icons.receipt_long_rounded,
          onTap: () => setState(() => _selectedTab = 3),
        ),
        const SizedBox(height: 24),
        const _SectionTitle(title: 'Aktivitas terbaru'),
        const SizedBox(height: 12),
        const _EmptyActivityCard(
          message: 'Aktivitas setoran dapat dilihat di tab Transaksi.',
        ),
      ],
    );
  }

  Widget _buildSelectedTab() {
    if (_selectedTab == 4) return _buildProfile();
    if (_selectedTab == 2) {
      if (!_isPartner) return CustomerQrScreen(session: widget.session);
      return PartnerScanScreen(
        session: widget.session,
        transactionsService: _transactionsService,
        onDepositSaved: () {
          setState(() {
            _selectedTab = 3;
            _historyRevision++;
          });
        },
      );
    }
    if ((!_isPartner && _selectedTab == 1) ||
        (_isPartner && _selectedTab == 3)) {
      return DepositHistoryScreen(
        key: ValueKey(_historyRevision),
        session: widget.session,
        isPartner: _isPartner,
        transactionsService: _transactionsService,
      );
    }

    final isPartnerMembers = _isPartner && _selectedTab == 1;
    final title = isPartnerMembers ? 'Data nasabah' : _tabs[_selectedTab].label;
    final description = isPartnerMembers
        ? 'Data anggota akan tampil setelah layanan nasabah tersedia.'
        : 'Ringkasan saldo akan tersedia setelah fitur keuangan terhubung.';

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(_tabs[_selectedTab].icon, color: _green, size: 52),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                color: _ink,
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              description,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _muted, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfile() {
    final user = widget.session.user;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Center(
          child: Column(
            children: [
              CircleAvatar(
                radius: 42,
                backgroundColor: _paleGreen,
                child: Text(
                  user.username.substring(0, 1).toUpperCase(),
                  style: const TextStyle(
                    color: _deepGreen,
                    fontSize: 30,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                user.username,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(user.email, style: const TextStyle(color: _muted)),
            ],
          ),
        ),
        const SizedBox(height: 24),
        _InfoCard(
          icon: _isPartner ? Icons.storefront_rounded : Icons.eco_rounded,
          title: _isPartner ? 'Akun Mitra' : 'Akun Nasabah',
          subtitle: user.partnerName ?? 'EcoPoint',
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: widget.isLoggingOut ? null : widget.onLogout,
          icon: widget.isLoggingOut
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.logout_rounded),
          label: Text(widget.isLoggingOut ? 'Keluar...' : 'Keluar dari akun'),
          style: OutlinedButton.styleFrom(
            foregroundColor: _deepGreen,
            padding: const EdgeInsets.symmetric(vertical: 14),
            side: const BorderSide(color: _green),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomNavigation() {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(14, 8, 14, 8),
      child: Container(
        height: 68,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(36),
          boxShadow: const [
            BoxShadow(
              color: Color(0x12000000),
              blurRadius: 18,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: List.generate(_tabs.length, (index) {
            final tab = _tabs[index];
            final selected = _selectedTab == index;
            final isScan = index == 2;
            return Expanded(
              child: Semantics(
                button: true,
                label: tab.label,
                selected: selected,
                child: InkWell(
                  borderRadius: BorderRadius.circular(30),
                  onTap: () => setState(() => _selectedTab = index),
                  child: Center(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: isScan && selected ? 54 : 44,
                      height: isScan && selected ? 54 : 44,
                      decoration: BoxDecoration(
                        color: selected ? _deepGreen : Colors.transparent,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Icon(
                        tab.icon,
                        size: isScan ? 27 : 24,
                        color: selected
                            ? Colors.white
                            : const Color(0xFFD0D0D0),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _HomeTab {
  const _HomeTab(this.label, this.icon);

  final String label;
  final IconData icon;
}

class _WelcomeCard extends StatelessWidget {
  const _WelcomeCard({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final String eyebrow;
  final String title;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _deepGreen,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  eyebrow,
                  style: const TextStyle(
                    color: Color(0xFFC9F29A),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xFFE5F0E7),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Icon(icon, size: 42, color: const Color(0xFFC9F29A)),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        color: _ink,
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: _paleGreen,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: _deepGreen, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: _muted, fontSize: 10),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, color: _deepGreen, size: 26),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: _ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(color: _muted, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: _green),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              color: _ink,
              fontSize: 23,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(label, style: const TextStyle(color: _muted, fontSize: 12)),
        ],
      ),
    );
  }
}

class _EmptyActivityCard extends StatelessWidget {
  const _EmptyActivityCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline_rounded, color: _green),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: _muted, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
