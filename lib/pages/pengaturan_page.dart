// pengaturan_page.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'iuran_page.dart';
import 'login_page.dart';
import '../services/chat_services.dart';

class PengaturanPage extends StatefulWidget {
  const PengaturanPage({super.key});

  static const String appFont = 'Poppins';

  @override
  State<PengaturanPage> createState() => _PengaturanPageState();
}

class _PengaturanPageState extends State<PengaturanPage> {
  static const Color primaryRed = Color(0xFFEF2028);
  static const Color backgroundGrey = Color(0xFFF5F6FA);
  static const Color textDark = Color(0xFF111827);
  static const Color textGrey = Color(0xFF6B7280);
  static const Color green = Color(0xFF17B857);
  static const Color orange = Color(0xFFF59E0B);
  static const Color blue = Color(0xFF2F6BFF);

  static const String _profilesKey = 'pengaturan_profiles_v2';
  static const String _helpHistoryKey = 'pengaturan_help_history_v1';

  bool _isLoading = true;

  ChatLoginUser? _loginUser;
  _AccountProfile? _currentProfile;
  List<_AccountProfile> _profiles = [];

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  bool get _isKetuaLogin {
    final user = _loginUser;

    if (user == null) {
      return _currentProfile?.isKetua ?? false;
    }

    return user.role.toLowerCase() == 'ketua' ||
        user.idUser.toLowerCase() == 'ketua';
  }

  Future<void> _loadInitialData() async {
    final loginUser = await ChatService.getLoginSession();

    final activeUser =
        loginUser ??
        ChatLoginUser(
          idUser: 'warga_a',
          namaUser: 'Ayu Lestari',
          role: 'warga',
        );

    final loadedProfiles = await _loadProfiles();
    final fixedProfiles = _ensureRequiredProfiles(loadedProfiles, activeUser);
    final currentProfile = _findProfileForLogin(fixedProfiles, activeUser);

    if (!mounted) return;

    setState(() {
      _loginUser = activeUser;
      _profiles = fixedProfiles;
      _currentProfile = currentProfile;
      _isLoading = false;
    });

    await _saveProfiles(fixedProfiles);
  }

  Future<List<_AccountProfile>> _loadProfiles() async {
    final prefs = await SharedPreferences.getInstance();
    final rawData = prefs.getString(_profilesKey);

    if (rawData == null || rawData.trim().isEmpty) {
      return _defaultProfiles();
    }

    try {
      final decoded = jsonDecode(rawData);

      if (decoded is! List) {
        return _defaultProfiles();
      }

      final result =
          decoded.whereType<Map>().map((item) {
            return _AccountProfile.fromJson(Map<String, dynamic>.from(item));
          }).toList();

      if (result.isEmpty) {
        return _defaultProfiles();
      }

      return result;
    } catch (_) {
      return _defaultProfiles();
    }
  }

