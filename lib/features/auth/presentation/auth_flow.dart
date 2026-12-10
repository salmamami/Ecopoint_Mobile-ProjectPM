import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../data/auth_api.dart';

const _primaryGreen = Color(0xFF2D7A40);
const _introBackground = Color(0xFFD9F0D8);
const _ink = Color(0xFF11102F);
const _muted = Color(0xFF737887);
const _fieldFill = Color(0xFFF6F7F9);
const _fieldBorder = Color(0xFFE4EAF3);

const _logoHorizontal = 'assets/images/auth/logo_horizontal.png';
const _logoStacked = 'assets/images/auth/logo_stacked.png';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key, required this.authService});

  final AuthService authService;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late Future<AuthSession?> _sessionFuture;
  bool _continueWithoutSession = false;

  @override
  void initState() {
    super.initState();
    _sessionFuture = widget.authService.restoreSession();
  }

  void _retry() {
    setState(() {
      _continueWithoutSession = false;
      _sessionFuture = widget.authService.restoreSession();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_continueWithoutSession) return const IntroCarousel();

    return FutureBuilder<AuthSession?>(
      future: _sessionFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          final error = snapshot.error;
          return Scaffold(
            body: SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Sesi tidak dapat diperiksa.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _ink,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        error is AuthApiException ? error.message : 'Terjadi kesalahan. Coba lagi atau lanjut tanpa sesi.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: _muted),
                      ),
                      const SizedBox(height: 16),
                      _PrimaryButton(label: 'Coba lagi', onPressed: _retry),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () {
                          setState(() => _continueWithoutSession = true);
                        },
                        child: const Text('Lanjut tanpa login'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: _primaryGreen),
            ),
          );
        }

        final session = snapshot.data;
        if (session == null) return const IntroCarousel();
        return AuthenticatedScreen(
          session: session,
          authService: widget.authService,
        );
      },
    );
  }
}

class IntroCarousel extends StatefulWidget {
  const IntroCarousel({super.key});

  @override
  State<IntroCarousel> createState() => _IntroCarouselState();
}

