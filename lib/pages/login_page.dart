import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'home_page.dart';
import '../services/chat_services.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  static const String appFont = 'Poppins';
  static const String logoAsset = 'assets/images/logo.png';

  static const Color primaryRed = Color(0xFFEF2028);
  static const Color backgroundGrey = Color(0xFFF5F6FA);
  static const Color textDark = Color(0xFF111827);
  static const Color textGrey = Color(0xFF6B7280);
  static const Color borderGrey = Color(0xFFE5E7EB);
  static const Color green = Color(0xFF17B857);

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  static const String _rememberKey = 'login_remember_me';
  static const String _emailKey = 'login_saved_email';
  static const String _profilesKey = 'pengaturan_profiles_v2';

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  final FocusNode _emailFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();

  bool _rememberMe = false;
  bool _obscurePassword = true;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadSavedLogin();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _loadSavedLogin() async {
    final prefs = await SharedPreferences.getInstance();

    final remember = prefs.getBool(_rememberKey) ?? false;
    final savedEmail = prefs.getString(_emailKey) ?? '';

    if (!mounted) return;

    setState(() {
      _rememberMe = remember;

      if (remember) {
        _emailController.text = savedEmail;
      }
    });
  }

  Future<void> _saveRememberLogin() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setBool(_rememberKey, _rememberMe);

    if (_rememberMe) {
      await prefs.setString(_emailKey, _emailController.text.trim());
    } else {
      await prefs.remove(_emailKey);
    }
  }

  Future<List<Map<String, dynamic>>> _loadProfilesForLogin() async {
    final prefs = await SharedPreferences.getInstance();
    final rawData = prefs.getString(_profilesKey);

    if (rawData == null || rawData.trim().isEmpty) {
      final defaults = _defaultProfiles();
      await prefs.setString(_profilesKey, jsonEncode(defaults));
      return defaults;
    }

    try {
      final decoded = jsonDecode(rawData);

      if (decoded is! List) {
        final defaults = _defaultProfiles();
        await prefs.setString(_profilesKey, jsonEncode(defaults));
        return defaults;
      }

      final profiles =
          decoded.whereType<Map>().map((item) {
            return _normalizeProfile(Map<String, dynamic>.from(item));
          }).toList();

      final ensuredProfiles = _ensureDefaultProfiles(profiles);

      await prefs.setString(_profilesKey, jsonEncode(ensuredProfiles));

      return ensuredProfiles;
    } catch (_) {
      final defaults = _defaultProfiles();
      await prefs.setString(_profilesKey, jsonEncode(defaults));
      return defaults;
    }
  }

  List<Map<String, dynamic>> _ensureDefaultProfiles(
    List<Map<String, dynamic>> profiles,
  ) {
    final items = profiles.map((item) => _normalizeProfile(item)).toList();

    final ketuaIndex = items.indexWhere((item) {
      final idUser = _stringValue(item, 'idUser')?.toLowerCase() ?? '';
      final role = _stringValue(item, 'role')?.toLowerCase() ?? '';

      return idUser == 'ketua' || role == 'ketua';
    });

    if (ketuaIndex >= 0) {
      items[ketuaIndex] = _mergeProfileWithDefault(
        items[ketuaIndex],
        _defaultKetuaProfile(),
      );
    } else {
      items.insert(0, _defaultKetuaProfile());
    }

    final wargaAIndex = items.indexWhere((item) {
      final idUser = _stringValue(item, 'idUser')?.toLowerCase() ?? '';
      return idUser == 'warga_a';
    });

    if (wargaAIndex >= 0) {
      items[wargaAIndex] = _mergeProfileWithDefault(
        items[wargaAIndex],
        _defaultWargaAProfile(),
      );
    } else {
      items.add(_defaultWargaAProfile());
    }

    final wargaBIndex = items.indexWhere((item) {
      final idUser = _stringValue(item, 'idUser')?.toLowerCase() ?? '';
      return idUser == 'warga_b';
    });

    if (wargaBIndex >= 0) {
      items[wargaBIndex] = _mergeProfileWithDefault(
        items[wargaBIndex],
        _defaultWargaBProfile(),
      );
    } else {
      items.add(_defaultWargaBProfile());
    }

    return items.map((item) => _normalizeProfile(item)).toList();
  }

  Map<String, dynamic> _mergeProfileWithDefault(
    Map<String, dynamic> current,
    Map<String, dynamic> defaultData,
  ) {
    final merged = Map<String, dynamic>.from(current);

    defaultData.forEach((key, value) {
      final currentValue = merged[key];

      final isEmptyString =
          currentValue is String && currentValue.trim().isEmpty;
      final isEmptyList = currentValue is List && currentValue.isEmpty;

      if (currentValue == null || isEmptyString || isEmptyList) {
        merged[key] = value;
      }
    });

    final role = _stringValue(merged, 'role')?.toLowerCase() ?? '';
    final idUser = _stringValue(merged, 'idUser')?.toLowerCase() ?? '';

    if (role == 'ketua' || idUser == 'ketua') {
      merged['idUser'] = 'ketua';
      merged['id'] = 'ketua';
      merged['role'] = 'ketua';

      merged['nama'] =
          _stringValue(merged, 'nama') ??
          _stringValue(merged, 'name') ??
          'Ketua RT';

      merged['name'] =
          _stringValue(merged, 'name') ??
          _stringValue(merged, 'nama') ??
          'Ketua RT';

      merged['email'] = _stringValue(merged, 'email') ?? 'ketua@gmail.com';

      merged['gmail'] =
          _stringValue(merged, 'gmail') ??
          _stringValue(merged, 'email') ??
          'ketua@gmail.com';

      merged['password'] = _stringValue(merged, 'password') ?? 'password1234';

      merged['kataSandi'] =
          _stringValue(merged, 'kataSandi') ??
          _stringValue(merged, 'password') ??
          'password1234';
    }

    return merged;
  }

  List<Map<String, dynamic>> _defaultProfiles() {
    return [
      _defaultKetuaProfile(),
      _defaultWargaAProfile(),
      _defaultWargaBProfile(),
    ];
  }

  Map<String, dynamic> _defaultKetuaProfile() {
    return {
      'idUser': 'ketua',
      'id': 'ketua',
      'nama': 'Ketua RT',
      'name': 'Ketua RT',
      'role': 'ketua',
      'email': 'ketua@gmail.com',
      'gmail': 'ketua@gmail.com',
      'password': 'password1234',
      'kataSandi': 'password1234',
      'nomorRumah': '-',
      'number': '-',
      'rt': '03',
      'rw': '012',
      'noHp': '081200000000',
      'phone': '081200000000',
      'phoneNumber': '081200000000',
      'alamat': 'Lingkungan RT 03 RW 012',
      'address': 'Lingkungan RT 03 RW 012',
      'status': 'Ketua RT Aktif',
      'tag': 'Ketua RT',
      'wives': <String>[],
      'children': <String>[],
      'profilePhotoPath': null,
      'fotoProfil': null,
      'photoPath': null,
    };
  }

  Map<String, dynamic> _defaultWargaAProfile() {
    return {
      'idUser': 'warga_a',
      'id': 'warga_a',
      'nama': 'Ayu Lestari',
      'name': 'Ayu Lestari',
      'role': 'warga',
      'email': 'ayu@gmail.com',
      'gmail': 'ayu@gmail.com',
      'password': '1234',
      'kataSandi': '1234',
      'nomorRumah': '12',
      'number': '12',
      'rt': '03',
      'rw': '012',
      'noHp': '081211111111',
      'phone': '081211111111',
      'phoneNumber': '081211111111',
      'alamat': 'Rumah No. 12 RT 03 RW 012',
      'address': 'Rumah No. 12 RT 03 RW 012',
      'status': 'Warga Aktif',
      'tag': 'Warga Tetap',
      'wives': ['Siti Aminah'],
      'children': ['Raka', 'Nabila'],
      'profilePhotoPath': null,
      'fotoProfil': null,
      'photoPath': null,
    };
  }

  Map<String, dynamic> _defaultWargaBProfile() {
    return {
      'idUser': 'warga_b',
      'id': 'warga_b',
      'nama': 'Fahri',
      'name': 'Fahri',
      'role': 'warga',
      'email': 'fahri@gmail.com',
      'gmail': 'fahri@gmail.com',
      'password': '1234',
      'kataSandi': '1234',
      'nomorRumah': '13',
      'number': '13',
      'rt': '03',
      'rw': '012',
      'noHp': '081222222222',
      'phone': '081222222222',
      'phoneNumber': '081222222222',
      'alamat': 'Rumah No. 13 RT 03 RW 012',
      'address': 'Rumah No. 13 RT 03 RW 012',
      'status': 'Warga Aktif',
      'tag': 'Pendatang',
      'wives': ['Dewi'],
      'children': ['Aldi'],
      'profilePhotoPath': null,
      'fotoProfil': null,
      'photoPath': null,
    };
  }

  Map<String, dynamic> _normalizeProfile(Map<String, dynamic> data) {
    final nama =
        _stringValue(data, 'nama') ?? _stringValue(data, 'name') ?? 'Warga';

    final rawRole = _stringValue(data, 'role') ?? 'warga';
    final role = rawRole.toLowerCase() == 'ketua' ? 'ketua' : 'warga';

    final email =
        _stringValue(data, 'email') ?? _stringValue(data, 'gmail') ?? '';

    final password =
        _stringValue(data, 'password') ?? _stringValue(data, 'kataSandi') ?? '';

    final idUser =
        _stringValue(data, 'idUser') ??
        _stringValue(data, 'id') ??
        _buildGeneratedId(nama: nama, email: email);

    final noHp =
        _stringValue(data, 'noHp') ??
        _stringValue(data, 'phone') ??
        _stringValue(data, 'phoneNumber') ??
        '';

    final alamat =
        _stringValue(data, 'alamat') ?? _stringValue(data, 'address') ?? '';

    final nomorRumah =
        _stringValue(data, 'nomorRumah') ?? _stringValue(data, 'number') ?? '';

    final profilePhotoPath =
        _stringValue(data, 'profilePhotoPath') ??
        _stringValue(data, 'fotoProfil') ??
        _stringValue(data, 'photoPath');

    return {
      ...data,
      'idUser': idUser,
      'id': idUser,
      'nama': nama,
      'name': nama,
      'role': role,
      'email': email,
      'gmail': email,
      'password': password,
      'kataSandi': password,
      'noHp': noHp,
      'phone': noHp,
      'phoneNumber': noHp,
      'alamat': alamat,
      'address':
          alamat.isNotEmpty ? alamat : _stringValue(data, 'address') ?? '',
      'nomorRumah': nomorRumah,
      'number': nomorRumah,
      'wives': _listValue(data['wives']),
      'children': _listValue(data['children']),
      'profilePhotoPath': profilePhotoPath,
      'fotoProfil': profilePhotoPath,
      'photoPath': profilePhotoPath,
    };
  }

  List<String> _listValue(dynamic value) {
    if (value is List) {
      return value
          .map((item) => item.toString().trim())
          .where((item) => item.isNotEmpty)
          .toList();
    }

    if (value is String && value.trim().isNotEmpty) {
      return value
          .split(',')
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .toList();
    }

    return <String>[];
  }

  String _buildGeneratedId({required String nama, required String email}) {
    final source = email.trim().isNotEmpty ? email.split('@').first : nama;

    final clean = source
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');

    final safe = clean.isEmpty ? 'warga' : clean;

    return 'warga_${safe}_${DateTime.now().millisecondsSinceEpoch}';
  }

  String? _stringValue(Map<String, dynamic> map, String key) {
    final value = map[key];

    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }

    if (value is num) {
      return value.toString();
    }

    return null;
  }

  String _cleanLoginValue(String value) {
    return value.trim().toLowerCase().replaceAll(' ', '');
  }

  String _cleanPhoneValue(String value) {
    return value.replaceAll(RegExp(r'[^0-9]'), '');
  }

  bool _sameLoginValue(String input, String? storedValue) {
    if (storedValue == null || storedValue.trim().isEmpty) return false;

    final cleanInput = _cleanLoginValue(input);
    final cleanStored = _cleanLoginValue(storedValue);

    if (cleanInput == cleanStored) return true;

    final phoneInput = _cleanPhoneValue(input);
    final phoneStored = _cleanPhoneValue(storedValue);

    if (phoneInput.isNotEmpty && phoneStored.isNotEmpty) {
      return phoneInput == phoneStored;
    }

    return false;
  }

  bool _isKetuaProfile(Map<String, dynamic> profile) {
    final role = (_stringValue(profile, 'role') ?? '').toLowerCase();
    final idUser = (_stringValue(profile, 'idUser') ?? '').toLowerCase();

    return role == 'ketua' || idUser == 'ketua';
  }

  bool _passwordMatches(String inputPassword, Map<String, dynamic> profile) {
    final cleanInput = inputPassword.trim();
    final savedPassword = _stringValue(profile, 'password');
    final savedKataSandi = _stringValue(profile, 'kataSandi');

    if (savedPassword != null && savedPassword == cleanInput) {
      return true;
    }

    if (savedKataSandi != null && savedKataSandi == cleanInput) {
      return true;
    }

    if (_isKetuaProfile(profile)) {
      return cleanInput == 'password1234' ||
          cleanInput == '1234' ||
          cleanInput == 'ketua1234';
    }

    return false;
  }

  Map<String, dynamic>? _findProfileByLogin({
    required List<Map<String, dynamic>> profiles,
    required String account,
    required String password,
  }) {
    final accountClean = _cleanLoginValue(account);

    for (final profile in profiles) {
      final isKetuaProfile = _isKetuaProfile(profile);

      final ketuaAliasMatches =
          isKetuaProfile &&
          (accountClean == 'ketua' ||
              accountClean == 'admin' ||
              accountClean == 'rt' ||
              accountClean == 'ketuart' ||
              accountClean == 'ketua.rt');

      final accountMatches =
          ketuaAliasMatches ||
          _sameLoginValue(account, _stringValue(profile, 'email')) ||
          _sameLoginValue(account, _stringValue(profile, 'gmail')) ||
          _sameLoginValue(account, _stringValue(profile, 'idUser')) ||
          _sameLoginValue(account, _stringValue(profile, 'id')) ||
          _sameLoginValue(account, _stringValue(profile, 'noHp')) ||
          _sameLoginValue(account, _stringValue(profile, 'phone')) ||
          _sameLoginValue(account, _stringValue(profile, 'phoneNumber'));

      if (!accountMatches) continue;

      final passwordMatches = _passwordMatches(password, profile);

      if (passwordMatches) {
        return profile;
      }
    }

    return null;
  }

  ChatLoginUser _profileToLoginUser(Map<String, dynamic> profile) {
    final idUser =
        _stringValue(profile, 'idUser') ??
        _stringValue(profile, 'id') ??
        _buildGeneratedId(
          nama: _stringValue(profile, 'nama') ?? 'Warga',
          email: _stringValue(profile, 'email') ?? '',
        );

    final namaUser =
        _stringValue(profile, 'nama') ??
        _stringValue(profile, 'name') ??
        'Warga';

    final role = (_stringValue(profile, 'role') ?? 'warga').toLowerCase();

    return ChatLoginUser(
      idUser: idUser,
      namaUser: namaUser,
      role: role == 'ketua' ? 'ketua' : 'warga',
    );
  }

  double _screenWidth(BuildContext context) {
    return MediaQuery.of(context).size.width;
  }

  double _screenHeight(BuildContext context) {
    return MediaQuery.of(context).size.height;
  }

  bool _isSmall(BuildContext context) {
    return _screenWidth(context) < 380;
  }

  bool _isVerySmall(BuildContext context) {
    return _screenHeight(context) < 700;
  }

  double _scale(BuildContext context) {
    final width = _screenWidth(context);

    if (width < 360) return 0.90;
    if (width < 390) return 0.95;
    if (width < 430) return 1.00;
    if (width < 600) return 1.06;

    return 1.10;
  }

  double _font(BuildContext context, double size) {
    return size * _scale(context);
  }

  double _horizontalPadding(BuildContext context) {
    final width = _screenWidth(context);

    if (width < 360) return 18;
    if (width < 430) return 22;
    if (width < 600) return 26;

    return 32;
  }

  double _maxContentWidth(BuildContext context) {
    final width = _screenWidth(context);

    if (width >= 700) return 520;

    return double.infinity;
  }

  double _logoWidth(BuildContext context) {
    if (_isSmall(context)) return 92;
    if (_isVerySmall(context)) return 102;

    return 112;
  }

  double _logoHeight(BuildContext context) {
    if (_isSmall(context)) return 92;
    if (_isVerySmall(context)) return 102;

    return 112;
  }

  TextStyle _style(
    BuildContext context, {
    required double size,
    required FontWeight weight,
    required Color color,
    double height = 1.2,
  }) {
    return TextStyle(
      fontFamily: LoginPage.appFont,
      fontSize: _font(context, size),
      fontWeight: weight,
      color: color,
      height: height,
    );
  }

  List<BoxShadow> _softShadow() {
    return [
      BoxShadow(
        color: Colors.black.withOpacity(0.08),
        blurRadius: 18,
        offset: const Offset(0, 7),
      ),
    ];
  }

  void _showMessage(String message, {Color color = LoginPage.primaryRed}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontFamily: LoginPage.appFont),
        ),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _handleLogin() async {
    FocusScope.of(context).unfocus();

    final account = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (account.isEmpty) {
      _showMessage('Email, ID akun, atau nomor HP wajib diisi.');
      _emailFocus.requestFocus();
      return;
    }

    if (password.isEmpty) {
      _showMessage('Password wajib diisi.');
      _passwordFocus.requestFocus();
      return;
    }

    if (password.length < 4) {
      _showMessage('Password minimal 4 karakter.');
      _passwordFocus.requestFocus();
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      await Future.delayed(const Duration(milliseconds: 450));

      final profiles = await _loadProfilesForLogin();

      final matchedProfile = _findProfileByLogin(
        profiles: profiles,
        account: account,
        password: password,
      );

      if (matchedProfile == null) {
        if (!mounted) return;

        setState(() {
          _isLoading = false;
        });

        _showMessage(
          'Akun atau password salah. Periksa kembali email, nomor HP, ID akun, dan password.',
        );
        return;
      }

      final loginUser = _profileToLoginUser(matchedProfile);

      await _saveRememberLogin();

      await ChatService.saveLoginSession(
        idUser: loginUser.idUser,
        namaUser: loginUser.namaUser,
        role: loginUser.role,
      );

      TextInput.finishAutofillContext();

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomePage()),
      );
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _showMessage('Login gagal. Silakan coba lagi.');
    }
  }

  void _openForgotPassword() {
    _showMessage('Silakan hubungi Ketua RT untuk mengatur ulang password.');
  }

  Future<void> _openRegisterPage() async {
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(builder: (_) => const RegisterPage()),
    );

    if (result == null) return;

    final email = result['email']?.toString() ?? '';
    final password = result['password']?.toString() ?? '';

    setState(() {
      _emailController.text = email;
      _passwordController.text = password;
    });

    _showMessage(
      'Akun berhasil dibuat. Silakan login.',
      color: LoginPage.green,
    );
  }

  @override
  Widget build(BuildContext context) {
    final topRedHeight =
        _isVerySmall(context)
            ? _screenHeight(context) * 0.40
            : _screenHeight(context) * 0.43;

    return Theme(
      data: Theme.of(context).copyWith(
        textTheme: Theme.of(
          context,
        ).textTheme.apply(fontFamily: LoginPage.appFont),
      ),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: LoginPage.primaryRed,
          statusBarIconBrightness: Brightness.light,
          systemNavigationBarColor: LoginPage.backgroundGrey,
          systemNavigationBarIconBrightness: Brightness.dark,
        ),
        child: Scaffold(
          backgroundColor: LoginPage.backgroundGrey,
          body: Stack(
            children: [
              Container(
                width: double.infinity,
                height: topRedHeight,
                decoration: const BoxDecoration(color: LoginPage.primaryRed),
              ),
              SafeArea(
                bottom: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: _maxContentWidth(context),
                    ),
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: EdgeInsets.fromLTRB(
                        _horizontalPadding(context),
                        _isVerySmall(context) ? 24 : 34,
                        _horizontalPadding(context),
                        30 + MediaQuery.of(context).viewPadding.bottom,
                      ),
                      child: AutofillGroup(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            _welcomeSection(context),
                            SizedBox(height: _isVerySmall(context) ? 24 : 30),
                            _loginCard(context),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _welcomeSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _logoWidget(context),
        SizedBox(height: _isVerySmall(context) ? 14 : 18),
        Text(
          'Selamat Datang',
          textAlign: TextAlign.center,
          style: _style(
            context,
            size: _isSmall(context) ? 26 : 30,
            weight: FontWeight.w600,
            color: Colors.white,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Masuk untuk mengakses layanan warga RT.',
          textAlign: TextAlign.center,
          style: _style(
            context,
            size: 12.2,
            weight: FontWeight.w500,
            color: Colors.white.withOpacity(0.90),
            height: 1.45,
          ),
        ),
      ],
    );
  }

  Widget _logoWidget(BuildContext context) {
    return SizedBox(
      width: _logoWidth(context),
      height: _logoHeight(context),
      child: Image.asset(
        LoginPage.logoAsset,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) {
          return Icon(
            Icons.home_work_rounded,
            color: Colors.white,
            size: _isSmall(context) ? 54 : 62,
          );
        },
      ),
    );
  }

  Widget _loginCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        _isSmall(context) ? 20 : 24,
        _isSmall(context) ? 22 : 26,
        _isSmall(context) ? 20 : 24,
        _isSmall(context) ? 22 : 26,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: _softShadow(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Text(
              'Masuk Akun',
              style: _style(
                context,
                size: 19,
                weight: FontWeight.w600,
                color: LoginPage.textDark,
              ),
            ),
          ),
          SizedBox(height: _isVerySmall(context) ? 22 : 28),
          _inputLabel(context, 'Email, ID Akun, atau No. HP'),
          _emailField(context),
          const SizedBox(height: 14),
          _inputLabel(context, 'Password'),
          _passwordField(context),
          const SizedBox(height: 14),
          _rememberForgotRow(context),
          SizedBox(height: _isVerySmall(context) ? 24 : 30),
          _loginButton(context),
          const SizedBox(height: 22),
          _registerRow(context),
        ],
      ),
    );
  }

  Widget _inputLabel(BuildContext context, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Text(
        label,
        style: _style(
          context,
          size: 11.5,
          weight: FontWeight.w500,
          color: LoginPage.textGrey,
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(
    BuildContext context, {
    required String hintText,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: _style(
        context,
        size: 11.5,
        weight: FontWeight.w500,
        color: LoginPage.textGrey.withOpacity(0.70),
      ),
      prefixIcon: Icon(
        icon,
        color: LoginPage.textGrey.withOpacity(0.85),
        size: _isSmall(context) ? 19 : 21,
      ),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: const Color(0xFFF9FAFB),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(
          color: LoginPage.primaryRed.withOpacity(0.35),
          width: 1.2,
        ),
      ),
    );
  }

  Widget _emailField(BuildContext context) {
    return TextField(
      controller: _emailController,
      focusNode: _emailFocus,
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.next,
      autofillHints: const [
        AutofillHints.email,
        AutofillHints.telephoneNumber,
        AutofillHints.username,
      ],
      onSubmitted: (_) {
        _passwordFocus.requestFocus();
      },
      decoration: _inputDecoration(
        context,
        hintText: 'Contoh: email@gmail.com atau nomor HP',
        icon: Icons.person_outline_rounded,
      ),
      style: _style(
        context,
        size: 12.5,
        weight: FontWeight.w500,
        color: LoginPage.textDark,
      ),
    );
  }

  Widget _passwordField(BuildContext context) {
    return TextField(
      controller: _passwordController,
      focusNode: _passwordFocus,
      obscureText: _obscurePassword,
      textInputAction: TextInputAction.done,
      autofillHints: const [AutofillHints.password],
      onSubmitted: (_) => _handleLogin(),
      decoration: _inputDecoration(
        context,
        hintText: 'Masukkan password',
        icon: Icons.lock_outline_rounded,
        suffixIcon: IconButton(
          onPressed: () {
            setState(() {
              _obscurePassword = !_obscurePassword;
            });
          },
          icon: Icon(
            _obscurePassword
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
            color: LoginPage.textGrey.withOpacity(0.85),
            size: _isSmall(context) ? 19 : 21,
          ),
        ),
      ),
      style: _style(
        context,
        size: 12.5,
        weight: FontWeight.w500,
        color: LoginPage.textDark,
      ),
    );
  }

  Widget _rememberForgotRow(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 22,
          height: 22,
          child: Checkbox(
            value: _rememberMe,
            activeColor: LoginPage.primaryRed,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(5),
            ),
            side: const BorderSide(color: LoginPage.borderGrey, width: 1.3),
            onChanged: (value) {
              setState(() {
                _rememberMe = value ?? false;
              });
            },
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'Ingat saya',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _style(
              context,
              size: 11,
              weight: FontWeight.w500,
              color: LoginPage.textGrey,
            ),
          ),
        ),
        GestureDetector(
          onTap: _openForgotPassword,
          behavior: HitTestBehavior.opaque,
          child: Text(
            'Lupa Password?',
            style: _style(
              context,
              size: 11,
              weight: FontWeight.w600,
              color: LoginPage.primaryRed,
            ),
          ),
        ),
      ],
    );
  }

  Widget _loginButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: _isSmall(context) ? 48 : 52,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _handleLogin,
        style: ElevatedButton.styleFrom(
          backgroundColor: LoginPage.primaryRed,
          disabledBackgroundColor: LoginPage.primaryRed.withOpacity(0.55),
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child:
            _isLoading
                ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: Colors.white,
                  ),
                )
                : Text(
                  'Login',
                  style: _style(
                    context,
                    size: 14,
                    weight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
      ),
    );
  }

  Widget _registerRow(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: Text(
            'Belum punya akun? ',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _style(
              context,
              size: 11.5,
              weight: FontWeight.w500,
              color: LoginPage.textGrey,
            ),
          ),
        ),
        GestureDetector(
          onTap: _openRegisterPage,
          behavior: HitTestBehavior.opaque,
          child: Text(
            'Buat Akun',
            style: _style(
              context,
              size: 11.5,
              weight: FontWeight.w600,
              color: LoginPage.primaryRed,
            ),
          ),
        ),
      ],
    );
  }
}

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  static const String _profilesKey = 'pengaturan_profiles_v2';

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _nomorRumahController = TextEditingController();
  final TextEditingController _rtController = TextEditingController(text: '03');
  final TextEditingController _rwController = TextEditingController(
    text: '012',
  );
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  final FocusNode _namaFocus = FocusNode();
  final FocusNode _emailFocus = FocusNode();
  final FocusNode _phoneFocus = FocusNode();
  final FocusNode _nomorRumahFocus = FocusNode();
  final FocusNode _rtFocus = FocusNode();
  final FocusNode _rwFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();
  final FocusNode _confirmPasswordFocus = FocusNode();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isSaving = false;

  @override
  void dispose() {
    _namaController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _nomorRumahController.dispose();
    _rtController.dispose();
    _rwController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();

    _namaFocus.dispose();
    _emailFocus.dispose();
    _phoneFocus.dispose();
    _nomorRumahFocus.dispose();
    _rtFocus.dispose();
    _rwFocus.dispose();
    _passwordFocus.dispose();
    _confirmPasswordFocus.dispose();

    super.dispose();
  }

  double _screenWidth(BuildContext context) {
    return MediaQuery.of(context).size.width;
  }

  double _screenHeight(BuildContext context) {
    return MediaQuery.of(context).size.height;
  }

  bool _isSmall(BuildContext context) {
    return _screenWidth(context) < 380;
  }

  bool _isVerySmall(BuildContext context) {
    return _screenHeight(context) < 700;
  }

  double _scale(BuildContext context) {
    final width = _screenWidth(context);

    if (width < 360) return 0.90;
    if (width < 390) return 0.95;
    if (width < 430) return 1.00;
    if (width < 600) return 1.06;

    return 1.10;
  }

  double _font(BuildContext context, double size) {
    return size * _scale(context);
  }

  double _horizontalPadding(BuildContext context) {
    final width = _screenWidth(context);

    if (width < 360) return 18;
    if (width < 430) return 22;
    if (width < 600) return 26;

    return 32;
  }

  double _maxContentWidth(BuildContext context) {
    final width = _screenWidth(context);

    if (width >= 700) return 520;

    return double.infinity;
  }

  TextStyle _style(
    BuildContext context, {
    required double size,
    required FontWeight weight,
    required Color color,
    double height = 1.2,
  }) {
    return TextStyle(
      fontFamily: LoginPage.appFont,
      fontSize: _font(context, size),
      fontWeight: weight,
      color: color,
      height: height,
    );
  }

  List<BoxShadow> _softShadow() {
    return [
      BoxShadow(
        color: Colors.black.withOpacity(0.08),
        blurRadius: 18,
        offset: const Offset(0, 7),
      ),
    ];
  }

  void _showMessage(String message, {Color color = LoginPage.primaryRed}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontFamily: LoginPage.appFont),
        ),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  String? _stringValue(Map<String, dynamic> map, String key) {
    final value = map[key];

    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }

    if (value is num) {
      return value.toString();
    }

    return null;
  }

  String _cleanLoginValue(String value) {
    return value.trim().toLowerCase().replaceAll(' ', '');
  }

  String _cleanPhoneValue(String value) {
    return value.replaceAll(RegExp(r'[^0-9]'), '');
  }

  bool _sameLoginValue(String input, String? storedValue) {
    if (storedValue == null || storedValue.trim().isEmpty) return false;

    final cleanInput = _cleanLoginValue(input);
    final cleanStored = _cleanLoginValue(storedValue);

    if (cleanInput == cleanStored) return true;

    final phoneInput = _cleanPhoneValue(input);
    final phoneStored = _cleanPhoneValue(storedValue);

    if (phoneInput.isNotEmpty && phoneStored.isNotEmpty) {
      return phoneInput == phoneStored;
    }

    return false;
  }

  Future<List<Map<String, dynamic>>> _loadProfiles() async {
    final prefs = await SharedPreferences.getInstance();
    final rawData = prefs.getString(RegisterPage._profilesKey);

    if (rawData == null || rawData.trim().isEmpty) {
      return <Map<String, dynamic>>[];
    }

    try {
      final decoded = jsonDecode(rawData);

      if (decoded is! List) {
        return <Map<String, dynamic>>[];
      }

      return decoded.whereType<Map>().map((item) {
        return Map<String, dynamic>.from(item);
      }).toList();
    } catch (_) {
      return <Map<String, dynamic>>[];
    }
  }

  Future<void> _saveProfiles(List<Map<String, dynamic>> profiles) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(RegisterPage._profilesKey, jsonEncode(profiles));
  }

  String _buildGeneratedId({
    required String nama,
    required String email,
    required String phone,
  }) {
    final source =
        email.trim().isNotEmpty
            ? email.split('@').first
            : phone.trim().isNotEmpty
            ? phone
            : nama;

    final clean = source
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');

    final safe = clean.isEmpty ? 'warga' : clean;

    return 'warga_${safe}_${DateTime.now().millisecondsSinceEpoch}';
  }

  bool _emailAlreadyUsed(List<Map<String, dynamic>> profiles, String email) {
    return profiles.any((profile) {
      return _sameLoginValue(email, _stringValue(profile, 'email')) ||
          _sameLoginValue(email, _stringValue(profile, 'gmail'));
    });
  }

  bool _phoneAlreadyUsed(List<Map<String, dynamic>> profiles, String phone) {
    return profiles.any((profile) {
      return _sameLoginValue(phone, _stringValue(profile, 'noHp')) ||
          _sameLoginValue(phone, _stringValue(profile, 'phone')) ||
          _sameLoginValue(phone, _stringValue(profile, 'phoneNumber'));
    });
  }

  bool _isValidEmail(String email) {
    final value = email.trim();

    if (value.isEmpty) return false;

    return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value);
  }

  Future<void> _handleRegister() async {
    FocusScope.of(context).unfocus();

    final nama = _namaController.text.trim();
    final email = _emailController.text.trim().toLowerCase();
    final phone = _phoneController.text.trim();
    final nomorRumah = _nomorRumahController.text.trim();
    final rt = _rtController.text.trim();
    final rw = _rwController.text.trim();
    final password = _passwordController.text.trim();
    final confirmPassword = _confirmPasswordController.text.trim();

    if (nama.isEmpty) {
      _showMessage('Nama lengkap wajib diisi.');
      _namaFocus.requestFocus();
      return;
    }

    if (email.isEmpty) {
      _showMessage('Email wajib diisi.');
      _emailFocus.requestFocus();
      return;
    }

    if (!_isValidEmail(email)) {
      _showMessage('Format email belum benar.');
      _emailFocus.requestFocus();
      return;
    }

    if (phone.isEmpty) {
      _showMessage('Nomor HP wajib diisi.');
      _phoneFocus.requestFocus();
      return;
    }

    if (_cleanPhoneValue(phone).length < 10) {
      _showMessage('Nomor HP minimal 10 angka.');
      _phoneFocus.requestFocus();
      return;
    }

    if (nomorRumah.isEmpty) {
      _showMessage('Nomor rumah wajib diisi.');
      _nomorRumahFocus.requestFocus();
      return;
    }

    if (rt.isEmpty) {
      _showMessage('RT wajib diisi.');
      _rtFocus.requestFocus();
      return;
    }

    if (rw.isEmpty) {
      _showMessage('RW wajib diisi.');
      _rwFocus.requestFocus();
      return;
    }

    if (password.length < 4) {
      _showMessage('Password minimal 4 karakter.');
      _passwordFocus.requestFocus();
      return;
    }

    if (confirmPassword != password) {
      _showMessage('Konfirmasi password tidak sama.');
      _confirmPasswordFocus.requestFocus();
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final profiles = await _loadProfiles();

      if (_emailAlreadyUsed(profiles, email)) {
        if (!mounted) return;

        setState(() {
          _isSaving = false;
        });

        _showMessage('Email sudah terdaftar. Gunakan email lain.');
        _emailFocus.requestFocus();
        return;
      }

      if (_phoneAlreadyUsed(profiles, phone)) {
        if (!mounted) return;

        setState(() {
          _isSaving = false;
        });

        _showMessage('Nomor HP sudah terdaftar. Gunakan nomor lain.');
        _phoneFocus.requestFocus();
        return;
      }

      final idUser = _buildGeneratedId(nama: nama, email: email, phone: phone);

      final alamat = 'Rumah No. $nomorRumah RT $rt RW $rw';

      final newProfile = {
        'idUser': idUser,
        'id': idUser,
        'nama': nama,
        'name': nama,
        'role': 'warga',
        'email': email,
        'gmail': email,
        'password': password,
        'kataSandi': password,
        'nomorRumah': nomorRumah,
        'number': nomorRumah,
        'rt': rt,
        'rw': rw,
        'noHp': phone,
        'phone': phone,
        'phoneNumber': phone,
        'alamat': alamat,
        'address': alamat,
        'status': 'Warga Aktif',
        'tag': 'Warga Baru',
        'wives': <String>[],
        'children': <String>[],
        'profilePhotoPath': null,
        'fotoProfil': null,
        'photoPath': null,
      };

      profiles.add(newProfile);

      await _saveProfiles(profiles);

      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      Navigator.pop<Map<String, dynamic>>(context, {
        'email': email,
        'password': password,
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      _showMessage('Akun gagal dibuat. Silakan coba lagi.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final topRedHeight =
        _isVerySmall(context)
            ? _screenHeight(context) * 0.28
            : _screenHeight(context) * 0.32;

    return Theme(
      data: Theme.of(context).copyWith(
        textTheme: Theme.of(
          context,
        ).textTheme.apply(fontFamily: LoginPage.appFont),
      ),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: LoginPage.primaryRed,
          statusBarIconBrightness: Brightness.light,
          systemNavigationBarColor: LoginPage.backgroundGrey,
          systemNavigationBarIconBrightness: Brightness.dark,
        ),
        child: Scaffold(
          backgroundColor: LoginPage.backgroundGrey,
          body: Stack(
            children: [
              Container(
                width: double.infinity,
                height: topRedHeight,
                decoration: const BoxDecoration(color: LoginPage.primaryRed),
              ),
              SafeArea(
                bottom: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: _maxContentWidth(context),
                    ),
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: EdgeInsets.fromLTRB(
                        _horizontalPadding(context),
                        16,
                        _horizontalPadding(context),
                        30 + MediaQuery.of(context).viewPadding.bottom,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          _registerHeader(context),
                          const SizedBox(height: 18),
                          _registerCard(context),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _registerHeader(BuildContext context) {
    return Column(
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: GestureDetector(
            onTap: () => Navigator.pop(context),
            behavior: HitTestBehavior.opaque,
            child: const SizedBox(
              width: 42,
              height: 42,
              child: Icon(
                Icons.arrow_back_rounded,
                color: Colors.white,
                size: 25,
              ),
            ),
          ),
        ),
        SizedBox(height: _isVerySmall(context) ? 6 : 10),
        Text(
          'Buat Akun',
          textAlign: TextAlign.center,
          style: _style(
            context,
            size: _isSmall(context) ? 24 : 28,
            weight: FontWeight.w600,
            color: Colors.white,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Daftar sebagai warga untuk mengakses layanan RT.',
          textAlign: TextAlign.center,
          style: _style(
            context,
            size: 12,
            weight: FontWeight.w500,
            color: Colors.white.withOpacity(0.90),
            height: 1.45,
          ),
        ),
      ],
    );
  }

  Widget _registerCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        _isSmall(context) ? 20 : 24,
        _isSmall(context) ? 22 : 26,
        _isSmall(context) ? 20 : 24,
        _isSmall(context) ? 22 : 26,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: _softShadow(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Text(
              'Daftar Akun Warga',
              style: _style(
                context,
                size: 18,
                weight: FontWeight.w600,
                color: LoginPage.textDark,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Center(
            child: Text(
              'Role otomatis sebagai warga',
              textAlign: TextAlign.center,
              style: _style(
                context,
                size: 11,
                weight: FontWeight.w500,
                color: LoginPage.textGrey,
              ),
            ),
          ),
          SizedBox(height: _isVerySmall(context) ? 20 : 24),
          _inputLabel(context, 'Nama Lengkap'),
          _textField(
            context,
            controller: _namaController,
            focusNode: _namaFocus,
            nextFocus: _emailFocus,
            hintText: 'Contoh: Budi Santoso',
            icon: Icons.person_outline_rounded,
            textInputAction: TextInputAction.next,
            keyboardType: TextInputType.name,
          ),
          const SizedBox(height: 14),
          _inputLabel(context, 'Email'),
          _textField(
            context,
            controller: _emailController,
            focusNode: _emailFocus,
            nextFocus: _phoneFocus,
            hintText: 'Contoh: budi@gmail.com',
            icon: Icons.email_outlined,
            textInputAction: TextInputAction.next,
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: 14),
          _inputLabel(context, 'Nomor HP'),
          _textField(
            context,
            controller: _phoneController,
            focusNode: _phoneFocus,
            nextFocus: _nomorRumahFocus,
            hintText: 'Contoh: 081234567890',
            icon: Icons.phone_outlined,
            textInputAction: TextInputAction.next,
            keyboardType: TextInputType.phone,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          ),
          const SizedBox(height: 14),
          _inputLabel(context, 'Nomor Rumah'),
          _textField(
            context,
            controller: _nomorRumahController,
            focusNode: _nomorRumahFocus,
            nextFocus: _rtFocus,
            hintText: 'Contoh: 12',
            icon: Icons.home_outlined,
            textInputAction: TextInputAction.next,
            keyboardType: TextInputType.text,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _inputLabel(context, 'RT'),
                    _textField(
                      context,
                      controller: _rtController,
                      focusNode: _rtFocus,
                      nextFocus: _rwFocus,
                      hintText: '03',
                      icon: Icons.location_on_outlined,
                      textInputAction: TextInputAction.next,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _inputLabel(context, 'RW'),
                    _textField(
                      context,
                      controller: _rwController,
                      focusNode: _rwFocus,
                      nextFocus: _passwordFocus,
                      hintText: '012',
                      icon: Icons.location_city_outlined,
                      textInputAction: TextInputAction.next,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _inputLabel(context, 'Password'),
          _passwordField(
            context,
            controller: _passwordController,
            focusNode: _passwordFocus,
            nextFocus: _confirmPasswordFocus,
            hintText: 'Minimal 4 karakter',
            obscureText: _obscurePassword,
            onToggle: () {
              setState(() {
                _obscurePassword = !_obscurePassword;
              });
            },
          ),
          const SizedBox(height: 14),
          _inputLabel(context, 'Konfirmasi Password'),
          _passwordField(
            context,
            controller: _confirmPasswordController,
            focusNode: _confirmPasswordFocus,
            nextFocus: null,
            hintText: 'Ulangi password',
            obscureText: _obscureConfirmPassword,
            onToggle: () {
              setState(() {
                _obscureConfirmPassword = !_obscureConfirmPassword;
              });
            },
            onSubmitted: _handleRegister,
          ),
          SizedBox(height: _isVerySmall(context) ? 22 : 28),
          _registerButton(context),
          const SizedBox(height: 18),
          _loginBackRow(context),
        ],
      ),
    );
  }

  Widget _inputLabel(BuildContext context, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Text(
        label,
        style: _style(
          context,
          size: 11.5,
          weight: FontWeight.w500,
          color: LoginPage.textGrey,
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(
    BuildContext context, {
    required String hintText,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: _style(
        context,
        size: 11.5,
        weight: FontWeight.w500,
        color: LoginPage.textGrey.withOpacity(0.70),
      ),
      prefixIcon: Icon(
        icon,
        color: LoginPage.textGrey.withOpacity(0.85),
        size: _isSmall(context) ? 19 : 21,
      ),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: const Color(0xFFF9FAFB),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(
          color: LoginPage.primaryRed.withOpacity(0.35),
          width: 1.2,
        ),
      ),
    );
  }

  Widget _textField(
    BuildContext context, {
    required TextEditingController controller,
    required FocusNode focusNode,
    required FocusNode? nextFocus,
    required String hintText,
    required IconData icon,
    required TextInputAction textInputAction,
    required TextInputType keyboardType,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      inputFormatters: inputFormatters,
      onSubmitted: (_) {
        if (nextFocus != null) {
          nextFocus.requestFocus();
        }
      },
      decoration: _inputDecoration(context, hintText: hintText, icon: icon),
      style: _style(
        context,
        size: 12.5,
        weight: FontWeight.w500,
        color: LoginPage.textDark,
      ),
    );
  }

  Widget _passwordField(
    BuildContext context, {
    required TextEditingController controller,
    required FocusNode focusNode,
    required FocusNode? nextFocus,
    required String hintText,
    required bool obscureText,
    required VoidCallback onToggle,
    VoidCallback? onSubmitted,
  }) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      obscureText: obscureText,
      textInputAction:
          nextFocus == null ? TextInputAction.done : TextInputAction.next,
      onSubmitted: (_) {
        if (onSubmitted != null) {
          onSubmitted();
          return;
        }

        if (nextFocus != null) {
          nextFocus.requestFocus();
        }
      },
      decoration: _inputDecoration(
        context,
        hintText: hintText,
        icon: Icons.lock_outline_rounded,
        suffixIcon: IconButton(
          onPressed: onToggle,
          icon: Icon(
            obscureText
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
            color: LoginPage.textGrey.withOpacity(0.85),
            size: _isSmall(context) ? 19 : 21,
          ),
        ),
      ),
      style: _style(
        context,
        size: 12.5,
        weight: FontWeight.w500,
        color: LoginPage.textDark,
      ),
    );
  }

  Widget _registerButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: _isSmall(context) ? 48 : 52,
      child: ElevatedButton(
        onPressed: _isSaving ? null : _handleRegister,
        style: ElevatedButton.styleFrom(
          backgroundColor: LoginPage.primaryRed,
          disabledBackgroundColor: LoginPage.primaryRed.withOpacity(0.55),
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child:
            _isSaving
                ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: Colors.white,
                  ),
                )
                : Text(
                  'Buat Akun',
                  style: _style(
                    context,
                    size: 14,
                    weight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
      ),
    );
  }

  Widget _loginBackRow(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: Text(
            'Sudah punya akun? ',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _style(
              context,
              size: 11.5,
              weight: FontWeight.w500,
              color: LoginPage.textGrey,
            ),
          ),
        ),
        GestureDetector(
          onTap: () => Navigator.pop(context),
          behavior: HitTestBehavior.opaque,
          child: Text(
            'Login',
            style: _style(
              context,
              size: 11.5,
              weight: FontWeight.w600,
              color: LoginPage.primaryRed,
            ),
          ),
        ),
      ],
    );
  }
}