  Future<void> _saveProfiles(List<_AccountProfile> profiles) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(profiles.map((item) => item.toJson()).toList());
    await prefs.setString(_profilesKey, encoded);
  }

  List<_AccountProfile> _defaultProfiles() {
    return const [
      _AccountProfile(
        idUser: 'ketua',
        nama: 'Ketua RT',
        role: 'ketua',
        email: 'ketuart@gmail.com',
        password: 'ketua123',
        nomorRumah: '-',
        rt: '03',
        rw: '012',
        noHp: '0812-0000-0000',
        alamat: 'Lingkungan RT 03 RW 012',
        status: 'Ketua RT Aktif',
        tag: 'Ketua RT',
        profilePhotoPath: null,
      ),
      _AccountProfile(
        idUser: 'warga_a',
        nama: 'Ayu Lestari',
        role: 'warga',
        email: 'ayu.lestari@gmail.com',
        password: 'warga123',
        nomorRumah: '12',
        rt: '03',
        rw: '012',
        noHp: '0812-1111-1111',
        alamat: 'Rumah No. 12 RT 03 RW 012',
        status: 'Warga Aktif',
        tag: 'Warga Tetap',
        profilePhotoPath: null,
      ),
      _AccountProfile(
        idUser: 'warga_b',
        nama: 'Fahri',
        role: 'warga',
        email: 'fahri@gmail.com',
        password: 'warga123',
        nomorRumah: '13',
        rt: '03',
        rw: '012',
        noHp: '0812-2222-2222',
        alamat: 'Rumah No. 13 RT 03 RW 012',
        status: 'Warga Aktif',
        tag: 'Pendatang',
        profilePhotoPath: null,
      ),
    ];
  }

  List<_AccountProfile> _ensureRequiredProfiles(
    List<_AccountProfile> source,
    ChatLoginUser user,
  ) {
    final items = List<_AccountProfile>.from(source);
    final defaults = _defaultProfiles();

    if (!items.any((item) => item.idUser == 'ketua')) {
      items.insert(0, defaults.firstWhere((item) => item.idUser == 'ketua'));
    }

    if (!items.any((item) => item.idUser == 'warga_a')) {
      items.add(defaults.firstWhere((item) => item.idUser == 'warga_a'));
    }

    if (!items.any((item) => item.idUser == 'warga_b')) {
      items.add(defaults.firstWhere((item) => item.idUser == 'warga_b'));
    }

    if (!items.any((item) => item.idUser == user.idUser)) {
      items.add(_profileFromLoginUser(user));
    }

    return items;
  }

  _AccountProfile _profileFromLoginUser(ChatLoginUser user) {
    final idUser = user.idUser.toLowerCase();
    final role = user.role.toLowerCase();

    if (role == 'ketua' || idUser == 'ketua') {
      return _AccountProfile(
        idUser: user.idUser,
        nama: user.namaUser,
        role: 'ketua',
        email: 'ketuart@gmail.com',
        password: 'ketua123',
        nomorRumah: '-',
        rt: '03',
        rw: '012',
        noHp: '0812-0000-0000',
        alamat: 'Lingkungan RT 03 RW 012',
        status: 'Ketua RT Aktif',
        tag: 'Ketua RT',
        profilePhotoPath: null,
      );
    }

    return _AccountProfile(
      idUser: user.idUser,
      nama: user.namaUser,
      role: 'warga',
      email: '${user.idUser.toLowerCase()}@gmail.com',
      password: 'warga123',
      nomorRumah: '-',
      rt: '03',
      rw: '012',
      noHp: '-',
      alamat: 'RT 03 RW 012',
      status: 'Warga Aktif',
      tag: 'Warga Tetap',
      profilePhotoPath: null,
    );
  }

  _AccountProfile _findProfileForLogin(
    List<_AccountProfile> profiles,
    ChatLoginUser user,
  ) {
    final exactIndex = profiles.indexWhere(
      (item) => item.idUser == user.idUser,
    );

    if (exactIndex != -1) {
      return profiles[exactIndex];
    }

    final isKetua =
        user.role.toLowerCase() == 'ketua' ||
        user.idUser.toLowerCase() == 'ketua';

    if (isKetua) {
      final ketuaIndex = profiles.indexWhere((item) => item.isKetua);

      if (ketuaIndex != -1) {
        return profiles[ketuaIndex];
      }
    }

    return _profileFromLoginUser(user);
  }

  Future<void> _updateCurrentProfile(_AccountProfile updatedProfile) async {
    final updatedProfiles = List<_AccountProfile>.from(_profiles);
    final index = updatedProfiles.indexWhere((item) {
      return item.idUser == updatedProfile.idUser;
    });

    if (index == -1) {
      updatedProfiles.add(updatedProfile);
    } else {
      updatedProfiles[index] = updatedProfile;
    }

    setState(() {
      _profiles = updatedProfiles;
      _currentProfile = updatedProfile;
    });

    await _saveProfiles(updatedProfiles);

    _showMessage('Data akun berhasil diperbarui.', backgroundColor: green);
  }

  Future<void> _sendHelpRequest(_HelpRequest request) async {
    final profile = _currentProfile;

    if (profile == null) {
      _showMessage('Data akun belum tersedia.');
      return;
    }

    if (profile.isKetua) {
      _showMessage(
        'Akun Ketua RT dapat membaca pesan bantuan dari warga.',
        backgroundColor: blue,
      );
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final createdAt = DateTime.now();
    final chatKey = _chatStorageKey(profile.idUser, 'ketua');
    final rawChat = prefs.getString(chatKey);

    List<dynamic> messages = [];

    if (rawChat != null && rawChat.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(rawChat);

        if (decoded is List) {
          messages = decoded;
        }
      } catch (_) {
        messages = [];
      }
    }

    final messageText =
        'Pusat Bantuan\n'
        'Topik: ${request.topic}\n'
        'Nama: ${profile.nama}\n'
        'Gmail: ${profile.email}\n'
        'No. HP: ${profile.noHp}\n\n'
        '${request.message}';

    final message = {
      'id': 'help_${createdAt.microsecondsSinceEpoch}',
      'senderId': profile.idUser,
      'senderName': profile.nama,
      'receiverId': 'ketua',
      'receiverName': 'Ketua RT',
      'message': messageText,
      'text': messageText,
      'content': messageText,
      'type': 'help_center',
      'source': 'pusat_bantuan',
      'createdAt': createdAt.toIso8601String(),
      'isRead': false,
    };

    messages.add(message);

    await prefs.setString(chatKey, jsonEncode(messages));
    await _saveHelpHistory(prefs, message);

    if (!mounted) return;

    _showMessage(
      'Pesan bantuan berhasil dikirim ke Ketua RT.',
      backgroundColor: green,
    );
  }

  Future<void> _saveHelpHistory(
    SharedPreferences prefs,
    Map<String, dynamic> message,
  ) async {
    final rawHistory = prefs.getString(_helpHistoryKey);
    List<dynamic> history = [];

    if (rawHistory != null && rawHistory.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(rawHistory);

        if (decoded is List) {
          history = decoded;
        }
      } catch (_) {
        history = [];
      }
    }

    history.add(message);
    await prefs.setString(_helpHistoryKey, jsonEncode(history));
  }

  String _chatStorageKey(String firstId, String secondId) {
    final ids = [firstId, secondId]..sort();
    return 'chat_thread_v2_${ids[0]}_${ids[1]}';
  }

  void _showMessage(String message, {Color backgroundColor = primaryRed}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(
            fontFamily: PengaturanPage.appFont,
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: backgroundColor,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _openBerandaPage() {
    Navigator.popUntil(context, (route) => route.isFirst);
  }

  void _openIuranPage() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const IuranPage()),
    );
  }

  void _openPengaturanPage() {
    setState(() {});
  }

  void _logoutToLogin() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (route) => false,
    );
  }

  Future<void> _openProfileDetail() async {
    final profile = _currentProfile;

    if (profile == null) {
      _showMessage('Data akun belum tersedia.');
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return _ProfileDetailSheet(profile: profile);
      },
    );
  }

  Future<void> _openEditProfileSheet() async {
    final profile = _currentProfile;

    if (profile == null) {
      _showMessage('Data akun belum tersedia.');
      return;
    }

    final result = await showModalBottomSheet<_AccountProfile>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return _EditProfileSheet(profile: profile);
      },
    );

    if (result == null) return;

    await _updateCurrentProfile(result);
  }

  Future<void> _openHelpCenter() async {
    final profile = _currentProfile;

    if (profile == null) {
      _showMessage('Data akun belum tersedia.');
      return;
    }

    final result = await showModalBottomSheet<_HelpRequest>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return _HelpCenterSheet(profile: profile);
      },
    );

    if (result == null) return;

    await _sendHelpRequest(result);
  }

  Future<void> _showAboutApp() async {
    await showDialog<void>(
      context: context,
      builder: (_) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          contentPadding: const EdgeInsets.fromLTRB(22, 24, 22, 18),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: const BoxDecoration(
                  color: primaryRed,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.home_work_rounded,
                  color: Colors.white,
                  size: 32,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Aplikasi RT',
                style: TextStyle(
                  fontFamily: PengaturanPage.appFont,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: textDark,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Versi 1.0.0\nAplikasi untuk membantu layanan warga, iuran, surat, informasi, data RT, profil akun, dan pusat bantuan.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: PengaturanPage.appFont,
                  fontSize: 12,
                  height: 1.45,
                  color: textGrey,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 42,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryRed,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'Oke',
                    style: TextStyle(
                      fontFamily: PengaturanPage.appFont,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Color _tagColor(String tag) {
    final value = tag.toLowerCase();

    if (value.contains('ketua')) return orange;
    if (value.contains('pendatang')) return blue;

    return green;
  }

  List<BoxShadow> _softShadow() {
    return [
      BoxShadow(
        color: Colors.black.withOpacity(0.08),
        blurRadius: 14,
        offset: const Offset(0, 4),
      ),
    ];
  }

  TextStyle _textStyle({
    required double size,
    required FontWeight weight,
    required Color color,
    double height = 1.2,
  }) {
    return TextStyle(
      fontFamily: PengaturanPage.appFont,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = _currentProfile;

    return Theme(
      data: Theme.of(context).copyWith(
        textTheme: Theme.of(
          context,
        ).textTheme.apply(fontFamily: PengaturanPage.appFont),
      ),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: primaryRed,
          statusBarIconBrightness: Brightness.light,
          systemNavigationBarColor: Colors.white,
          systemNavigationBarIconBrightness: Brightness.dark,
        ),
        child: Scaffold(
          backgroundColor: backgroundGrey,
          body: SafeArea(
            top: false,
            bottom: false,
            child: Stack(
              children: [
                Column(
                  children: [
                    _header(),
                    Expanded(
                      child:
                          _isLoading
                              ? const Center(
                                child: CircularProgressIndicator(
                                  color: primaryRed,
                                ),
                              )
                              : SingleChildScrollView(
                                physics: const BouncingScrollPhysics(),
                                padding: EdgeInsets.fromLTRB(
                                  18,
                                  18,
                                  18,
                                  100 +
                                      MediaQuery.of(context).viewPadding.bottom,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _profileCard(profile),
                                    const SizedBox(height: 18),
                                    _sectionTitle('Akun'),
                                    const SizedBox(height: 10),
                                    _settingCard(
                                      icon: Icons.person_outline_rounded,
                                      iconColor: primaryRed,
                                      title:
                                          profile?.isKetua == true
                                              ? 'Profil Ketua RT'
                                              : 'Profil Warga',
                                      subtitle:
                                          'Lihat data nama, foto, Gmail, nomor rumah, RT, RW, dan identitas akun',
                                      onTap: _openProfileDetail,
                                    ),
                                    const SizedBox(height: 10),
                                    _settingCard(
                                      icon: Icons.edit_note_rounded,
                                      iconColor: blue,
                                      title: 'Edit Data Akun',
                                      subtitle:
                                          'Ubah foto profil, nama, Gmail, password, nomor HP, dan alamat akun',
                                      onTap: _openEditProfileSheet,
                                    ),
                                    const SizedBox(height: 18),
                                    _sectionTitle('Bantuan'),
                                    const SizedBox(height: 10),
                                    _settingCard(
                                      icon: Icons.help_outline_rounded,
                                      iconColor: green,
                                      title: 'Pusat Bantuan',
                                      subtitle:
                                          _isKetuaLogin
                                              ? 'Lihat panduan penggunaan aplikasi'
                                              : 'Kirim pertanyaan atau kendala aplikasi langsung ke Ketua RT',
                                      onTap: _openHelpCenter,
                                    ),
                                    const SizedBox(height: 10),
                                    _settingCard(
                                      icon: Icons.info_outline_rounded,
                                      iconColor: blue,
                                      title: 'Tentang Aplikasi',
                                      subtitle:
                                          'Versi aplikasi dan informasi pengembang',
                                      onTap: _showAboutApp,
                                    ),
                                    const SizedBox(height: 18),
                                    _logoutButton(),
                                  ],
                                ),
                              ),
                    ),
                  ],
                ),
                Align(alignment: Alignment.bottomCenter, child: _bottomNav()),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() {
    final topPadding = MediaQuery.of(context).viewPadding.top;

    return Container(
      width: double.infinity,
      height: topPadding + 58,
      color: primaryRed,
      padding: EdgeInsets.fromLTRB(18, topPadding, 18, 0),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: InkWell(
              onTap: () => Navigator.maybePop(context),
              borderRadius: BorderRadius.circular(24),
              child: const SizedBox(
                width: 42,
                height: 42,
                child: Icon(
                  Icons.arrow_back_rounded,
                  color: Colors.white,
                  size: 23,
                ),
              ),
            ),
          ),
          Text(
            'Pengaturan',
            style: _textStyle(
              size: 17,
              weight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _profileCard(_AccountProfile? profile) {
    final safeProfile = profile ?? _defaultProfiles()[1];
    final tagColor = _tagColor(safeProfile.tag);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: _softShadow(),
      ),
      child: Row(
        children: [
          _ProfileAvatar(
            size: 64,
            photoPath: safeProfile.profilePhotoPath,
            isKetua: safeProfile.isKetua,
            backgroundColor: primaryRed,
            iconColor: Colors.white,
            iconSize: 35,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  safeProfile.nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _textStyle(
                    size: 14,
                    weight: FontWeight.w600,
                    color: textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  safeProfile.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _textStyle(
                    size: 11,
                    weight: FontWeight.w500,
                    color: textGrey,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  safeProfile.numberText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _textStyle(
                    size: 11,
                    weight: FontWeight.w500,
                    color: textGrey,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: tagColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    safeProfile.status,
                    style: _textStyle(
                      size: 10,
                      weight: FontWeight.w600,
                      color: tagColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: _textStyle(size: 13, weight: FontWeight.w600, color: textDark),
    );
  }

  Widget _settingCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: _softShadow(),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _textStyle(
                      size: 12.5,
                      weight: FontWeight.w600,
                      color: textDark,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: _textStyle(
                      size: 10.5,
                      weight: FontWeight.w500,
                      color: textGrey,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right_rounded, color: textGrey, size: 24),
          ],
        ),
      ),
    );
  }

  Widget _logoutButton() {
    return InkWell(
      onTap: _logoutToLogin,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        height: 46,
        decoration: BoxDecoration(
          color: primaryRed.withOpacity(0.10),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.logout_rounded, color: primaryRed, size: 20),
              const SizedBox(width: 8),
              Text(
                'Keluar Akun',
                style: _textStyle(
                  size: 12.5,
                  weight: FontWeight.w600,
                  color: primaryRed,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bottomNav() {
    final bottom = MediaQuery.of(context).viewPadding.bottom;

    return Container(
      height: 62 + bottom,
      padding: EdgeInsets.only(bottom: bottom > 0 ? bottom : 2),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.16),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Row(
          children: [
            Expanded(
              child: _NavItem(
                icon: Icons.house_rounded,
                label: 'Beranda',
                active: false,
                onTap: _openBerandaPage,
              ),
            ),
            Expanded(
              child: _NavItem(
                icon: Icons.handshake_rounded,
                label: 'Iuran',
                active: false,
                onTap: _openIuranPage,
              ),
            ),
            Expanded(
              child: _NavItem(
                icon: Icons.person_rounded,
                label: 'Pengaturan',
                active: true,
                onTap: _openPengaturanPage,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AccountProfile {
  static const Object _noValue = Object();

  final String idUser;
  final String nama;
  final String role;
  final String email;
  final String password;
  final String nomorRumah;
  final String rt;
  final String rw;
  final String noHp;
  final String alamat;
  final String status;
  final String tag;
  final String? profilePhotoPath;

  const _AccountProfile({
    required this.idUser,
    required this.nama,
    required this.role,
    required this.email,
    required this.password,
    required this.nomorRumah,
    required this.rt,
    required this.rw,
    required this.noHp,
    required this.alamat,
    required this.status,
    required this.tag,
    required this.profilePhotoPath,
  });

  bool get isKetua {
    return role.toLowerCase() == 'ketua' || idUser.toLowerCase() == 'ketua';
  }

  String get numberText {
    if (isKetua) {
      return 'Ketua RT $rt RW $rw';
    }

    return 'Nomor: $nomorRumah RT:$rt RW:$rw';
  }

  String get maskedPassword {
    if (password.isEmpty) return '-';
    return List.filled(password.length < 6 ? 6 : password.length, '•').join();
  }

  _AccountProfile copyWith({
    String? idUser,
    String? nama,
    String? role,
    String? email,
    String? password,
    String? nomorRumah,
    String? rt,
    String? rw,
    String? noHp,
    String? alamat,
    String? status,
    String? tag,
    Object? profilePhotoPath = _noValue,
  }) {
    return _AccountProfile(
      idUser: idUser ?? this.idUser,
      nama: nama ?? this.nama,
      role: role ?? this.role,
      email: email ?? this.email,
      password: password ?? this.password,
      nomorRumah: nomorRumah ?? this.nomorRumah,
      rt: rt ?? this.rt,
      rw: rw ?? this.rw,
      noHp: noHp ?? this.noHp,
      alamat: alamat ?? this.alamat,
      status: status ?? this.status,
      tag: tag ?? this.tag,
      profilePhotoPath:
          profilePhotoPath == _noValue
              ? this.profilePhotoPath
              : profilePhotoPath as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'idUser': idUser,
      'id': idUser,
      'nama': nama,
      'name': nama,
      'role': role,
      'email': email,
      'gmail': email,
      'password': password,
      'nomorRumah': nomorRumah,
      'number': nomorRumah,
      'rt': rt,
      'rw': rw,
      'noHp': noHp,
      'phone': noHp,
      'phoneNumber': noHp,
      'alamat': alamat,
      'address': alamat,
      'status': status,
      'tag': tag,
      'profilePhotoPath': profilePhotoPath,
      'fotoProfil': profilePhotoPath,
      'photoPath': profilePhotoPath,
    };
  }

  factory _AccountProfile.fromJson(Map<String, dynamic> json) {
    final idUser = _value(json, 'idUser') ?? _value(json, 'id') ?? 'warga_a';
    final roleRaw = _value(json, 'role') ?? 'warga';
    final role =
        roleRaw.toLowerCase() == 'ketua' || idUser.toLowerCase() == 'ketua'
            ? 'ketua'
            : 'warga';

    final nama = _value(json, 'nama') ?? _value(json, 'name') ?? 'Warga';
    final email =
        _value(json, 'email') ??
        _value(json, 'gmail') ??
        '${idUser.toLowerCase()}@gmail.com';
    final password = _value(json, 'password') ?? 'warga123';
    final nomorRumah =
        _value(json, 'nomorRumah') ?? _value(json, 'number') ?? '-';
    final rt = _value(json, 'rt') ?? '03';
    final rw = _value(json, 'rw') ?? '012';
    final noHp =
        _value(json, 'noHp') ??
        _value(json, 'phone') ??
        _value(json, 'phoneNumber') ??
        '-';
    final alamat =
        _value(json, 'alamat') ??
        _value(json, 'address') ??
        (role == 'ketua'
            ? 'Lingkungan RT $rt RW $rw'
            : 'Rumah No. $nomorRumah RT $rt RW $rw');

    final status =
        _value(json, 'status') ??
        (role == 'ketua' ? 'Ketua RT Aktif' : 'Warga Aktif');
    final tag =
        _value(json, 'tag') ?? (role == 'ketua' ? 'Ketua RT' : 'Warga Tetap');

    final profilePhotoPath =
        _value(json, 'profilePhotoPath') ??
        _value(json, 'fotoProfil') ??
        _value(json, 'photoPath');

    return _AccountProfile(
      idUser: idUser,
      nama: nama,
      role: role,
      email: email,
      password: password,
      nomorRumah: nomorRumah,
      rt: rt,
      rw: rw,
      noHp: noHp,
      alamat: alamat,
      status: status,
      tag: tag,
      profilePhotoPath: profilePhotoPath,
    );
  }

  static String? _value(Map<String, dynamic> json, String key) {
    final value = json[key];

    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }

    return null;
  }
}

class _HelpRequest {
  final String topic;
  final String message;

  const _HelpRequest({required this.topic, required this.message});
}

class _ProfileAvatar extends StatelessWidget {
  final double size;
  final String? photoPath;
  final bool isKetua;
  final Color backgroundColor;
  final Color iconColor;
  final double iconSize;

  const _ProfileAvatar({
    required this.size,
    required this.photoPath,
    required this.isKetua,
    required this.backgroundColor,
    required this.iconColor,
    required this.iconSize,
  });

  bool get _hasPhoto {
    final path = photoPath;

    if (path == null || path.trim().isEmpty) return false;

    return File(path).existsSync();
  }

  @override
  Widget build(BuildContext context) {
    if (_hasPhoto) {
      return ClipOval(
        child: Image.file(
          File(photoPath!),
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return _defaultAvatar();
          },
        ),
      );
    }

    return _defaultAvatar();
  }

  Widget _defaultAvatar() {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: backgroundColor, shape: BoxShape.circle),
      child: Icon(
        isKetua ? Icons.admin_panel_settings_rounded : Icons.person_rounded,
        color: iconColor,
        size: iconSize,
      ),
    );
  }
}

class _ProfileDetailSheet extends StatelessWidget {
  final _AccountProfile profile;

  const _ProfileDetailSheet({required this.profile});

  static const Color primaryRed = _PengaturanPageState.primaryRed;
  static const Color backgroundGrey = _PengaturanPageState.backgroundGrey;
  static const Color textDark = _PengaturanPageState.textDark;
  static const Color textGrey = _PengaturanPageState.textGrey;

  TextStyle _style({
    required double size,
    required FontWeight weight,
    required Color color,
    double height = 1.2,
  }) {
    return TextStyle(
      fontFamily: PengaturanPage.appFont,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.86,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _handleBar(),
              const SizedBox(height: 20),
              Row(
                children: [
                  _ProfileAvatar(
                    size: 54,
                    photoPath: profile.profilePhotoPath,
                    isKetua: profile.isKetua,
                    backgroundColor: primaryRed.withOpacity(0.12),
                    iconColor: primaryRed,
                    iconSize: 29,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          profile.isKetua ? 'Profil Ketua RT' : 'Profil Warga',
                          style: _style(
                            size: 16,
                            weight: FontWeight.w600,
                            color: textDark,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Data akun yang sedang digunakan.',
                          style: _style(
                            size: 11.3,
                            weight: FontWeight.w400,
                            color: textGrey,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _detailRow(
                'Foto Profil',
                profile.profilePhotoPath?.trim().isNotEmpty == true
                    ? 'Sudah dipasang'
                    : 'Belum dipasang',
              ),
              _detailRow('ID Akun', profile.idUser),
              _detailRow('Nama', profile.nama),
              _detailRow('Gmail', profile.email),
              _detailRow('Password', profile.maskedPassword),
              _detailRow('Role', profile.isKetua ? 'Ketua RT' : 'Warga'),
              _detailRow('Nomor Rumah', profile.nomorRumah),
              _detailRow('RT', profile.rt),
              _detailRow('RW', profile.rw),
              _detailRow('No. HP', profile.noHp),
              _detailRow('Alamat', profile.alamat),
              _detailRow('Status', profile.status),
              _detailRow('Tag', profile.tag),
            ],
          ),
        ),
      ),
    );
  }

  Widget _handleBar() {
    return Center(
      child: Container(
        width: 42,
        height: 5,
        decoration: BoxDecoration(
          color: const Color(0xFFD1D5DB),
          borderRadius: BorderRadius.circular(99),
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
      decoration: BoxDecoration(
        color: backgroundGrey,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: _style(size: 10.5, weight: FontWeight.w500, color: textGrey),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: _style(
              size: 12.3,
              weight: FontWeight.w500,
              color: textDark,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _EditProfileSheet extends StatefulWidget {
  final _AccountProfile profile;

  const _EditProfileSheet({required this.profile});

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  late final TextEditingController _namaController;
  late final TextEditingController _emailController;
  late final TextEditingController _passwordController;
  late final TextEditingController _nomorRumahController;
  late final TextEditingController _rtController;
  late final TextEditingController _rwController;
  late final TextEditingController _noHpController;
  late final TextEditingController _alamatController;

  final ImagePicker _imagePicker = ImagePicker();

  bool _obscurePassword = true;
  bool _isPickingImage = false;

  String? _profilePhotoPath;

  static const Color primaryRed = _PengaturanPageState.primaryRed;
  static const Color textDark = _PengaturanPageState.textDark;
  static const Color textGrey = _PengaturanPageState.textGrey;
  static const Color backgroundGrey = _PengaturanPageState.backgroundGrey;
  static const Color green = _PengaturanPageState.green;

  @override
  void initState() {
    super.initState();

    _profilePhotoPath = widget.profile.profilePhotoPath;
    _namaController = TextEditingController(text: widget.profile.nama);
    _emailController = TextEditingController(text: widget.profile.email);
    _passwordController = TextEditingController(text: widget.profile.password);
    _nomorRumahController = TextEditingController(
      text: widget.profile.nomorRumah,
    );
    _rtController = TextEditingController(text: widget.profile.rt);
    _rwController = TextEditingController(text: widget.profile.rw);
    _noHpController = TextEditingController(text: widget.profile.noHp);
    _alamatController = TextEditingController(text: widget.profile.alamat);
  }

  @override
  void dispose() {
    _namaController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _nomorRumahController.dispose();
    _rtController.dispose();
    _rwController.dispose();
    _noHpController.dispose();
    _alamatController.dispose();
    super.dispose();
  }

  TextStyle _style({
    required double size,
    required FontWeight weight,
    required Color color,
    double height = 1.2,
  }) {
    return TextStyle(
      fontFamily: PengaturanPage.appFont,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
    );
  }

  bool _isValidEmail(String value) {
    final email = value.trim();
    return email.contains('@') && email.contains('.') && email.length >= 6;
  }

  Future<String> _copyImageToAppFolder(XFile pickedFile) async {
    final appDir = await getApplicationDocumentsDirectory();
    final profileDir = Directory('${appDir.path}/profile_photos');

    if (!await profileDir.exists()) {
      await profileDir.create(recursive: true);
    }

    final originalPath = pickedFile.path;
    final extension =
        originalPath.contains('.')
            ? originalPath.substring(originalPath.lastIndexOf('.'))
            : '.jpg';

    final fileName =
        '${widget.profile.idUser}_${DateTime.now().microsecondsSinceEpoch}$extension';

    final savedPath = '${profileDir.path}/$fileName';
    final savedFile = await File(originalPath).copy(savedPath);

    return savedFile.path;
  }

  Future<void> _pickImage(ImageSource source) async {
    if (_isPickingImage) return;

    setState(() {
      _isPickingImage = true;
    });

    try {
      final pickedFile = await _imagePicker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1200,
        maxHeight: 1200,
      );

      if (pickedFile == null) {
        if (!mounted) return;

        setState(() {
          _isPickingImage = false;
        });

        return;
      }

      final savedPath = await _copyImageToAppFolder(pickedFile);

      if (!mounted) return;

      setState(() {
        _profilePhotoPath = savedPath;
        _isPickingImage = false;
      });

      _showSheetMessage(
        source == ImageSource.camera
            ? 'Foto profil dari kamera berhasil dipilih.'
            : 'Foto profil dari galeri berhasil dipilih.',
        backgroundColor: green,
      );
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _isPickingImage = false;
      });

      _showSheetMessage(
        source == ImageSource.camera
            ? 'Kamera tidak dapat dibuka.'
            : 'Galeri tidak dapat dibuka.',
      );
    }
  }

  void _removeProfilePhoto() {
    setState(() {
      _profilePhotoPath = null;
    });

    _showSheetMessage('Foto profil berhasil dihapus.', backgroundColor: green);
  }

  void _submit() {
    final nama = _namaController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final nomorRumah = _nomorRumahController.text.trim();
    final rt = _rtController.text.trim();
    final rw = _rwController.text.trim();
    final noHp = _noHpController.text.trim();
    final alamat = _alamatController.text.trim();

    if (nama.isEmpty ||
        email.isEmpty ||
        password.isEmpty ||
        nomorRumah.isEmpty ||
        rt.isEmpty ||
        rw.isEmpty ||
        noHp.isEmpty ||
        alamat.isEmpty) {
      _showSheetMessage('Semua data akun wajib diisi.');
      return;
    }

    if (!_isValidEmail(email)) {
      _showSheetMessage('Format Gmail belum benar.');
      return;
    }

    if (password.length < 4) {
      _showSheetMessage('Password minimal 4 karakter.');
      return;
    }

    final updated = widget.profile.copyWith(
      nama: nama,
      email: email,
      password: password,
      nomorRumah: widget.profile.isKetua ? '-' : nomorRumah,
      rt: rt,
      rw: rw,
      noHp: noHp,
      alamat: alamat,
      status: widget.profile.isKetua ? 'Ketua RT Aktif' : 'Warga Aktif',
      tag: widget.profile.isKetua ? 'Ketua RT' : widget.profile.tag,
      profilePhotoPath: _profilePhotoPath,
    );

    Navigator.pop(context, updated);
  }

  void _showSheetMessage(String message, {Color backgroundColor = primaryRed}) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontFamily: PengaturanPage.appFont),
        ),
        backgroundColor: backgroundColor,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  InputDecoration _inputDecoration({String? hintText, Widget? suffixIcon}) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: _style(size: 11.5, weight: FontWeight.w500, color: textGrey),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: backgroundGrey,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: primaryRed.withOpacity(0.35)),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    );
  }

  Widget _inputLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Text(
        label,
        style: _style(size: 11.5, weight: FontWeight.w500, color: textDark),
      ),
    );
  }

  Widget _inputField({
    required String label,
    required TextEditingController controller,
    TextInputType keyboardType = TextInputType.text,
    bool enabled = true,
    bool obscureText = false,
    Widget? suffixIcon,
    List<TextInputFormatter>? inputFormatters,
    int maxLines = 1,
  }) {
    final isMultiline = maxLines > 1 && !obscureText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _inputLabel(label),
        TextField(
          controller: controller,
          enabled: enabled,
          keyboardType: isMultiline ? TextInputType.multiline : keyboardType,
          obscureText: obscureText,
          inputFormatters: inputFormatters,
          maxLines: obscureText ? 1 : maxLines,
          textInputAction:
              isMultiline ? TextInputAction.newline : TextInputAction.next,
          decoration: _inputDecoration(suffixIcon: suffixIcon),
          style: _style(
            size: 12.3,
            weight: FontWeight.w500,
            color: enabled ? textDark : textGrey,
          ),
        ),
        const SizedBox(height: 14),
      ],
    );
  }

  Widget _photoEditor() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: backgroundGrey,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          _ProfileAvatar(
            size: 88,
            photoPath: _profilePhotoPath,
            isKetua: widget.profile.isKetua,
            backgroundColor: primaryRed,
            iconColor: Colors.white,
            iconSize: 44,
          ),
          const SizedBox(height: 10),
          Text(
            'Foto Profil',
            style: _style(size: 12.5, weight: FontWeight.w600, color: textDark),
          ),
          const SizedBox(height: 4),
          Text(
            'Pilih foto dari galeri atau ambil langsung dari kamera.',
            textAlign: TextAlign.center,
            style: _style(
              size: 10.8,
              weight: FontWeight.w500,
              color: textGrey,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              Expanded(
                child: _photoButton(
                  icon: Icons.photo_library_rounded,
                  label: 'Galeri',
                  onTap:
                      _isPickingImage
                          ? null
                          : () => _pickImage(ImageSource.gallery),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: _photoButton(
                  icon: Icons.photo_camera_rounded,
                  label: 'Kamera',
                  onTap:
                      _isPickingImage
                          ? null
                          : () => _pickImage(ImageSource.camera),
                ),
              ),
            ],
          ),
          if (_profilePhotoPath != null &&
              _profilePhotoPath!.trim().isNotEmpty) ...[
            const SizedBox(height: 9),
            SizedBox(
              width: double.infinity,
              height: 40,
              child: OutlinedButton.icon(
                onPressed: _isPickingImage ? null : _removeProfilePhoto,
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                label: const Text(
                  'Hapus Foto',
                  style: TextStyle(
                    fontFamily: PengaturanPage.appFont,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: primaryRed,
                  side: BorderSide(color: primaryRed.withOpacity(0.25)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
          if (_isPickingImage) ...[
            const SizedBox(height: 12),
            const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                color: primaryRed,
                strokeWidth: 2,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _photoButton({
    required IconData icon,
    required String label,
    required VoidCallback? onTap,
  }) {
    return SizedBox(
      height: 42,
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 18),
        label: Text(
          label,
          style: const TextStyle(
            fontFamily: PengaturanPage.appFont,
            fontWeight: FontWeight.w600,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: primaryRed,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        width: double.infinity,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.90,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _handleBar(),
                const SizedBox(height: 20),
                Text(
                  'Edit Data Akun',
                  style: _style(
                    size: 16.5,
                    weight: FontWeight.w600,
                    color: textDark,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Perubahan data akan disimpan sesuai akun yang sedang login.',
                  style: _style(
                    size: 11.5,
                    weight: FontWeight.w500,
                    color: textGrey,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 18),
                _photoEditor(),
                const SizedBox(height: 18),
                _inputField(label: 'Nama', controller: _namaController),
                _inputField(
                  label: 'Gmail',
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                ),
                _inputField(
                  label: 'Password',
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  suffixIcon: IconButton(
                    onPressed: () {
                      setState(() {
                        _obscurePassword = !_obscurePassword;
                      });
                    },
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off_rounded
                          : Icons.visibility_rounded,
                      color: textGrey,
                    ),
                  ),
                ),
                _inputField(
                  label: 'Nomor Rumah',
                  controller: _nomorRumahController,
                  enabled: !widget.profile.isKetua,
                ),
                Row(
                  children: [
                    Expanded(
                      child: _inputField(
                        label: 'RT',
                        controller: _rtController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _inputField(
                        label: 'RW',
                        controller: _rwController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                      ),
                    ),
                  ],
                ),
                _inputField(
                  label: 'No. HP',
                  controller: _noHpController,
                  keyboardType: TextInputType.phone,
                ),
                _inputField(
                  label: 'Alamat',
                  controller: _alamatController,
                  maxLines: 3,
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: _isPickingImage ? null : _submit,
                    icon: const Icon(Icons.save_rounded),
                    label: const Text(
                      'Simpan Perubahan',
                      style: TextStyle(
                        fontFamily: PengaturanPage.appFont,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryRed,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: primaryRed.withOpacity(0.45),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _handleBar() {
    return Center(
      child: Container(
        width: 42,
        height: 5,
        decoration: BoxDecoration(
          color: const Color(0xFFD1D5DB),
          borderRadius: BorderRadius.circular(99),
        ),
      ),
    );
  }
}

class _HelpCenterSheet extends StatefulWidget {
  final _AccountProfile profile;

  const _HelpCenterSheet({required this.profile});

  @override
  State<_HelpCenterSheet> createState() => _HelpCenterSheetState();
}

class _HelpCenterSheetState extends State<_HelpCenterSheet> {
  final TextEditingController _messageController = TextEditingController();

  String _selectedTopic = 'Kendala Akun';

  final List<String> _topics = const [
    'Kendala Akun',
    'Kendala Iuran',
    'Kendala Surat',
    'Kendala Informasi',
    'Kendala Data Warga',
    'Lainnya',
  ];

  static const Color primaryRed = _PengaturanPageState.primaryRed;
  static const Color backgroundGrey = _PengaturanPageState.backgroundGrey;
  static const Color textDark = _PengaturanPageState.textDark;
  static const Color textGrey = _PengaturanPageState.textGrey;

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  TextStyle _style({
    required double size,
    required FontWeight weight,
    required Color color,
    double height = 1.2,
  }) {
    return TextStyle(
      fontFamily: PengaturanPage.appFont,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
    );
  }

  void _submit() {
    final message = _messageController.text.trim();

    if (message.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Isi pesan bantuan terlebih dahulu.',
            style: TextStyle(fontFamily: PengaturanPage.appFont),
          ),
          backgroundColor: primaryRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    Navigator.pop(
      context,
      _HelpRequest(topic: _selectedTopic, message: message),
    );
  }

  InputDecoration _inputDecoration({String? hintText}) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: _style(size: 11.5, weight: FontWeight.w500, color: textGrey),
      filled: true,
      fillColor: const Color(0xFFF9FAFB),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: primaryRed.withOpacity(0.35)),
      ),
    );
  }

  Widget _guideItem(IconData icon, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: primaryRed, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: _style(
                size: 11.5,
                weight: FontWeight.w500,
                color: textGrey,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _handleBar() {
    return Center(
      child: Container(
        width: 42,
        height: 5,
        decoration: BoxDecoration(
          color: const Color(0xFFD1D5DB),
          borderRadius: BorderRadius.circular(99),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        width: double.infinity,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.90,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _handleBar(),
                const SizedBox(height: 20),
                Text(
                  'Pusat Bantuan',
                  style: _style(
                    size: 17,
                    weight: FontWeight.w600,
                    color: textDark,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  widget.profile.isKetua
                      ? 'Gunakan halaman chat atau data warga untuk membaca pesan bantuan dari warga. Panduan singkat aplikasi tersedia di bawah ini.'
                      : 'Tulis kendala atau pertanyaan Anda. Pesan akan dikirim ke Ketua RT melalui chat warga.',
                  style: _style(
                    size: 11.5,
                    weight: FontWeight.w500,
                    color: textGrey,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: backgroundGrey,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Panduan Singkat',
                        style: _style(
                          size: 12.5,
                          weight: FontWeight.w600,
                          color: textDark,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _guideItem(
                        Icons.person_rounded,
                        'Profil digunakan untuk melihat identitas akun yang sedang login.',
                      ),
                      _guideItem(
                        Icons.edit_note_rounded,
                        'Edit Data Akun digunakan untuk mengubah foto, nama, Gmail, password, nomor HP, dan alamat.',
                      ),
                      _guideItem(
                        Icons.chat_rounded,
                        'Pesan bantuan warga akan masuk ke chat Ketua RT.',
                      ),
                    ],
                  ),
                ),
                if (!widget.profile.isKetua) ...[
                  const SizedBox(height: 18),
                  Text(
                    'Topik Bantuan',
                    style: _style(
                      size: 11.5,
                      weight: FontWeight.w600,
                      color: textDark,
                    ),
                  ),
                  const SizedBox(height: 7),
                  DropdownButtonFormField<String>(
                    value: _selectedTopic,
                    items:
                        _topics.map((topic) {
                          return DropdownMenuItem<String>(
                            value: topic,
                            child: Text(topic),
                          );
                        }).toList(),
                    onChanged: (value) {
                      if (value == null) return;

                      setState(() {
                        _selectedTopic = value;
                      });
                    },
                    decoration: _inputDecoration(),
                    style: _style(
                      size: 12.5,
                      weight: FontWeight.w600,
                      color: textDark,
                    ),
                    dropdownColor: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Pesan Bantuan',
                    style: _style(
                      size: 11.5,
                      weight: FontWeight.w600,
                      color: textDark,
                    ),
                  ),
                  const SizedBox(height: 7),
                  TextField(
                    controller: _messageController,
                    keyboardType: TextInputType.multiline,
                    minLines: 4,
                    maxLines: 6,
                    textInputAction: TextInputAction.newline,
                    decoration: _inputDecoration(
                      hintText:
                          'Contoh: Saya tidak bisa melihat data iuran bulan ini.',
                    ),
                    style: _style(
                      size: 12.5,
                      weight: FontWeight.w600,
                      color: textDark,
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: _submit,
                      icon: const Icon(Icons.send_rounded),
                      label: const Text(
                        'Kirim ke Ketua RT',
                        style: TextStyle(
                          fontFamily: PengaturanPage.appFont,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryRed,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback? onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.active,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final small = MediaQuery.of(context).size.width < 380;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            color:
                active
                    ? _PengaturanPageState.primaryRed
                    : const Color(0xFF9E9E9E),
            size: small ? 20 : 22,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: PengaturanPage.appFont,
              color:
                  active
                      ? _PengaturanPageState.primaryRed
                      : const Color(0xFF9E9E9E),
              fontSize: small ? 9.5 : 10.5,
              fontWeight: active ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
