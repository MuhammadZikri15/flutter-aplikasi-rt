// data_warga_page.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'detail_warga_page.dart';
import 'iuran_page.dart';
import 'pengaturan_page.dart';
import 'tambah_warga_page.dart';
import '../services/chat_services.dart';

class DataWargaPage extends StatefulWidget {
  const DataWargaPage({super.key});

  static const String appFont = 'Poppins';

  @override
  State<DataWargaPage> createState() => _DataWargaPageState();
}

class _DataWargaPageState extends State<DataWargaPage>
    with WidgetsBindingObserver {
  static const String appFont = 'Poppins';

  static const Color primaryRed = Color(0xFFEF2028);
  static const Color primaryBlue = Color(0xFF2F6BFF);
  static const Color backgroundGrey = Color(0xFFF5F6FA);
  static const Color textDark = Color(0xFF111827);
  static const Color textGrey = Color(0xFF6B7280);
  static const Color borderGrey = Color(0xFFC9C9D9);
  static const Color greenTag = Color(0xFF12C768);
  static const Color orangeTag = Color(0xFFF59E0B);

  static const String _profilesKey = 'pengaturan_profiles_v2';

  ChatLoginUser? _loginUser;
  List<Map<String, dynamic>> _profiles = [];
  Map<String, int> _unreadCounts = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadInitialData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadInitialData();
    }
  }

  Future<void> _loadInitialData() async {
    final loginUser = await ChatService.getLoginSession();
    final profiles = await _loadProfiles();

    final activeUser =
        loginUser ??
        ChatLoginUser(
          idUser: 'warga_a',
          namaUser: 'Ayu Lestari',
          role: 'warga',
        );

    final normalizedProfiles = _ensureCurrentProfile(profiles, activeUser);

    final unreadCounts = await _calculateUnreadCounts(
      user: activeUser,
      profiles: normalizedProfiles,
    );

    if (!mounted) return;

    setState(() {
      _loginUser = activeUser;
      _profiles = normalizedProfiles;
      _unreadCounts = unreadCounts;
      _isLoading = false;
    });

    await _saveProfiles(normalizedProfiles);
  }

  Future<void> _refreshUnreadCounts() async {
    final user = _loginUser;
    if (user == null) return;

    final unreadCounts = await _calculateUnreadCounts(
      user: user,
      profiles: _profiles,
    );

    if (!mounted) return;

    setState(() {
      _unreadCounts = unreadCounts;
    });
  }

  Future<Map<String, int>> _calculateUnreadCounts({
    required ChatLoginUser user,
    required List<Map<String, dynamic>> profiles,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final counts = <String, int>{};

    final visibleProfiles = _visibleProfilesFor(user, profiles);

    for (final profile in visibleProfiles) {
      final otherId =
          profile['idUser']?.toString() ?? profile['id']?.toString() ?? '';

      if (otherId.isEmpty || otherId == user.idUser) continue;

      final rawChat = prefs.getString(_chatStorageKey(user.idUser, otherId));
      final rawLastRead = prefs.getString(_lastReadKey(user.idUser, otherId));
      final lastReadAt =
          DateTime.tryParse(rawLastRead ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0);

      if (rawChat == null || rawChat.trim().isEmpty) {
        counts[otherId] = 0;
        continue;
      }

      int count = 0;

      try {
        final decoded = jsonDecode(rawChat);

        if (decoded is List) {
          for (final item in decoded) {
            if (item is! Map) continue;

            final message = _ChatMessage.fromJson(
              Map<String, dynamic>.from(item),
            );

            final isIncomingMessage =
                message.senderId == otherId &&
                message.receiverId == user.idUser;
            final isUnread = message.createdAt.isAfter(lastReadAt);

            if (isIncomingMessage && isUnread) {
              count++;
            }
          }
        }
      } catch (_) {
        count = 0;
      }

      counts[otherId] = count;
    }

    return counts;
  }

  List<Map<String, dynamic>> _visibleProfilesFor(
    ChatLoginUser user,
    List<Map<String, dynamic>> profiles,
  ) {
    final isKetua =
        user.role.toLowerCase() == 'ketua' ||
        user.idUser.toLowerCase() == 'ketua';

    if (isKetua) {
      return profiles.where((item) => !_isKetuaProfile(item)).toList();
    }

    return profiles.where((item) {
      final idUser = item['idUser']?.toString() ?? '';
      return idUser != user.idUser;
    }).toList();
  }

  String _chatStorageKey(String firstId, String secondId) {
    final ids = [firstId, secondId]..sort();
    return 'chat_thread_v2_${ids[0]}_${ids[1]}';
  }

  String _lastReadKey(String readerId, String otherId) {
    return 'chat_last_read_v2_${readerId}_$otherId';
  }

  Future<List<Map<String, dynamic>>> _loadProfiles() async {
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

      final items =
          decoded.whereType<Map>().map((item) {
            return _normalizeProfile(Map<String, dynamic>.from(item));
          }).toList();

      if (items.isEmpty) {
        return _defaultProfiles();
      }

      return items;
    } catch (_) {
      return _defaultProfiles();
    }
  }

  Future<void> _saveProfiles(List<Map<String, dynamic>> profiles) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(profiles);

    await prefs.setString(_profilesKey, encoded);
  }

  List<Map<String, dynamic>> _ensureCurrentProfile(
    List<Map<String, dynamic>> profiles,
    ChatLoginUser user,
  ) {
    final items = profiles.map((item) => _normalizeProfile(item)).toList();
    final hasKetua = items.any((item) => _isKetuaProfile(item));
    final hasWargaA = items.any((item) => item['idUser'] == 'warga_a');
    final hasWargaB = items.any((item) => item['idUser'] == 'warga_b');
    final hasCurrent = items.any((item) => item['idUser'] == user.idUser);

    if (!hasKetua) {
      items.insert(0, _defaultKetuaProfile());
    }

    if (!hasWargaA) {
      items.add(_defaultWargaAProfile());
    }

    if (!hasWargaB) {
      items.add(_defaultWargaBProfile());
    }

    if (!hasCurrent) {
      items.add(_profileFromLoginUser(user));
    }

    return items.map((item) => _normalizeProfile(item)).toList();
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
      'nomorRumah': '-',
      'rt': '03',
      'rw': '012',
      'noHp': '0812-0000-0000',
      'alamat': 'Lingkungan RT 03 RW 012',
      'address': 'Lingkungan RT 03 RW 012',
      'status': 'Ketua RT Aktif',
      'tag': 'Ketua RT',
      'profilePhotoPath': null,
      'fotoProfil': null,
      'photoPath': null,
      'wives': <String>[],
      'children': <String>[],
    };
  }

  Map<String, dynamic> _defaultWargaAProfile() {
    return {
      'idUser': 'warga_a',
      'id': 'warga_a',
      'nama': 'Ayu Lestari',
      'name': 'Ayu Lestari',
      'role': 'warga',
      'nomorRumah': '12',
      'rt': '03',
      'rw': '012',
      'noHp': '0812-1111-1111',
      'alamat': 'Rumah No. 12 RT 03 RW 012',
      'address': 'Blok A No. 12',
      'status': 'Warga Aktif',
      'tag': 'Warga Tetap',
      'profilePhotoPath': null,
      'fotoProfil': null,
      'photoPath': null,
      'wives': ['Siti Aminah'],
      'children': ['Raka', 'Nabila'],
    };
  }

  Map<String, dynamic> _defaultWargaBProfile() {
    return {
      'idUser': 'warga_b',
      'id': 'warga_b',
      'nama': 'Fahri',
      'name': 'Fahri',
      'role': 'warga',
      'nomorRumah': '13',
      'rt': '03',
      'rw': '012',
      'noHp': '0812-2222-2222',
      'alamat': 'Rumah No. 13 RT 03 RW 012',
      'address': 'Blok A No. 13',
      'status': 'Warga Aktif',
      'tag': 'Pendatang',
      'profilePhotoPath': null,
      'fotoProfil': null,
      'photoPath': null,
      'wives': ['Dewi'],
      'children': ['Aldi'],
    };
  }

  Map<String, dynamic> _profileFromLoginUser(ChatLoginUser user) {
    final idUser = user.idUser.toLowerCase();
    final role = user.role.toLowerCase();

    if (role == 'ketua' || idUser == 'ketua') {
      return _defaultKetuaProfile()
        ..['nama'] = user.namaUser
        ..['name'] = user.namaUser;
    }

    if (idUser == 'warga_b') {
      return _defaultWargaBProfile()
        ..['nama'] = user.namaUser
        ..['name'] = user.namaUser;
    }

    return _defaultWargaAProfile()
      ..['idUser'] = user.idUser
      ..['id'] = user.idUser
      ..['nama'] = user.namaUser
      ..['name'] = user.namaUser;
  }

  Map<String, dynamic> _normalizeProfile(
    Map<String, dynamic> data, {
    String? existingId,
  }) {
    final rawName = _stringValue(data, 'nama') ?? _stringValue(data, 'name');
    final name = rawName == null || rawName.trim().isEmpty ? 'Warga' : rawName;

    final rawRole = _stringValue(data, 'role') ?? 'warga';
    final role = rawRole.toLowerCase() == 'ketua' ? 'ketua' : 'warga';

    final cleanName = name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');

    final idUser =
        existingId ??
        _stringValue(data, 'idUser') ??
        _stringValue(data, 'id') ??
        'warga_${cleanName}_${DateTime.now().millisecondsSinceEpoch}';

    final nomorRumah =
        _stringValue(data, 'nomorRumah') ??
        _stringValue(data, 'number') ??
        _extractHouseNumber(_stringValue(data, 'address') ?? '') ??
        '-';

    final rt = _stringValue(data, 'rt') ?? '03';
    final rw = _stringValue(data, 'rw') ?? '012';
    final noHp =
        _stringValue(data, 'noHp') ??
        _stringValue(data, 'phone') ??
        _stringValue(data, 'phoneNumber') ??
        '-';

    final alamat =
        _stringValue(data, 'alamat') ??
        _stringValue(data, 'address') ??
        (role == 'ketua'
            ? 'Lingkungan RT $rt RW $rw'
            : 'Rumah No. $nomorRumah RT $rt RW $rw');

    final address =
        _stringValue(data, 'address') ??
        (role == 'ketua'
            ? 'Lingkungan RT $rt RW $rw'
            : 'Blok A No. $nomorRumah');

    final status =
        _stringValue(data, 'status') ??
        (role == 'ketua' ? 'Ketua RT Aktif' : 'Warga Aktif');

    final tag =
        _stringValue(data, 'tag') ??
        (role == 'ketua' ? 'Ketua RT' : 'Warga Tetap');

    final profilePhotoPath =
        _stringValue(data, 'profilePhotoPath') ??
        _stringValue(data, 'fotoProfil') ??
        _stringValue(data, 'photoPath');

    return {
      ...data,
      'idUser': idUser,
      'id': idUser,
      'nama': name,
      'name': name,
      'role': role,
      'nomorRumah': nomorRumah,
      'rt': rt,
      'rw': rw,
      'noHp': noHp,
      'alamat': alamat,
      'address': address,
      'status': status,
      'tag': tag,
      'profilePhotoPath': profilePhotoPath,
      'fotoProfil': profilePhotoPath,
      'photoPath': profilePhotoPath,
      'wives': _stringListValue(data['wives']),
      'children': _stringListValue(data['children']),
    };
  }

  String? _extractHouseNumber(String address) {
    final matches = RegExp(r'\d+').allMatches(address).toList();

    if (matches.isEmpty) return null;

    return matches.last.group(0);
  }

  String? _stringValue(Map<String, dynamic> map, String key) {
    final value = map[key];

    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }

    return null;
  }

  List<String> _stringListValue(dynamic value) {
    if (value is List) {
      return value.map((item) => item.toString()).where((item) {
        return item.trim().isNotEmpty;
      }).toList();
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

  String? _profilePhotoPath(Map<String, dynamic> data) {
    return _stringValue(data, 'profilePhotoPath') ??
        _stringValue(data, 'fotoProfil') ??
        _stringValue(data, 'photoPath');
  }

  bool get _isKetuaLogin {
    final user = _loginUser;

    if (user == null) return false;

    return user.role.toLowerCase() == 'ketua' ||
        user.idUser.toLowerCase() == 'ketua';
  }

  bool _isKetuaProfile(Map<String, dynamic> data) {
    final role = data['role']?.toString().toLowerCase() ?? '';
    final idUser = data['idUser']?.toString().toLowerCase() ?? '';

    return role == 'ketua' || idUser == 'ketua';
  }

  List<Map<String, dynamic>> get _visibleProfiles {
    final currentUser = _loginUser;

    if (currentUser == null) {
      return _profiles.where((item) => !_isKetuaProfile(item)).toList();
    }

    if (_isKetuaLogin) {
      return _profiles.where((item) => !_isKetuaProfile(item)).toList();
    }

    return _profiles.where((item) {
      final idUser = item['idUser']?.toString() ?? '';

      return idUser != currentUser.idUser;
    }).toList();
  }

  int get _totalUnread {
    return _unreadCounts.values.fold<int>(0, (sum, value) => sum + value);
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

  double _screenWidth(BuildContext context) {
    return MediaQuery.of(context).size.width;
  }

  bool _isSmall(BuildContext context) {
    return _screenWidth(context) < 380;
  }

  double _scale(BuildContext context) {
    final width = _screenWidth(context);

    if (width < 360) return 0.90;
    if (width < 390) return 0.95;
    if (width < 430) return 1.00;

    return 1.06;
  }

  double _font(BuildContext context, double size) {
    return size * _scale(context);
  }

  double _horizontalPadding(BuildContext context) {
    final width = _screenWidth(context);

    if (width < 360) return 14;
    if (width < 430) return 18;

    return 22;
  }

  TextStyle _style(
    BuildContext context, {
    required double size,
    required FontWeight weight,
    required Color color,
    double height = 1.2,
  }) {
    return TextStyle(
      fontFamily: appFont,
      fontSize: _font(context, size),
      fontWeight: weight,
      color: color,
      height: height,
    );
  }

  Color _getTagColor(String tag) {
    if (tag == 'Ketua RT') return orangeTag;
    if (tag == 'Warga Tetap') return primaryBlue;

    return greenTag;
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
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const PengaturanPage()),
    );
  }

  Future<void> _showInfoAlert(String title, String message) async {
    await showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            title,
            style: _style(
              context,
              size: 16,
              weight: FontWeight.w600,
              color: textDark,
            ),
          ),
          content: Text(
            message,
            style: _style(
              context,
              size: 12,
              weight: FontWeight.w400,
              color: textGrey,
              height: 1.4,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Oke', style: TextStyle(color: primaryRed)),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showSuccessAlert(String message) async {
    await showDialog(
      context: context,
      barrierDismissible: false,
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
                  Icons.check_rounded,
                  color: Colors.white,
                  size: 34,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Berhasil',
                style: _style(
                  context,
                  size: 16,
                  weight: FontWeight.w600,
                  color: textDark,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: _style(
                  context,
                  size: 12,
                  weight: FontWeight.w400,
                  color: textGrey,
                  height: 1.4,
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
                  child: const Text('Oke'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<bool> _showDeleteConfirm() async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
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
                decoration: BoxDecoration(
                  color: primaryRed.withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.delete_outline_rounded,
                  color: primaryRed,
                  size: 34,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Hapus Data?',
                style: _style(
                  context,
                  size: 16,
                  weight: FontWeight.w600,
                  color: textDark,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Yakin ingin menghapus data ini?',
                textAlign: TextAlign.center,
                style: _style(
                  context,
                  size: 12,
                  weight: FontWeight.w400,
                  color: textGrey,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 42,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: textGrey,
                          side: BorderSide.none,
                          backgroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(9),
                          ),
                        ),
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Batal'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SizedBox(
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
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Ya'),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );

    return result ?? false;
  }

  Future<void> _openTambahWargaPage() async {
    if (!_isKetuaLogin) {
      await _showInfoAlert(
        'Akses Ditolak',
        'Hanya Ketua RT yang dapat menambahkan data warga.',
      );
      return;
    }

    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(builder: (_) => const TambahWargaPage()),
    );

    if (result == null) return;

    final newProfile = _normalizeProfile(result);
    final updatedProfiles = List<Map<String, dynamic>>.from(_profiles)
      ..insert(0, newProfile);

    setState(() {
      _profiles = updatedProfiles;
    });

    await _saveProfiles(updatedProfiles);
    await _refreshUnreadCounts();
    await _showSuccessAlert('Data warga berhasil disimpan');
  }

  Future<void> _openEditWargaPage(Map<String, dynamic> warga) async {
    if (!_isKetuaLogin) {
      await _showInfoAlert(
        'Akses Ditolak',
        'Hanya Ketua RT yang dapat mengubah data warga.',
      );
      return;
    }

    final oldId = warga['idUser']?.toString() ?? warga['id']?.toString();

    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => TambahWargaPage(editData: _toTambahWargaData(warga)),
      ),
    );

    if (result == null) return;

    final updatedItem = _normalizeProfile(result, existingId: oldId);
    final updatedProfiles = List<Map<String, dynamic>>.from(_profiles);
    final index = updatedProfiles.indexWhere((item) {
      return item['idUser']?.toString() == oldId;
    });

    if (index >= 0) {
      updatedProfiles[index] = updatedItem;
    }

    setState(() {
      _profiles = updatedProfiles;
    });

    await _saveProfiles(updatedProfiles);
    await _refreshUnreadCounts();
    await _showSuccessAlert('Perubahan data berhasil disimpan');
  }

  Map<String, dynamic> _toTambahWargaData(Map<String, dynamic> profile) {
    return {
      ...profile,
      'id': profile['idUser'],
      'name': profile['nama'],
      'address': profile['address'] ?? profile['alamat'],
      'tag': profile['tag'],
      'profilePhotoPath': _profilePhotoPath(profile),
      'fotoProfil': _profilePhotoPath(profile),
      'photoPath': _profilePhotoPath(profile),
      'wives': profile['wives'] ?? <String>[],
      'children': profile['children'] ?? <String>[],
    };
  }

  void _openDetailWargaPage(Map<String, dynamic> warga) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DetailWargaPage(warga: _toTambahWargaData(warga)),
      ),
    );
  }

  Future<void> _openChatPage(Map<String, dynamic> warga) async {
    final currentUser = await ChatService.getLoginSession();

    if (!mounted) return;

    if (currentUser == null) {
      await _showInfoAlert(
        'Belum Login',
        'Silakan login terlebih dahulu sebelum mengirim chat.',
      );
      return;
    }

    final receiverId =
        warga['idUser']?.toString() ?? warga['id']?.toString() ?? '';
    final receiverName =
        warga['nama']?.toString() ?? warga['name']?.toString() ?? 'Warga';

    if (receiverId.isEmpty) {
      await _showInfoAlert('Data Tidak Valid', 'ID warga tidak ditemukan.');
      return;
    }

    if (currentUser.idUser == receiverId) {
      await _showInfoAlert(
        'Tidak Bisa Chat Diri Sendiri',
        'Silakan pilih warga lain untuk memulai percakapan.',
      );
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (_) => _PersistentChatPage(
              receiverId: receiverId,
              receiverName: receiverName,
            ),
      ),
    );

    await _refreshUnreadCounts();
  }

  Future<void> _hapusWarga(Map<String, dynamic> warga) async {
    if (!_isKetuaLogin) {
      await _showInfoAlert(
        'Akses Ditolak',
        'Hanya Ketua RT yang dapat menghapus data warga.',
      );
      return;
    }

    final idUser = warga['idUser']?.toString() ?? '';

    if (idUser.isEmpty) return;

    final confirm = await _showDeleteConfirm();

    if (!confirm) return;

    final updatedProfiles = List<Map<String, dynamic>>.from(_profiles)
      ..removeWhere((item) => item['idUser']?.toString() == idUser);

    setState(() {
      _profiles = updatedProfiles;
    });

    await _saveProfiles(updatedProfiles);
    await _refreshUnreadCounts();
    await _showSuccessAlert('Data warga berhasil dihapus');
  }

  void _showActionMenu(Map<String, dynamic> warga) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: borderGrey,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 16),
              _menuItem(
                context,
                icon: Icons.visibility_outlined,
                title: 'Lihat Detail',
                onTap: () {
                  Navigator.pop(context);
                  _openDetailWargaPage(warga);
                },
              ),
              if (_isKetuaLogin) ...[
                _menuItem(
                  context,
                  icon: Icons.edit_outlined,
                  title: 'Edit',
                  onTap: () {
                    Navigator.pop(context);
                    _openEditWargaPage(warga);
                  },
                ),
                _menuItem(
                  context,
                  icon: Icons.delete_outline,
                  title: 'Hapus',
                  color: primaryRed,
                  onTap: () {
                    Navigator.pop(context);
                    _hapusWarga(warga);
                  },
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _menuItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color color = textDark,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 13),
        child: Row(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(width: 12),
            Text(
              title,
              style: _style(
                context,
                size: 13,
                weight: FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profiles = _visibleProfiles;

    return Theme(
      data: Theme.of(context).copyWith(
        textTheme: Theme.of(context).textTheme.apply(fontFamily: appFont),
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
                    _header(context),
                    _fixedSearchAdd(context),
                    Expanded(
                      child:
                          _isLoading
                              ? const Center(
                                child: CircularProgressIndicator(
                                  color: primaryRed,
                                  strokeWidth: 2.4,
                                ),
                              )
                              : profiles.isEmpty
                              ? Center(
                                child: Text(
                                  'Belum ada data warga',
                                  style: _style(
                                    context,
                                    size: 13,
                                    weight: FontWeight.w500,
                                    color: textGrey,
                                  ),
                                ),
                              )
                              : ListView.separated(
                                physics: const BouncingScrollPhysics(),
                                padding: EdgeInsets.fromLTRB(
                                  _horizontalPadding(context),
                                  0,
                                  _horizontalPadding(context),
                                  100 +
                                      MediaQuery.of(context).viewPadding.bottom,
                                ),
                                itemCount: profiles.length,
                                separatorBuilder: (_, __) {
                                  return const SizedBox(height: 14);
                                },
                                itemBuilder: (context, index) {
                                  final warga = profiles[index];
                                  final name =
                                      warga['nama']?.toString() ??
                                      warga['name']?.toString() ??
                                      '';
                                  final address =
                                      warga['address']?.toString() ??
                                      warga['alamat']?.toString() ??
                                      '';
                                  final tag =
                                      warga['tag']?.toString() ??
                                      warga['status']?.toString() ??
                                      'Warga Tetap';
                                  final wargaId =
                                      warga['idUser']?.toString() ??
                                      warga['id']?.toString() ??
                                      '';
                                  final unreadCount =
                                      _unreadCounts[wargaId] ?? 0;

                                  return _residentCard(
                                    context,
                                    warga: warga,
                                    name: name,
                                    address: address,
                                    tag: tag,
                                    tagColor: _getTagColor(tag),
                                    unreadCount: unreadCount,
                                  );
                                },
                              ),
                    ),
                  ],
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: _bottomNav(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    final topPadding = MediaQuery.of(context).viewPadding.top;

    return Container(
      width: double.infinity,
      height: topPadding + 58,
      color: primaryRed,
      padding: EdgeInsets.fromLTRB(
        _horizontalPadding(context),
        topPadding,
        _horizontalPadding(context),
        0,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: GestureDetector(
              onTap: () => Navigator.pop(context),
              behavior: HitTestBehavior.opaque,
              child: SizedBox(
                width: 42,
                height: 42,
                child: Icon(
                  Icons.arrow_back,
                  color: Colors.white,
                  size: _isSmall(context) ? 21 : 23,
                ),
              ),
            ),
          ),
          Text(
            'Data Warga',
            style: _style(
              context,
              size: 17,
              weight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _fixedSearchAdd(BuildContext context) {
    return Container(
      width: double.infinity,
      color: backgroundGrey,
      padding: EdgeInsets.fromLTRB(
        _horizontalPadding(context),
        14,
        _horizontalPadding(context),
        14,
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: _isSmall(context) ? 50 : 54,
              padding: const EdgeInsets.symmetric(horizontal: 15),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(9),
                boxShadow: _softShadow(),
              ),
              child: Row(
                children: [
                  Icon(
                    _totalUnread > 0
                        ? Icons.notifications_active_rounded
                        : Icons.search,
                    color: _totalUnread > 0 ? primaryRed : Colors.grey,
                    size: _isSmall(context) ? 21 : 23,
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      _totalUnread > 0
                          ? 'Ada $_totalUnread pesan belum dibaca'
                          : _isKetuaLogin
                          ? 'Kelola dan chat warga...'
                          : 'Chat Ketua RT dan warga lain...',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _style(
                        context,
                        size: 13,
                        weight: FontWeight.w400,
                        color: _totalUnread > 0 ? primaryRed : Colors.grey,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_isKetuaLogin) ...[
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _openTambahWargaPage,
              behavior: HitTestBehavior.opaque,
              child: Container(
                width: _isSmall(context) ? 50 : 54,
                height: _isSmall(context) ? 50 : 54,
                decoration: BoxDecoration(
                  color: primaryRed,
                  borderRadius: BorderRadius.circular(9),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.16),
                      blurRadius: 7,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.add,
                  color: Colors.white,
                  size: _isSmall(context) ? 28 : 31,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _residentCard(
    BuildContext context, {
    required Map<String, dynamic> warga,
    required String name,
    required String address,
    required String tag,
    required Color tagColor,
    required int unreadCount,
  }) {
    final isKetuaCard = _isKetuaProfile(warga);
    final photoPath = _profilePhotoPath(warga);

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 11, 18, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: _softShadow(),
      ),
      child: Column(
        children: [
          Row(
            children: [
              _ProfileAvatar(
                size: _isSmall(context) ? 56 : 60,
                photoPath: photoPath,
                isKetua: isKetuaCard,
                backgroundColor: primaryRed,
                iconColor: Colors.white,
                iconSize: _isSmall(context) ? 30 : 34,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _style(
                        context,
                        size: 13,
                        weight: FontWeight.w600,
                        color: textDark,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      address,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _style(
                        context,
                        size: 9.5,
                        weight: FontWeight.w400,
                        color: textGrey,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: tagColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(99),
                  boxShadow: [
                    BoxShadow(
                      color: tagColor.withOpacity(0.10),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Text(
                  tag,
                  style: _style(
                    context,
                    size: 8.5,
                    weight: FontWeight.w600,
                    color: tagColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    GestureDetector(
                      onTap: () => _openChatPage(warga),
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        height: _isSmall(context) ? 35 : 36,
                        decoration: BoxDecoration(
                          color: primaryRed,
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              unreadCount > 0
                                  ? Icons.mark_chat_unread_rounded
                                  : Icons.chat_bubble_outline,
                              color: Colors.white,
                              size: _isSmall(context) ? 16 : 18,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              unreadCount > 0 ? 'Message Baru' : 'Message',
                              style: _style(
                                context,
                                size: 11,
                                weight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (unreadCount > 0)
                      Positioned(
                        top: -8,
                        right: -7,
                        child: Container(
                          constraints: const BoxConstraints(
                            minWidth: 22,
                            minHeight: 22,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(color: primaryRed, width: 1.5),
                            boxShadow: [
                              BoxShadow(
                                color: primaryRed.withOpacity(0.20),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              unreadCount > 99 ? '99+' : '$unreadCount',
                              style: _style(
                                context,
                                size: 9,
                                weight: FontWeight.w800,
                                color: primaryRed,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 7),
              GestureDetector(
                onTap: () => _showActionMenu(warga),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  width: _isSmall(context) ? 35 : 36,
                  height: _isSmall(context) ? 35 : 36,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(7),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.10),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.more_vert,
                    color: primaryRed,
                    size: _isSmall(context) ? 21 : 23,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _bottomNav(BuildContext context) {
    final bottom = MediaQuery.of(context).viewPadding.bottom;
    final navHeight = (_isSmall(context) ? 58.0 : 62.0) + bottom;

    return Container(
      height: navHeight,
      padding: EdgeInsets.only(bottom: bottom > 0 ? bottom : 2),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.zero,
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
                active: false,
                onTap: _openPengaturanPage,
              ),
            ),
          ],
        ),
      ),
    );
  }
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
          gaplessPlayback: true,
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
        isKetua ? Icons.admin_panel_settings_rounded : Icons.person,
        color: iconColor,
        size: iconSize,
      ),
    );
  }
}

class _PersistentChatPage extends StatefulWidget {
  final String receiverId;
  final String receiverName;

  const _PersistentChatPage({
    required this.receiverId,
    required this.receiverName,
  });

  @override
  State<_PersistentChatPage> createState() => _PersistentChatPageState();
}

class _PersistentChatPageState extends State<_PersistentChatPage> {
  static const String appFont = 'Poppins';

  static const Color primaryRed = Color(0xFFEF2028);
  static const Color backgroundGrey = Color(0xFFF5F6FA);
  static const Color textDark = Color(0xFF111827);
  static const Color textGrey = Color(0xFF6B7280);

  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  ChatLoginUser? _currentUser;
  List<_ChatMessage> _messages = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadChat();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadChat() async {
    final user = await ChatService.getLoginSession();

    if (user == null) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final rawData = prefs.getString(
      _chatStorageKey(user.idUser, widget.receiverId),
    );

    List<_ChatMessage> loadedMessages = [];

    if (rawData != null && rawData.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(rawData);

        if (decoded is List) {
          loadedMessages =
              decoded.whereType<Map>().map((item) {
                return _ChatMessage.fromJson(Map<String, dynamic>.from(item));
              }).toList();
        }
      } catch (_) {
        loadedMessages = [];
      }
    }

    loadedMessages.sort((a, b) => a.createdAt.compareTo(b.createdAt));

    if (!mounted) return;

    setState(() {
      _currentUser = user;
      _messages = loadedMessages;
      _isLoading = false;
    });

    await _markThreadAsRead(user.idUser, widget.receiverId, loadedMessages);
    _scrollToBottom();
  }

  Future<void> _saveChat() async {
    final user = _currentUser;

    if (user == null) return;

    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_messages.map((item) => item.toJson()).toList());

    await prefs.setString(
      _chatStorageKey(user.idUser, widget.receiverId),
      encoded,
    );
  }

  Future<void> _markThreadAsRead(
    String readerId,
    String otherId,
    List<_ChatMessage> messages,
  ) async {
    final prefs = await SharedPreferences.getInstance();

    DateTime readTime = DateTime.now();

    if (messages.isNotEmpty) {
      readTime = messages.last.createdAt;
    }

    await prefs.setString(
      _lastReadKey(readerId, otherId),
      readTime.toIso8601String(),
    );
  }

  String _chatStorageKey(String firstId, String secondId) {
    final ids = [firstId, secondId]..sort();
    return 'chat_thread_v2_${ids[0]}_${ids[1]}';
  }

  String _lastReadKey(String readerId, String otherId) {
    return 'chat_last_read_v2_${readerId}_$otherId';
  }

  Future<void> _sendMessage() async {
    final user = _currentUser;
    final text = _messageController.text.trim();

    if (user == null || text.isEmpty) return;

    final message = _ChatMessage(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      senderId: user.idUser,
      senderName: user.namaUser,
      receiverId: widget.receiverId,
      receiverName: widget.receiverName,
      text: text,
      createdAt: DateTime.now(),
    );

    setState(() {
      _messages.add(message);
    });

    _messageController.clear();

    await _saveChat();
    await _markThreadAsRead(user.idUser, widget.receiverId, _messages);
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;

      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  double _scale(BuildContext context) {
    final width = MediaQuery.of(context).size.width;

    if (width < 360) return 0.90;
    if (width < 390) return 0.95;
    if (width < 430) return 1.00;

    return 1.06;
  }

  TextStyle _style(
    BuildContext context, {
    required double size,
    required FontWeight weight,
    required Color color,
    double height = 1.2,
  }) {
    return TextStyle(
      fontFamily: appFont,
      fontSize: size * _scale(context),
      fontWeight: weight,
      color: color,
      height: height,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(
        textTheme: Theme.of(context).textTheme.apply(fontFamily: appFont),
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
          appBar: AppBar(
            backgroundColor: primaryRed,
            elevation: 0,
            centerTitle: true,
            leading: IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
            ),
            title: Text(
              widget.receiverName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _style(
                context,
                size: 16,
                weight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
          body: SafeArea(
            top: false,
            child: Column(
              children: [
                Expanded(
                  child:
                      _isLoading
                          ? const Center(
                            child: CircularProgressIndicator(
                              color: primaryRed,
                              strokeWidth: 2.4,
                            ),
                          )
                          : _messages.isEmpty
                          ? Center(
                            child: Text(
                              'Belum ada pesan',
                              style: _style(
                                context,
                                size: 13,
                                weight: FontWeight.w500,
                                color: textGrey,
                              ),
                            ),
                          )
                          : ListView.builder(
                            controller: _scrollController,
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                            itemCount: _messages.length,
                            itemBuilder: (context, index) {
                              final message = _messages[index];
                              final isMe =
                                  message.senderId == _currentUser?.idUser;

                              return _chatBubble(
                                context,
                                message: message,
                                isMe: isMe,
                              );
                            },
                          ),
                ),
                _inputArea(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _chatBubble(
    BuildContext context, {
    required _ChatMessage message,
    required bool isMe,
  }) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.76,
        ),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.fromLTRB(12, 9, 12, 8),
        decoration: BoxDecoration(
          color: isMe ? primaryRed : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(14),
            topRight: const Radius.circular(14),
            bottomLeft: Radius.circular(isMe ? 14 : 3),
            bottomRight: Radius.circular(isMe ? 3 : 14),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.07),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment:
              isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(
              message.senderName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _style(
                context,
                size: 10,
                weight: FontWeight.w700,
                color: isMe ? Colors.white.withOpacity(0.82) : primaryRed,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              message.text,
              style: _style(
                context,
                size: 12.3,
                weight: FontWeight.w500,
                color: isMe ? Colors.white : textDark,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              message.timeText,
              style: _style(
                context,
                size: 9.3,
                weight: FontWeight.w500,
                color: isMe ? Colors.white.withOpacity(0.75) : textGrey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _inputArea(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        14,
        10,
        14,
        10 + MediaQuery.of(context).viewPadding.bottom,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.10),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _messageController,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _sendMessage(),
              decoration: InputDecoration(
                hintText: 'Tulis pesan...',
                hintStyle: _style(
                  context,
                  size: 12,
                  weight: FontWeight.w500,
                  color: textGrey.withOpacity(0.72),
                ),
                filled: true,
                fillColor: backgroundGrey,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
              style: _style(
                context,
                size: 12.5,
                weight: FontWeight.w500,
                color: textDark,
              ),
            ),
          ),
          const SizedBox(width: 10),
          InkWell(
            onTap: _sendMessage,
            borderRadius: BorderRadius.circular(99),
            child: Container(
              width: 46,
              height: 46,
              decoration: const BoxDecoration(
                color: primaryRed,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.send_rounded,
                color: Colors.white,
                size: 21,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatMessage {
  final String id;
  final String senderId;
  final String senderName;
  final String receiverId;
  final String receiverName;
  final String text;
  final DateTime createdAt;

  const _ChatMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.receiverId,
    required this.receiverName,
    required this.text,
    required this.createdAt,
  });

  String get timeText {
    final hour = createdAt.hour.toString().padLeft(2, '0');
    final minute = createdAt.minute.toString().padLeft(2, '0');

    return '$hour:$minute';
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'senderId': senderId,
      'senderName': senderName,
      'receiverId': receiverId,
      'receiverName': receiverName,
      'text': text,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory _ChatMessage.fromJson(Map<String, dynamic> json) {
    return _ChatMessage(
      id:
          json['id'] as String? ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      senderId: json['senderId'] as String? ?? '',
      senderName: json['senderName'] as String? ?? 'Pengguna',
      receiverId: json['receiverId'] as String? ?? '',
      receiverName: json['receiverName'] as String? ?? 'Penerima',
      text: json['text'] as String? ?? '',
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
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
    final bool small = MediaQuery.of(context).size.width < 380;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            color: active ? const Color(0xFFEF2028) : const Color(0xFF9E9E9E),
            size: small ? 20 : 22,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: DataWargaPage.appFont,
              color: active ? const Color(0xFFEF2028) : const Color(0xFF9E9E9E),
              fontSize: small ? 9.5 : 10.5,
              fontWeight: active ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