class _IntroCarouselState extends State<IntroCarousel> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const _pages = [
    _IntroPageData(
      image: 'assets/images/auth/onboarding_waste.png',
      title: 'Menabung Dengan Sampah',
      description: 'Mengumpulkan sampah, tanpa terasa saldo bertambah.',
    ),
    _IntroPageData(
      image: 'assets/images/auth/onboarding_refill.png',
      title: 'Isi ulang kebutuhan rumah tangga',
      description:
          'Mengumpulkan sampah, bisa mengisi ulang sabun yang habis dirumah.',
    ),
    _IntroPageData(
      image: 'assets/images/auth/onboarding_environment.png',
      title: 'Lingkungan bersih',
      description: 'Lingkungan sekitar menjadi bersih dan sehat.',
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _openWelcome() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const WelcomeScreen()),
    );
  }

  void _goBack() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    } else {
      _openWelcome();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _introBackground,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final imageHeight = (constraints.maxHeight * 0.29)
                .clamp(170.0, 250.0)
                .toDouble();

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: _BackButton(onPressed: _goBack),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: 250,
                      height: 78,
                      child: Image.asset(_logoHorizontal, fit: BoxFit.cover),
                    ),
                    SizedBox(
                      height: imageHeight,
                      child: PageView.builder(
                        key: const Key('onboarding-pages'),
                        controller: _pageController,
                        itemCount: _pages.length,
                        onPageChanged: (page) {
                          setState(() => _currentPage = page);
                        },
                        itemBuilder: (context, index) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 8,
                            ),
                            child: Image.asset(
                              _pages[index].image,
                              fit: BoxFit.contain,
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      _pages[_currentPage].title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: Text(
                        _pages[_currentPage].description,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.black,
                          fontSize: 17,
                          height: 1.35,
                          fontWeight: FontWeight.w300,
                        ),
                      ),
                    ),
                    const SizedBox(height: 34),
                    if (_currentPage == _pages.length - 1)
                      _PrimaryButton(
                        key: const Key('onboarding-enter'),
                        label: 'Masuk',
                        onPressed: _openWelcome,
                        width: 160,
                      )
                    else
                      const SizedBox(height: 52),
                    const SizedBox(height: 36),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        _pages.length,
                        (index) => Container(
                          width: 8,
                          height: 8,
                          margin: const EdgeInsets.symmetric(horizontal: 9),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: index == _currentPage
                                ? _primaryGreen
                                : Colors.transparent,
                            border: Border.all(color: _primaryGreen),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _IntroPageData {
  const _IntroPageData({
    required this.image,
    required this.title,
    required this.description,
  });

  final String image;
  final String title;
  final String description;
}

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  void _openLogin(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const LoginScreen()));
  }

  void _openRegister(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const RegisterScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Column(
                  children: [
                    const SizedBox(height: 28),
                    SizedBox(
                      width: 245,
                      height: 245,
                      child: Image.asset(_logoStacked, fit: BoxFit.contain),
                    ),
                    SizedBox(height: constraints.maxHeight * 0.13),
                    _PrimaryButton(
                      key: const Key('welcome-login'),
                      label: 'Login',
                      onPressed: () => _openLogin(context),
                    ),
                    const SizedBox(height: 14),
                    _OutlineButton(
                      key: const Key('welcome-register'),
                      label: 'Register',
                      onPressed: () => _openRegister(context),
                    ),
                    const SizedBox(height: 28),
                    const _SocialDivider(label: 'Or Login with'),
                    const SizedBox(height: 18),
                    _SocialButtons(
                      onPressed: () => _showAuthMessage(
                        context,
                        'Login sosial belum tersedia.',
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.authService});

  final AuthService? authService;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  late final AuthService _authService =
      widget.authService ?? defaultAuthService;
  bool _showPassword = false;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isSubmitting = true);
    try {
      final session = await _authService.login(
        username: _usernameController.text.trim(),
        password: _passwordController.text,
      );
      if (!mounted) return;
      await Navigator.of(context).pushReplacement<void, void>(
        MaterialPageRoute<void>(
          builder: (_) =>
              AuthenticatedScreen(session: session, authService: _authService),
        ),
      );
    } on AuthApiException catch (error) {
      if (mounted) _showAuthMessage(context, error.message);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      _AuthHeader(
                        onBack: () => Navigator.of(context).maybePop(),
                      ),
                      const SizedBox(height: 34),
                      AuthInput(
                        key: const Key('login-username'),
                        controller: _usernameController,
                        hint: 'Username',
                        textInputAction: TextInputAction.next,
                        validator: _validateUsername,
                      ),
                      const SizedBox(height: 14),
                      AuthInput(
                        key: const Key('login-password'),
                        controller: _passwordController,
                        hint: 'Password',
                        obscureText: !_showPassword,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _submit(),
                        validator: (value) => value == null || value.isEmpty
                            ? 'Password wajib diisi'
                            : value.length < 8
                            ? 'Password minimal 8 karakter'
                            : null,
                        suffix: IconButton(
                          onPressed: () {
                            setState(() => _showPassword = !_showPassword);
                          },
                          icon: Icon(
                            _showPassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            color: _muted,
                          ),
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () => _showResetInfo(context),
                          style: TextButton.styleFrom(
                            foregroundColor: _muted,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                          ),
                          child: const Text(
                            'Forgot Password?',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _PrimaryButton(
                        key: const Key('login-submit'),
                        label: _isSubmitting ? 'Memproses...' : 'Login',
                        onPressed: _isSubmitting ? null : _submit,
                      ),
                      const SizedBox(height: 28),
                      const _SocialDivider(label: 'Or Login with'),
                      const SizedBox(height: 18),
                      _SocialButtons(
                        onPressed: () => _showAuthMessage(
                          context,
                          'Login sosial belum tersedia.',
                        ),
                      ),
                      const SizedBox(height: 30),
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Text(
                            'Don’t have an account? ',
                            style: TextStyle(color: _ink, fontSize: 14),
                          ),
                          TextButton(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      RegisterScreen(authService: _authService),
                                ),
                              );
                            },
                            style: TextButton.styleFrom(
                              foregroundColor: const Color(0xFF28B7B6),
                              padding: EdgeInsets.zero,
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text(
                              'Register Now',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, this.authService});

  final AuthService? authService;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  late final AuthService _authService =
      widget.authService ?? defaultAuthService;
  late Future<List<AuthPartner>> _partnersFuture;
  String? _selectedPartner;
  bool _showPassword = false;
  bool _showConfirmPassword = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _partnersFuture = _authService.listPartners();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (_selectedPartner == null) {
      _showAuthMessage(context, 'Pilih mitra sebelum mendaftar.');
      return;
    }
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isSubmitting = true);
    try {
      final session = await _authService.register(
        username: _usernameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
        partnerId: _selectedPartner!,
      );
      if (!mounted) return;
      await Navigator.of(context).pushReplacement<void, void>(
        MaterialPageRoute<void>(
          builder: (_) =>
              AuthenticatedScreen(session: session, authService: _authService),
        ),
      );
    } on AuthApiException catch (error) {
      if (mounted) _showAuthMessage(context, error.message);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _reloadPartners() {
    setState(() {
      _selectedPartner = null;
      _partnersFuture = _authService.listPartners();
    });
  }

  Widget _partnerPicker() {
    return FutureBuilder<List<AuthPartner>>(
      future: _partnersFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Daftar mitra gagal dimuat.',
                style: TextStyle(color: Color(0xFFD94747), fontSize: 13),
              ),
              TextButton(
                onPressed: _reloadPartners,
                child: const Text('Coba lagi'),
              ),
            ],
          );
        }
        if (!snapshot.hasData) {
          return InputDecorator(
            decoration: _authInputDecoration('Memuat daftar mitra...'),
            child: const Align(
              alignment: Alignment.centerRight,
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        }

        final partners = snapshot.data!;
        if (partners.isEmpty) {
          return const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Belum ada mitra yang tersedia.',
              style: TextStyle(color: _muted, fontSize: 13),
            ),
          );
        }

        return DropdownButtonFormField<String>(
          key: const Key('register-partner'),
          initialValue: _selectedPartner,
          decoration: _authInputDecoration('Pilih Mitra'),
          icon: const Icon(Icons.keyboard_arrow_down, color: _muted, size: 28),
          style: const TextStyle(
            fontFamily: 'Poppins',
            color: _ink,
            fontSize: 15,
          ),
          items: partners
              .map(
                (partner) => DropdownMenuItem(
                  value: partner.id,
                  child: Text(partner.name),
                ),
              )
              .toList(),
          onChanged: (partnerId) {
            setState(() => _selectedPartner = partnerId);
          },
          validator: (value) =>
              value == null ? 'Pilih mitra terlebih dahulu' : null,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      _AuthHeader(
                        onBack: () => Navigator.of(context).maybePop(),
                      ),
                      const SizedBox(height: 28),
                      AuthInput(
                        key: const Key('register-username'),
                        controller: _usernameController,
                        hint: 'Username',
                        textInputAction: TextInputAction.next,
                        validator: _validateUsername,
                      ),
                      const SizedBox(height: 12),
                      AuthInput(
                        key: const Key('register-email'),
                        controller: _emailController,
                        hint: 'Email',
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Email wajib diisi';
                          }
                          if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                              .hasMatch(value)) {
                            return 'Format email tidak valid';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      AuthInput(
                        key: const Key('register-password'),
                        controller: _passwordController,
                        hint: 'Password',
                        obscureText: !_showPassword,
                        textInputAction: TextInputAction.next,
                        validator: (value) => value == null || value.length < 8
                            ? 'Password minimal 8 karakter'
                            : null,
                        suffix: IconButton(
                          onPressed: () {
                            setState(() => _showPassword = !_showPassword);
                          },
                          icon: Icon(
                            _showPassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            color: _muted,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      AuthInput(
                        key: const Key('register-confirm-password'),
                        controller: _confirmPasswordController,
                        hint: 'Confirm Password',
                        obscureText: !_showConfirmPassword,
                        textInputAction: TextInputAction.done,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Konfirmasi password wajib diisi';
                          }
                          if (value != _passwordController.text) {
                            return 'Password tidak sama';
                          }
                          return null;
                        },
                        suffix: IconButton(
                          onPressed: () {
                            setState(
                              () =>
                                  _showConfirmPassword = !_showConfirmPassword,
                            );
                          },
                          icon: Icon(
                            _showConfirmPassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            color: _muted,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _partnerPicker(),
                      const SizedBox(height: 16),
                      _PrimaryButton(
                        key: const Key('register-submit'),
                        label: _isSubmitting ? 'Memproses...' : 'Register',
                        onPressed: _isSubmitting ? null : _submit,
                      ),
                      const SizedBox(height: 24),
                      const _SocialDivider(label: 'Or Register with'),
                      const SizedBox(height: 16),
                      _SocialButtons(
                        onPressed: () => _showAuthMessage(
                          context,
                          'Registrasi sosial belum tersedia.',
                        ),
                      ),
                      const SizedBox(height: 24),
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Text(
                            'Already have an account? ',
                            style: TextStyle(color: _ink, fontSize: 14),
                          ),
                          TextButton(
                            onPressed: () => Navigator.of(context).maybePop(),
                            style: TextButton.styleFrom(
                              foregroundColor: const Color(0xFF28B7B6),
                              padding: EdgeInsets.zero,
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text(
                              'Login',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class AuthInput extends StatelessWidget {
  const AuthInput({
    super.key,
    required this.controller,
    required this.hint,
    this.keyboardType,
    this.textInputAction,
    this.obscureText = false,
    this.onFieldSubmitted,
    this.validator,
    this.suffix,
  });

  final TextEditingController controller;
  final String hint;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool obscureText;
  final ValueChanged<String>? onFieldSubmitted;
  final String? Function(String?)? validator;
  final Widget? suffix;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      obscureText: obscureText,
      onFieldSubmitted: onFieldSubmitted,
      validator: validator,
      style: const TextStyle(color: _ink, fontSize: 15),
      decoration: _authInputDecoration(hint).copyWith(suffixIcon: suffix),
    );
  }
}

class AuthenticatedScreen extends StatefulWidget {
  const AuthenticatedScreen({
    super.key,
    required this.session,
    required this.authService,
  });

  final AuthSession session;
  final AuthService authService;

  @override
  State<AuthenticatedScreen> createState() => _AuthenticatedScreenState();
}

class _AuthenticatedScreenState extends State<AuthenticatedScreen> {
  bool _isLoggingOut = false;

  Future<void> _logout() async {
    setState(() => _isLoggingOut = true);
    try {
      await widget.authService.logout();
      if (!mounted) return;
      await Navigator.of(context).pushAndRemoveUntil<void>(
        MaterialPageRoute<void>(builder: (_) => const WelcomeScreen()),
        (_) => false,
      );
    } on AuthApiException catch (error) {
      if (mounted) _showAuthMessage(context, error.message);
    } finally {
      if (mounted) setState(() => _isLoggingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.session.user;
    final roleLabel = user.role == 'PARTNER' ? 'Mitra' : 'Nasabah';

    return Scaffold(
      appBar: AppBar(
        title: const Text('EcoPoint'),
        backgroundColor: _primaryGreen,
        actions: [
          TextButton.icon(
            onPressed: _isLoggingOut ? null : _logout,
            icon: const Icon(Icons.logout, color: Colors.white),
            label: Text(
              _isLoggingOut ? 'Keluar...' : 'Keluar',
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_circle, color: _primaryGreen, size: 64),
              const SizedBox(height: 16),
              Text(
                'Berhasil masuk, ${user.username}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                roleLabel,
                style: const TextStyle(color: _muted, fontSize: 16),
              ),
              if (user.partnerName != null) ...[
                const SizedBox(height: 4),
                Text(
                  user.partnerName!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: _muted),
                ),
              ],
              const SizedBox(height: 20),
              const Text(
                'Beranda EcoPoint akan dibuat pada bagian berikutnya.',
                textAlign: TextAlign.center,
                style: TextStyle(color: _muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AuthHeader extends StatelessWidget {
  const _AuthHeader({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      child: Row(
        children: [
          _BackButton(onPressed: onBack),
          Expanded(
            child: Center(
              child: SizedBox(
                width: 250,
                height: 72,
                child: Image.asset(_logoHorizontal, fit: BoxFit.cover),
              ),
            ),
          ),
          const SizedBox(width: 44),
        ],
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 44,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          foregroundColor: const Color(0xFF222530),
          side: const BorderSide(color: _fieldBorder, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: const Icon(Icons.arrow_back_ios_new, size: 19),
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.width,
  });

  final String label;
  final VoidCallback? onPressed;
  final double? width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width ?? double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: _primaryGreen,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _OutlineButton extends StatelessWidget {
  const _OutlineButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: _primaryGreen,
          side: const BorderSide(color: _primaryGreen, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

class _SocialDivider extends StatelessWidget {
  const _SocialDivider({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Divider(color: _fieldBorder, thickness: 1.2)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            label,
            style: const TextStyle(
              color: _muted,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const Expanded(child: Divider(color: _fieldBorder, thickness: 1.2)),
      ],
    );
  }
}

class _SocialButtons extends StatelessWidget {
  const _SocialButtons({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _SocialButton(
            onPressed: onPressed,
            child: const FaIcon(
              FontAwesomeIcons.facebookF,
              color: Color(0xFF3987F7),
              size: 25,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _SocialButton(
            onPressed: onPressed,
            child: const FaIcon(
              FontAwesomeIcons.google,
              color: Color(0xFF4285F4),
              size: 24,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _SocialButton(
            onPressed: onPressed,
            child: const FaIcon(FontAwesomeIcons.apple, size: 28),
          ),
        ),
      ],
    );
  }
}

class _SocialButton extends StatelessWidget {
  const _SocialButton({required this.onPressed, required this.child});

  final VoidCallback onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          side: const BorderSide(color: _fieldBorder, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: child,
      ),
    );
  }
}

InputDecoration _authInputDecoration(String hint) {
  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(
      color: Color(0xFF8493A5),
      fontSize: 15,
      fontWeight: FontWeight.w400,
    ),
    filled: true,
    fillColor: _fieldFill,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: _fieldBorder, width: 1.2),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: _fieldBorder, width: 1.2),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: _primaryGreen, width: 1.5),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: Color(0xFFD94747)),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: Color(0xFFD94747), width: 1.5),
    ),
  );
}

void _showAuthMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
}

void _showResetInfo(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Lupa password?'),
      content: const Text('Fitur reset password belum tersedia.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Mengerti'),
        ),
      ],
    ),
  );
}

String? _validateUsername(String? value) {
  final username = value?.trim() ?? '';
  if (username.isEmpty) return 'Username wajib diisi';
  if (username.length < 3) return 'Username minimal 3 karakter';
  if (username.length > 32) return 'Username maksimal 32 karakter';
  if (!RegExp(r'^[a-zA-Z0-9._-]+$').hasMatch(username)) {
    return 'Gunakan huruf, angka, titik, garis bawah, atau tanda hubung';
  }
  return null;
}
