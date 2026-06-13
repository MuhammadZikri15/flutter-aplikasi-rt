// home_page.dart
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

import 'agenda_page.dart';
import 'data_warga_page.dart';
import 'informasi_page.dart';
import 'iuran_page.dart';
import 'keuangan_page.dart';
import 'pengaturan_page.dart';
import 'surat_page.dart';
import 'tambah_informasi_page.dart';
import '../services/chat_services.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  static const String appFont = 'Poppins';

  static const Color primaryRed = Color(0xFFEF2028);
  static const Color backgroundGrey = Color(0xFFF5F6FA);
  static const Color textDark = Color(0xFF111827);
  static const Color textGrey = Color(0xFF6B7280);
  static const Color borderGrey = Color(0xFFC9C9D9);

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  static const String _profilesKey = 'pengaturan_profiles_v2';
  static const String _likeRecordsKey = 'informasi_like_records_v1';
  static const String _commentRecordsKey = 'informasi_comment_records_v1';
  static const Duration _informasiLifetime = Duration(days: 1);

  ChatLoginUser? _loginUser;
  _SavedProfile? _currentProfile;
  List<_SavedProfile> _savedProfiles = [];

  List<InformasiItem> _informasiItems = InformasiStorage.defaultItems;

  final Map<String, List<_LikeRecord>> _likes = {};
  final Map<String, List<_CommentRecord>> _comments = {};

  int _unreadChatCount = 0;

  Timer? _relativeTimeTimer;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _loadLoginUser();
    _loadInformasi();
    _loadInformasiInteractions();

    _relativeTimeTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (!mounted) return;

      unawaited(_cleanupExpiredInformasi());
      setState(() {});
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _relativeTimeTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadLoginUser();
      _loadInformasi();
      _loadInformasiInteractions();
    }
  }

  Future<void> _loadLoginUser() async {
    final user = await ChatService.getLoginSession();
    final profiles = await _loadSavedProfiles();
    final profile =
        user == null ? null : _findProfileInList(profiles, user.idUser);

    if (!mounted) return;

    setState(() {
      _loginUser = user;
      _savedProfiles = profiles;
      _currentProfile = profile;
    });

    await _refreshUnreadChatCount();
  }

  Future<List<_SavedProfile>> _loadSavedProfiles() async {
    final prefs = await SharedPreferences.getInstance();
    final rawData = prefs.getString(_profilesKey);

    if (rawData == null || rawData.trim().isEmpty) {
      return const <_SavedProfile>[];
    }

    try {
      final decoded = jsonDecode(rawData);

      if (decoded is! List) {
        return const <_SavedProfile>[];
      }

      return decoded.whereType<Map>().map((item) {
        return _SavedProfile.fromJson(Map<String, dynamic>.from(item));
      }).toList();
    } catch (_) {
      return const <_SavedProfile>[];
    }
  }

  _SavedProfile? _findProfileInList(
    List<_SavedProfile> profiles,
    String idUser,
  ) {
    for (final profile in profiles) {
      if (profile.idUser.toLowerCase() == idUser.toLowerCase()) {
        return profile;
      }
    }

    return null;
  }

  Future<_SavedProfile?> _findSavedProfile(String idUser) async {
    final profiles = await _loadSavedProfiles();
    return _findProfileInList(profiles, idUser);
  }

  bool get _isKetuaLogin {
    final profile = _currentProfile;

    if (profile != null) {
      return profile.isKetua;
    }

    final user = _loginUser;

    if (user == null) return false;

    return user.role.toLowerCase() == 'ketua' ||
        user.idUser.toLowerCase() == 'ketua';
  }

  String get _headerGreeting {
    if (_loginUser == null && _currentProfile == null) return 'Selamat Datang';

    return _isKetuaLogin ? 'Selamat Datang RT' : 'Selamat Datang Warga';
  }

  String get _headerName {
    final profileName = _currentProfile?.name.trim();

    if (profileName != null && profileName.isNotEmpty) {
      return profileName;
    }

    final loginName = _loginUser?.namaUser.trim();

    if (loginName != null && loginName.isNotEmpty) {
      return loginName;
    }

    return 'Pengguna';
  }

  String get _headerInfo {
    final profile = _currentProfile;

    if (profile != null) {
      return profile.numberText;
    }

    final user = _loginUser;

    if (user == null) {
      return 'Silakan login untuk mengakses layanan RT';
    }

    return _numberFromLoginUser(user);
  }

  String? get _headerPhotoPath {
    final path = _currentProfile?.profilePhotoPath;

    if (path == null || path.trim().isEmpty) return null;

    return path.trim();
  }

  IconData get _headerIcon {
    return _isKetuaLogin
        ? Icons.admin_panel_settings_rounded
        : Icons.person_rounded;
  }

  String _numberFromLoginUser(ChatLoginUser user) {
    final idUser = user.idUser.toLowerCase();
    final role = user.role.toLowerCase();

    if (role == 'ketua' || idUser == 'ketua') {
      return 'Ketua RT 03 RW 012';
    }

    if (idUser == 'warga_a') {
      return 'Nomor: 12 RT:03 RW:012';
    }

    if (idUser == 'warga_b') {
      return 'Nomor: 13 RT:03 RW:012';
    }

    return 'Status: Warga RT 03 RW 012';
  }

  String? _validPhotoPath(String? path) {
    if (path == null || path.trim().isEmpty) return null;
    return path.trim();
  }

  String? _photoPathForItem(InformasiItem item) {
    final authorId = item.authorId?.trim().toLowerCase();
    final name = item.name.trim().toLowerCase();
    final number = item.number.trim().toLowerCase();

    for (final profile in _savedProfiles) {
      if (authorId != null &&
          authorId.isNotEmpty &&
          profile.idUser.toLowerCase() == authorId) {
        return _validPhotoPath(profile.profilePhotoPath) ??
            _validPhotoPath(item.profilePhotoPath);
      }
    }

    for (final profile in _savedProfiles) {
      if (profile.name.trim().toLowerCase() == name) {
        return _validPhotoPath(profile.profilePhotoPath) ??
            _validPhotoPath(item.profilePhotoPath);
      }
    }

    for (final profile in _savedProfiles) {
      if (profile.numberText.trim().toLowerCase() == number) {
        return _validPhotoPath(profile.profilePhotoPath) ??
            _validPhotoPath(item.profilePhotoPath);
      }
    }

    return _validPhotoPath(item.profilePhotoPath);
  }

  bool _isKetuaItem(InformasiItem item) {
    final authorId = item.authorId?.toLowerCase() ?? '';
    final number = item.number.toLowerCase();

    return authorId == 'ketua' || number.contains('ketua');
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

  bool _isInformasiActive(InformasiItem item) {
    final age = DateTime.now().difference(item.createdAt);

    if (age.isNegative) return true;

    return age < _informasiLifetime;
  }

  List<InformasiItem> _activeInformasiItems(List<InformasiItem> items) {
    final activeItems = items.where(_isInformasiActive).toList();

    activeItems.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return activeItems;
  }

  int _indexOfInformasiItem(InformasiItem item) {
    final key = _informasiKey(item);

    return _informasiItems.indexWhere((candidate) {
      return _informasiKey(candidate) == key;
    });
  }

  Future<void> _cleanupExpiredInformasi() async {
    final activeItems = _activeInformasiItems(_informasiItems);

    if (activeItems.length == _informasiItems.length) return;

    if (!mounted) return;

    setState(() {
      _informasiItems = activeItems;
    });

    await InformasiStorage.saveItems(activeItems);
  }

  Future<void> _loadInformasi() async {
    final loadedItems = await InformasiStorage.loadItems();
    final items = _activeInformasiItems(loadedItems);
    final profiles = await _loadSavedProfiles();

    if (items.length != loadedItems.length) {
      await InformasiStorage.saveItems(items);
    }

    if (!mounted) return;

    setState(() {
      _informasiItems = items;
      _savedProfiles = profiles;
    });
  }

  Future<_InfoAuthor> _resolveCurrentAuthor() async {
    final user = await ChatService.getLoginSession();

    if (user == null) {
      return const _InfoAuthor(
        user: null,
        name: 'Pengguna',
        role: 'warga',
        number: 'Status: Warga RT 03 RW 012',
      );
    }

    final savedProfile = await _findSavedProfile(user.idUser);

    if (savedProfile != null) {
      return _InfoAuthor(
        user: user,
        name: savedProfile.name,
        role: savedProfile.role,
        number: savedProfile.numberText,
      );
    }

    return _InfoAuthor(
      user: user,
      name: user.namaUser.trim().isEmpty ? 'Pengguna' : user.namaUser.trim(),
      role: user.role,
      number: _numberFromLoginUser(user),
    );
  }

  Future<void> _loadInformasiInteractions() async {
    final prefs = await SharedPreferences.getInstance();

    final rawLikes = prefs.getString(_likeRecordsKey);
    final rawComments = prefs.getString(_commentRecordsKey);
    final legacyRawComments = prefs.getString('informasi_comments_v2');
    final legacyHomeComments = prefs.getString('home_informasi_comments_v1');

    final loadedLikes = <String, List<_LikeRecord>>{};
    final loadedComments = <String, List<_CommentRecord>>{};

    try {
      if (rawLikes != null && rawLikes.trim().isNotEmpty) {
        final decoded = jsonDecode(rawLikes);

        if (decoded is Map) {
          decoded.forEach((key, value) {
            if (value is List) {
              loadedLikes[key.toString()] =
                  value.whereType<Map>().map((item) {
                    return _LikeRecord.fromJson(
                      Map<String, dynamic>.from(item),
                    );
                  }).toList();
            }
          });
        }
      }
    } catch (_) {}

    try {
      final sourceRaw =
          rawComments != null && rawComments.trim().isNotEmpty
              ? rawComments
              : legacyRawComments != null && legacyRawComments.trim().isNotEmpty
              ? legacyRawComments
              : legacyHomeComments;

      if (sourceRaw != null && sourceRaw.trim().isNotEmpty) {
        final decoded = jsonDecode(sourceRaw);

        if (decoded is Map) {
          decoded.forEach((key, value) {
            if (value is List) {
              loadedComments[key.toString()] =
                  value
                      .map((item) {
                        if (item is Map) {
                          return _CommentRecord.fromJson(
                            Map<String, dynamic>.from(item),
                          );
                        }

                        return _CommentRecord.fromLegacyText(item.toString());
                      })
                      .where((item) => item.message.trim().isNotEmpty)
                      .toList();
            }
          });
        }
      }
    } catch (_) {}

    if (!mounted) return;

    setState(() {
      _likes
        ..clear()
        ..addAll(loadedLikes);

      _comments
        ..clear()
        ..addAll(loadedComments);
    });
  }

  Future<void> _saveInformasiInteractions() async {
    final prefs = await SharedPreferences.getInstance();

    final activeLikes = Map<String, List<_LikeRecord>>.from(_likes)
      ..removeWhere((key, value) => value.isEmpty);

    final activeComments = Map<String, List<_CommentRecord>>.from(_comments)
      ..removeWhere((key, value) => value.isEmpty);

    final encodedLikes = activeLikes.map((key, value) {
      return MapEntry(key, value.map((item) => item.toJson()).toList());
    });

    final encodedComments = activeComments.map((key, value) {
      return MapEntry(key, value.map((item) => item.toJson()).toList());
    });

    await Future.wait([
      prefs.setString(_likeRecordsKey, jsonEncode(encodedLikes)),
      prefs.setString(_commentRecordsKey, jsonEncode(encodedComments)),
    ]);
  }

  Future<void> _updateInformasiItems(List<InformasiItem> items) async {
    final activeItems = _activeInformasiItems(items);

    if (!mounted) return;

    setState(() {
      _informasiItems = activeItems;
    });

    await InformasiStorage.saveItems(activeItems);
  }

  Future<void> _refreshUnreadChatCount() async {
    final user = await ChatService.getLoginSession();
    final profiles = await _loadSavedProfiles();
    final profile =
        user == null ? null : _findProfileInList(profiles, user.idUser);

    if (user == null) {
      if (!mounted) return;

      setState(() {
        _loginUser = null;
        _currentProfile = null;
        _savedProfiles = profiles;
        _unreadChatCount = 0;
      });

      return;
    }

    final count = await _calculateUnreadChatCount(user);

    if (!mounted) return;

    setState(() {
      _loginUser = user;
      _currentProfile = profile;
      _savedProfiles = profiles;
      _unreadChatCount = count;
    });
  }

  Future<int> _calculateUnreadChatCount(ChatLoginUser user) async {
    final prefs = await SharedPreferences.getInstance();
    final targetIds = await _loadChatTargetIds(user, prefs);

    int totalUnread = 0;

    for (final otherId in targetIds) {
      if (otherId == user.idUser) continue;

      final rawChat = prefs.getString(_chatStorageKey(user.idUser, otherId));
      final rawLastRead = prefs.getString(_lastReadKey(user.idUser, otherId));

      final lastReadAt =
          DateTime.tryParse(rawLastRead ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0);

      if (rawChat == null || rawChat.trim().isEmpty) continue;

      try {
        final decoded = jsonDecode(rawChat);

        if (decoded is! List) continue;

        for (final item in decoded) {
          if (item is! Map) continue;

          final message = _HomeChatMessage.fromJson(
            Map<String, dynamic>.from(item),
          );

          final isIncoming =
              message.senderId == otherId && message.receiverId == user.idUser;
          final isUnread = message.createdAt.isAfter(lastReadAt);

          if (isIncoming && isUnread) {
            totalUnread++;
          }
        }
      } catch (_) {}
    }

    return totalUnread;
  }

  Future<List<String>> _loadChatTargetIds(
    ChatLoginUser user,
    SharedPreferences prefs,
  ) async {
    final rawProfiles = prefs.getString(_profilesKey);
    List<Map<String, dynamic>> profiles = [];

    if (rawProfiles != null && rawProfiles.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(rawProfiles);

        if (decoded is List) {
          profiles =
              decoded.whereType<Map>().map((item) {
                return Map<String, dynamic>.from(item);
              }).toList();
        }
      } catch (_) {
        profiles = [];
      }
    }

    if (profiles.isEmpty) {
      profiles = _defaultChatProfiles();
    }

    final isKetua =
        user.role.toLowerCase() == 'ketua' ||
        user.idUser.toLowerCase() == 'ketua';

    if (isKetua) {
      return profiles
          .where((item) => !_isKetuaProfile(item))
          .map((item) {
            return item['idUser']?.toString() ?? item['id']?.toString() ?? '';
          })
          .where((id) => id.trim().isNotEmpty)
          .toList();
    }

    return profiles
        .map((item) {
          return item['idUser']?.toString() ?? item['id']?.toString() ?? '';
        })
        .where((id) => id.trim().isNotEmpty && id != user.idUser)
        .toList();
  }

  List<Map<String, dynamic>> _defaultChatProfiles() {
    return const [
      {
        'idUser': 'ketua',
        'id': 'ketua',
        'nama': 'Ketua RT',
        'name': 'Ketua RT',
        'role': 'ketua',
      },
      {
        'idUser': 'warga_a',
        'id': 'warga_a',
        'nama': 'Ayu Lestari',
        'name': 'Ayu Lestari',
        'role': 'warga',
      },
      {
        'idUser': 'warga_b',
        'id': 'warga_b',
        'nama': 'Fahri',
        'name': 'Fahri',
        'role': 'warga',
      },
    ];
  }

  bool _isKetuaProfile(Map<String, dynamic> data) {
    final role = data['role']?.toString().toLowerCase() ?? '';
    final idUser = data['idUser']?.toString().toLowerCase() ?? '';

    return role == 'ketua' || idUser == 'ketua';
  }

  String _chatStorageKey(String firstId, String secondId) {
    final ids = [firstId, secondId]..sort();
    return 'chat_thread_v2_${ids[0]}_${ids[1]}';
  }

  String _lastReadKey(String readerId, String otherId) {
    return 'chat_last_read_v2_${readerId}_$otherId';
  }

  Future<void> _editInformasiItem(int index) async {
    if (index < 0 || index >= _informasiItems.length) return;

    final oldItem = _informasiItems[index];
    final oldKey = _informasiKey(oldItem);

    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder:
            (_) => TambahInformasiPage(
              isEdit: true,
              initialData: oldItem.toJson(),
            ),
      ),
    );

    if (result == null) return;

    final updatedItem = InformasiItem(
      authorId: oldItem.authorId,
      name: result['name'] as String? ?? oldItem.name,
      number: result['number'] as String? ?? oldItem.number,
      profilePhotoPath: _photoPathForItem(oldItem),
      createdAt: oldItem.createdAt,
      content: result['content'] as String? ?? '',
      imageUrl: result['imageUrl'] as String?,
      localImagePath:
          result['imagePath'] as String? ?? result['localImagePath'] as String?,
      voicePath: result['voicePath'] as String?,
      videoPath: result['videoPath'] as String?,
    );

    final newKey = _informasiKey(updatedItem);
    final updatedItems = List<InformasiItem>.from(_informasiItems);
    updatedItems[index] = updatedItem;

    setState(() {
      if (oldKey != newKey) {
        _likes[newKey] = List<_LikeRecord>.from(_likes[oldKey] ?? []);
        _comments[newKey] = List<_CommentRecord>.from(_comments[oldKey] ?? []);

        _likes.remove(oldKey);
        _comments.remove(oldKey);
      }
    });

    await _saveInformasiInteractions();
    await _updateInformasiItems(updatedItems);
  }

  Future<void> _deleteInformasiItem(int index) async {
    if (index < 0 || index >= _informasiItems.length) return;

    final itemKey = _informasiKey(_informasiItems[index]);

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text(
            'Hapus Informasi?',
            style: TextStyle(
              fontFamily: HomePage.appFont,
              fontWeight: FontWeight.w600,
            ),
          ),
          content: const Text(
            'Informasi ini akan dihapus dari daftar.',
            style: TextStyle(fontFamily: HomePage.appFont),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text(
                'Hapus',
                style: TextStyle(color: HomePage.primaryRed),
              ),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    final updatedItems = List<InformasiItem>.from(_informasiItems);
    updatedItems.removeAt(index);

    setState(() {
      _likes.remove(itemKey);
      _comments.remove(itemKey);
    });

    await _saveInformasiInteractions();
    await _updateInformasiItems(updatedItems);
  }

  String _informasiKey(InformasiItem item) {
    return '${item.name}|${item.number}|${item.createdAt.toIso8601String()}|${item.content}';
  }

  String _activeUserId() {
    final user = _loginUser;

    if (user != null && user.idUser.trim().isNotEmpty) {
      return user.idUser.trim();
    }

    return 'guest_${_headerName.trim().toLowerCase()}';
  }

  bool _isLiked(String key) {
    final userId = _activeUserId();
    final items = _likes[key] ?? <_LikeRecord>[];

    return items.any((item) => item.userId == userId);
  }

  int _getLikeCount(String key) {
    return _likes[key]?.length ?? 0;
  }

  int _getCommentCount(String key) {
    return _comments[key]?.length ?? 0;
  }

  Future<void> _toggleLike(String key) async {
    final author = await _resolveCurrentAuthor();

    if (!mounted) return;

    final userId =
        author.user?.idUser.trim().isNotEmpty == true
            ? author.user!.idUser.trim()
            : 'guest_${author.name.trim().toLowerCase()}';

    setState(() {
      _loginUser = author.user;

      final current = List<_LikeRecord>.from(_likes[key] ?? <_LikeRecord>[]);
      final index = current.indexWhere((item) => item.userId == userId);

      if (index == -1) {
        current.add(_LikeRecord.fromAuthor(author));
      } else {
        current.removeAt(index);
      }

      _likes[key] = current;
    });

    await _saveInformasiInteractions();
  }

  Future<void> _openCommentSheet(InformasiItem item, String key) async {
    final author = await _resolveCurrentAuthor();

    if (!mounted) return;

    setState(() {
      _loginUser = author.user;
    });

    final newComment = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return _CommentBottomSheet(
          item: item,
          comments: List<_CommentRecord>.from(
            _comments[key] ?? <_CommentRecord>[],
          ),
          currentAuthorName: author.name,
          currentAuthorNumber: author.number,
        );
      },
    );

    if (newComment == null || newComment.trim().isEmpty) return;

    final latestAuthor = await _resolveCurrentAuthor();

    if (!mounted) return;

    setState(() {
      _loginUser = latestAuthor.user;

      final current = List<_CommentRecord>.from(
        _comments[key] ?? <_CommentRecord>[],
      );

      current.add(
        _CommentRecord.fromAuthor(
          author: latestAuthor,
          message: newComment.trim(),
        ),
      );

      _comments[key] = current;
    });

    await _saveInformasiInteractions();
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontFamily: HomePage.appFont),
        ),
        backgroundColor: HomePage.primaryRed,
        behavior: SnackBarBehavior.floating,
      ),
    );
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
    if (width < 600) return 1.06;

    return 1.10;
  }

  double _font(BuildContext context, double size) {
    return size * _scale(context);
  }

  double _horizontalPadding(BuildContext context) {
    final width = _screenWidth(context);

    if (width < 360) return 14;
    if (width < 430) return 18;
    if (width < 600) return 22;

    return 28;
  }

  double _maxContentWidth(BuildContext context) {
    final width = _screenWidth(context);

    if (width >= 700) return 620;

    return double.infinity;
  }

  TextStyle _textStyle(
    BuildContext context, {
    required double size,
    required FontWeight weight,
    required Color color,
    double height = 1.2,
  }) {
    return TextStyle(
      fontFamily: HomePage.appFont,
      fontSize: _font(context, size),
      fontWeight: weight,
      color: color,
      height: height,
    );
  }

  Future<void> _openPage(BuildContext context, String label) async {
    if (label == 'Agenda') {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const AgendaPage()),
      );
    } else if (label == 'Surat') {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const SuratPage()),
      );
    } else if (label == 'Informasi') {
      final result = await Navigator.push<List<InformasiItem>>(
        context,
        MaterialPageRoute(
          builder:
              (_) => InformasiPage(
                initialItems: _informasiItems,
                onItemsChanged: _updateInformasiItems,
              ),
        ),
      );

      if (result != null) {
        await _updateInformasiItems(result);
      }

      await _loadInformasiInteractions();
    } else if (label == 'Data Warga') {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const DataWargaPage()),
      );
    } else if (label == 'Keuangan') {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const KeuanganPage()),
      );
    } else {
      _showMessage('$label belum tersedia');
    }

    await _loadLoginUser();
    await _loadInformasi();
    await _loadInformasiInteractions();
  }

  void _openBerandaPage() {
    if (!mounted) return;

    _loadLoginUser();
    _loadInformasi();
    _loadInformasiInteractions();
    setState(() {});
  }

  Future<void> _openIuranPage() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const IuranPage()),
    );

    await _loadLoginUser();
  }

  Future<void> _openPengaturanPage() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const PengaturanPage()),
    );

    await _loadLoginUser();
    await _loadInformasi();
    await _loadInformasiInteractions();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(
        textTheme: Theme.of(
          context,
        ).textTheme.apply(fontFamily: HomePage.appFont),
      ),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: HomePage.primaryRed,
          statusBarIconBrightness: Brightness.light,
          systemNavigationBarColor: Colors.white,
          systemNavigationBarIconBrightness: Brightness.dark,
        ),
        child: Scaffold(
          backgroundColor: HomePage.backgroundGrey,
          body: SafeArea(
            top: false,
            bottom: false,
            child: Stack(
              children: [
                Column(
                  children: [
                    _buildHeader(context),
                    Expanded(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: _maxContentWidth(context),
                          ),
                          child: SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            padding: EdgeInsets.only(
                              bottom:
                                  84 +
                                  MediaQuery.of(context).viewPadding.bottom,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(height: _isSmall(context) ? 18 : 22),
                                _sectionTitle(context, 'Layanan'),
                                SizedBox(height: _isSmall(context) ? 12 : 14),
                                _serviceMenu(context),
                                SizedBox(height: _isSmall(context) ? 18 : 20),
                                _sectionHeaderInformasi(context),
                                SizedBox(height: _isSmall(context) ? 12 : 14),
                                _informasiPreview(context),
                                SizedBox(height: _isSmall(context) ? 18 : 22),
                              ],
                            ),
                          ),
                        ),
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

  Widget _buildHeader(BuildContext context) {
    final topPadding = MediaQuery.of(context).viewPadding.top;

    return Container(
      width: double.infinity,
      color: HomePage.primaryRed,
      padding: EdgeInsets.fromLTRB(
        _horizontalPadding(context),
        topPadding + 30,
        _horizontalPadding(context),
        _isSmall(context) ? 20 : 24,
      ),
      child: Row(
        children: [
          _ProfileAvatar(
            size: _isSmall(context) ? 56 : 64,
            photoPath: _headerPhotoPath,
            isKetua: _isKetuaLogin,
            backgroundColor: Colors.white,
            iconColor: HomePage.primaryRed,
            iconSize: _isSmall(context) ? 30 : 35,
          ),
          SizedBox(width: _isSmall(context) ? 14 : 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _headerGreeting,
                  style: _textStyle(
                    context,
                    size: 13,
                    weight: FontWeight.w500,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _headerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _textStyle(
                    context,
                    size: 15,
                    weight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _headerInfo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _textStyle(
                    context,
                    size: 12,
                    weight: FontWeight.w500,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String title) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: _horizontalPadding(context)),
      child: Text(
        title,
        style: _textStyle(
          context,
          size: 13,
          weight: FontWeight.w600,
          color: HomePage.textDark,
        ),
      ),
    );
  }

  Widget _sectionHeaderInformasi(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: _horizontalPadding(context)),
      child: Text(
        'Informasi',
        style: _textStyle(
          context,
          size: 13,
          weight: FontWeight.w600,
          color: HomePage.textDark,
        ),
      ),
    );
  }

  Widget _serviceMenu(BuildContext context) {
    final items = [
      const _ServiceItem(Icons.pending_actions_rounded, 'Agenda'),
      const _ServiceItem(Icons.note_alt_outlined, 'Surat'),
      const _ServiceItem(Icons.newspaper_outlined, 'Informasi'),
      _ServiceItem(
        Icons.groups_outlined,
        'Data Warga',
        badgeCount: _unreadChatCount,
      ),
      const _ServiceItem(Icons.credit_card_rounded, 'Keuangan'),
    ];

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: _horizontalPadding(context)),
      child: Row(
        children:
            items.map((item) {
              return Expanded(
                child: GestureDetector(
                  onTap: () => _openPage(context, item.label),
                  behavior: HitTestBehavior.opaque,
                  child: Column(
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: _isSmall(context) ? 54 : 58,
                            height: _isSmall(context) ? 54 : 58,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.08),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Icon(
                              item.icon,
                              color: HomePage.primaryRed,
                              size: _isSmall(context) ? 26 : 29,
                            ),
                          ),
                          if (item.badgeCount > 0)
                            Positioned(
                              top: -5,
                              right: -5,
                              child: Container(
                                constraints: const BoxConstraints(
                                  minWidth: 22,
                                  minHeight: 22,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: HomePage.primaryRed,
                                  borderRadius: BorderRadius.circular(99),
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: HomePage.primaryRed.withOpacity(
                                        0.30,
                                      ),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Center(
                                  child: Text(
                                    item.badgeCount > 99
                                        ? '99+'
                                        : '${item.badgeCount}',
                                    style: _textStyle(
                                      context,
                                      size: 8.5,
                                      weight: FontWeight.w800,
                                      color: Colors.white,
                                      height: 1,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: _textStyle(
                          context,
                          size: _isSmall(context) ? 8.5 : 9,
                          weight:
                              item.badgeCount > 0
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                          color: HomePage.primaryRed,
                          height: 1,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
      ),
    );
  }

  Widget _informasiPreview(BuildContext context) {
    final visibleItems = _activeInformasiItems(_informasiItems);

    if (visibleItems.isEmpty) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: _horizontalPadding(context)),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: _softShadow(),
          ),
          child: Text(
            'Belum ada informasi',
            style: _textStyle(
              context,
              size: 12,
              weight: FontWeight.w500,
              color: HomePage.textGrey,
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        for (int index = 0; index < visibleItems.length; index++) ...[
          Builder(
            builder: (context) {
              final item = visibleItems[index];
              final originalIndex = _indexOfInformasiItem(item);
              final itemKey = _informasiKey(item);

              return Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: _horizontalPadding(context),
                ),
                child: _HomeInformasiCard(
                  item: item,
                  profilePhotoPath: _photoPathForItem(item),
                  isKetuaPost: _isKetuaItem(item),
                  isLiked: _isLiked(itemKey),
                  likeCount: _getLikeCount(itemKey),
                  commentCount: _getCommentCount(itemKey),
                  onLike: () {
                    unawaited(_toggleLike(itemKey));
                  },
                  onComment: () => _openCommentSheet(item, itemKey),
                  onEdit: () {
                    if (originalIndex >= 0) {
                      unawaited(_editInformasiItem(originalIndex));
                    }
                  },
                  onDelete: () {
                    if (originalIndex >= 0) {
                      unawaited(_deleteInformasiItem(originalIndex));
                    }
                  },
                ),
              );
            },
          ),
          if (index != visibleItems.length - 1)
            SizedBox(height: _isSmall(context) ? 12 : 14),
        ],
      ],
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
                active: true,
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
        isKetua ? Icons.admin_panel_settings_rounded : Icons.person_rounded,
        color: iconColor,
        size: iconSize,
      ),
    );
  }
}

class _HomeChatMessage {
  final String senderId;
  final String receiverId;
  final DateTime createdAt;

  const _HomeChatMessage({
    required this.senderId,
    required this.receiverId,
    required this.createdAt,
  });

  factory _HomeChatMessage.fromJson(Map<String, dynamic> json) {
    return _HomeChatMessage(
      senderId: json['senderId'] as String? ?? '',
      receiverId: json['receiverId'] as String? ?? '',
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class _ServiceItem {
  final IconData icon;
  final String label;
  final int badgeCount;

  const _ServiceItem(this.icon, this.label, {this.badgeCount = 0});
}

class _InfoAuthor {
  final ChatLoginUser? user;
  final String name;
  final String role;
  final String number;

  const _InfoAuthor({
    required this.user,
    required this.name,
    required this.role,
    required this.number,
  });
}

class _SavedProfile {
  final String idUser;
  final String name;
  final String role;
  final String nomorRumah;
  final String rt;
  final String rw;
  final String? profilePhotoPath;

  const _SavedProfile({
    required this.idUser,
    required this.name,
    required this.role,
    required this.nomorRumah,
    required this.rt,
    required this.rw,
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

  factory _SavedProfile.fromJson(Map<String, dynamic> json) {
    return _SavedProfile(
      idUser: json['idUser'] as String? ?? json['id'] as String? ?? '',
      name: json['nama'] as String? ?? json['name'] as String? ?? 'Pengguna',
      role: json['role'] as String? ?? 'warga',
      nomorRumah:
          json['nomorRumah'] as String? ?? json['number'] as String? ?? '-',
      rt: json['rt'] as String? ?? '03',
      rw: json['rw'] as String? ?? '012',
      profilePhotoPath:
          json['profilePhotoPath'] as String? ??
          json['fotoProfil'] as String? ??
          json['photoPath'] as String?,
    );
  }
}

class _LikeRecord {
  final String userId;
  final String name;
  final String role;
  final String number;
  final DateTime createdAt;

  const _LikeRecord({
    required this.userId,
    required this.name,
    required this.role,
    required this.number,
    required this.createdAt,
  });

  factory _LikeRecord.fromAuthor(_InfoAuthor author) {
    final id =
        author.user?.idUser.trim().isNotEmpty == true
            ? author.user!.idUser.trim()
            : 'guest_${author.name.trim().toLowerCase()}';

    return _LikeRecord(
      userId: id,
      name: author.name.trim().isEmpty ? 'Pengguna' : author.name.trim(),
      role: author.role.trim().isEmpty ? 'warga' : author.role.trim(),
      number: author.number.trim(),
      createdAt: DateTime.now(),
    );
  }

  factory _LikeRecord.fromJson(Map<String, dynamic> json) {
    return _LikeRecord(
      userId: json['userId'] as String? ?? '',
      name: json['name'] as String? ?? 'Pengguna',
      role: json['role'] as String? ?? 'warga',
      number: json['number'] as String? ?? '',
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'name': name,
      'role': role,
      'number': number,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}

class _CommentRecord {
  final String id;
  final String authorId;
  final String authorName;
  final String authorRole;
  final String authorNumber;
  final String message;
  final DateTime createdAt;

  const _CommentRecord({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.authorRole,
    required this.authorNumber,
    required this.message,
    required this.createdAt,
  });

  factory _CommentRecord.fromAuthor({
    required _InfoAuthor author,
    required String message,
  }) {
    final id =
        author.user?.idUser.trim().isNotEmpty == true
            ? author.user!.idUser.trim()
            : 'guest_${author.name.trim().toLowerCase()}';

    final now = DateTime.now();

    return _CommentRecord(
      id: 'comment_${now.microsecondsSinceEpoch}',
      authorId: id,
      authorName: author.name.trim().isEmpty ? 'Pengguna' : author.name.trim(),
      authorRole: author.role.trim().isEmpty ? 'warga' : author.role.trim(),
      authorNumber: author.number.trim(),
      message: message.trim(),
      createdAt: now,
    );
  }

  factory _CommentRecord.fromLegacyText(String rawText) {
    final now = DateTime.now();
    final separatorIndex = rawText.indexOf(':');

    if (separatorIndex <= 0) {
      return _CommentRecord(
        id: 'legacy_${now.microsecondsSinceEpoch}',
        authorId: 'legacy',
        authorName: 'Pengguna',
        authorRole: 'warga',
        authorNumber: '',
        message: rawText.trim(),
        createdAt: now,
      );
    }

    final rawAuthor = rawText.substring(0, separatorIndex).trim();
    final message = rawText.substring(separatorIndex + 1).trim();

    return _CommentRecord(
      id: 'legacy_${now.microsecondsSinceEpoch}',
      authorId: 'legacy',
      authorName: rawAuthor.isEmpty ? 'Pengguna' : rawAuthor,
      authorRole: rawAuthor.toLowerCase().contains('ketua') ? 'ketua' : 'warga',
      authorNumber: '',
      message: message,
      createdAt: now,
    );
  }

  factory _CommentRecord.fromJson(Map<String, dynamic> json) {
    return _CommentRecord(
      id:
          json['id'] as String? ??
          'comment_${DateTime.now().microsecondsSinceEpoch}',
      authorId: json['authorId'] as String? ?? '',
      authorName: json['authorName'] as String? ?? 'Pengguna',
      authorRole: json['authorRole'] as String? ?? 'warga',
      authorNumber: json['authorNumber'] as String? ?? '',
      message: json['message'] as String? ?? '',
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'authorId': authorId,
      'authorName': authorName,
      'authorRole': authorRole,
      'authorNumber': authorNumber,
      'message': message,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}

class _HomeInformasiCard extends StatelessWidget {
  final InformasiItem item;
  final String? profilePhotoPath;
  final bool isKetuaPost;
  final bool isLiked;
  final int likeCount;
  final int commentCount;
  final VoidCallback onLike;
  final VoidCallback onComment;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _HomeInformasiCard({
    required this.item,
    required this.profilePhotoPath,
    required this.isKetuaPost,
    required this.isLiked,
    required this.likeCount,
    required this.commentCount,
    required this.onLike,
    required this.onComment,
    required this.onEdit,
    required this.onDelete,
  });

  List<BoxShadow> _softShadow() {
    return [
      BoxShadow(
        color: Colors.black.withOpacity(0.08),
        blurRadius: 14,
        offset: const Offset(0, 4),
      ),
    ];
  }

  double _scale(BuildContext context) {
    final width = MediaQuery.of(context).size.width;

    if (width < 360) return 0.90;
    if (width < 390) return 0.95;
    if (width < 430) return 1.00;
    if (width < 600) return 1.06;

    return 1.10;
  }

  TextStyle _style(
    BuildContext context, {
    required double size,
    required FontWeight weight,
    required Color color,
    double height = 1.2,
  }) {
    return TextStyle(
      fontFamily: HomePage.appFont,
      fontSize: size * _scale(context),
      fontWeight: weight,
      color: color,
      height: height,
    );
  }

  bool get _hasNetworkImage {
    final url = item.imageUrl;
    return url != null && url.trim().isNotEmpty;
  }

  bool get _hasLocalImage {
    final path = item.localImagePath;
    return path != null && path.trim().isNotEmpty;
  }

  bool get _hasVoice {
    final path = item.voicePath;
    return path != null && path.trim().isNotEmpty;
  }

  bool get _hasVideo {
    final path = item.videoPath;
    return path != null && path.trim().isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    final small = MediaQuery.of(context).size.width < 380;

    final likeColor = isLiked ? HomePage.primaryRed : HomePage.textGrey;
    final commentColor =
        commentCount > 0 ? HomePage.primaryRed : HomePage.textGrey;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(small ? 13 : 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: _softShadow(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _ProfileAvatar(
                size: small ? 42 : 46,
                photoPath: profilePhotoPath ?? item.profilePhotoPath,
                isKetua: isKetuaPost,
                backgroundColor: HomePage.primaryRed,
                iconColor: Colors.white,
                iconSize: 25,
              ),
              SizedBox(width: small ? 10 : 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _style(
                        context,
                        size: 13,
                        weight: FontWeight.w700,
                        color: HomePage.textDark,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${item.number} • ${item.time}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _style(
                        context,
                        size: 10.5,
                        weight: FontWeight.w500,
                        color: HomePage.textGrey,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                padding: EdgeInsets.zero,
                icon: const Icon(
                  Icons.more_vert_rounded,
                  color: HomePage.textGrey,
                ),
                onSelected: (value) {
                  if (value == 'edit') {
                    onEdit();
                  } else if (value == 'delete') {
                    onDelete();
                  }
                },
                itemBuilder: (context) {
                  return const [
                    PopupMenuItem<String>(value: 'edit', child: Text('Edit')),
                    PopupMenuItem<String>(
                      value: 'delete',
                      child: Text('Hapus'),
                    ),
                  ];
                },
              ),
            ],
          ),
          if (item.content.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              item.content,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: _style(
                context,
                size: 12.5,
                weight: FontWeight.w500,
                color: HomePage.textDark,
                height: 1.45,
              ),
            ),
          ],
          if (_hasNetworkImage || _hasLocalImage) ...[
            const SizedBox(height: 12),
            _FullImagePreview(
              imageUrl: item.imageUrl,
              localImagePath: item.localImagePath,
            ),
          ],
          if (_hasVideo) ...[
            const SizedBox(height: 12),
            _VideoPreview(videoPath: item.videoPath!),
          ],
          if (_hasVoice) ...[
            const SizedBox(height: 12),
            _VoiceNotePreview(voicePath: item.voicePath!),
          ],
          const SizedBox(height: 12),
          Container(height: 1, color: HomePage.borderGrey.withOpacity(0.45)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: onLike,
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          isLiked
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          size: 20,
                          color: likeColor,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '$likeCount Like',
                          style: _style(
                            context,
                            size: 11.5,
                            weight: FontWeight.w700,
                            color: likeColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Container(
                width: 1,
                height: 24,
                color: HomePage.borderGrey.withOpacity(0.55),
              ),
              Expanded(
                child: InkWell(
                  onTap: onComment,
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          commentCount > 0
                              ? Icons.mode_comment_rounded
                              : Icons.mode_comment_outlined,
                          size: 19,
                          color: commentColor,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '$commentCount Komentar',
                          style: _style(
                            context,
                            size: 11.5,
                            weight: FontWeight.w700,
                            color: commentColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FullImagePreview extends StatelessWidget {
  final String? imageUrl;
  final String? localImagePath;

  const _FullImagePreview({
    required this.imageUrl,
    required this.localImagePath,
  });

  bool get _hasLocalImage {
    return localImagePath != null && localImagePath!.trim().isNotEmpty;
  }

  bool get _hasNetworkImage {
    return imageUrl != null && imageUrl!.trim().isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    Widget image;

    if (_hasLocalImage) {
      image = Image.file(
        File(localImagePath!),
        width: double.infinity,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) {
          return const _MediaError(text: 'Foto tidak bisa ditampilkan');
        },
      );
    } else if (_hasNetworkImage) {
      image = Image.network(
        imageUrl!,
        width: double.infinity,
        fit: BoxFit.contain,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;

          return const SizedBox(
            height: 180,
            child: Center(
              child: CircularProgressIndicator(
                color: HomePage.primaryRed,
                strokeWidth: 2,
              ),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) {
          return const _MediaError(text: 'Foto tidak bisa ditampilkan');
        },
      );
    } else {
      image = const _MediaError(text: 'Foto tidak tersedia');
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        color: HomePage.backgroundGrey,
        child: image,
      ),
    );
  }
}

class _VideoPreview extends StatefulWidget {
  final String videoPath;

  const _VideoPreview({required this.videoPath});

  @override
  State<_VideoPreview> createState() => _VideoPreviewState();
}

class _VideoPreviewState extends State<_VideoPreview> {
  VideoPlayerController? _controller;
  bool _isLoading = true;
  bool _hasError = false;

  bool get _isNetworkVideo {
    return widget.videoPath.startsWith('http://') ||
        widget.videoPath.startsWith('https://');
  }

  @override
  void initState() {
    super.initState();
    _initVideo();
  }

  Future<void> _initVideo() async {
    try {
      final controller =
          _isNetworkVideo
              ? VideoPlayerController.networkUrl(Uri.parse(widget.videoPath))
              : VideoPlayerController.file(File(widget.videoPath));

      _controller = controller;

      await controller.initialize();
      await controller.setLooping(false);

      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _hasError = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _hasError = true;
      });
    }
  }

  void _togglePlay() {
    final controller = _controller;

    if (controller == null || !controller.value.isInitialized) return;

    setState(() {
      if (controller.value.isPlaying) {
        controller.pause();
      } else {
        controller.play();
      }
    });
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const _MediaLoading(text: 'Memuat video...');
    }

    if (_hasError || _controller == null || !_controller!.value.isInitialized) {
      return const _MediaError(text: 'Video tidak bisa ditampilkan');
    }

    final controller = _controller!;
    final aspectRatio =
        controller.value.aspectRatio <= 0
            ? 16 / 9
            : controller.value.aspectRatio;

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        color: Colors.black,
        child: AspectRatio(
          aspectRatio: aspectRatio,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(child: VideoPlayer(controller)),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: _togglePlay,
                  borderRadius: BorderRadius.circular(99),
                  child: Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.90),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      controller.value.isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      color: HomePage.primaryRed,
                      size: 38,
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
}

class _VoiceNotePreview extends StatefulWidget {
  final String voicePath;

  const _VoiceNotePreview({required this.voicePath});

  @override
  State<_VoiceNotePreview> createState() => _VoiceNotePreviewState();
}

class _VoiceNotePreviewState extends State<_VoiceNotePreview>
    with SingleTickerProviderStateMixin {
  final AudioPlayer _player = AudioPlayer();

  late final AnimationController _waveController;

  StreamSubscription<void>? _completeSub;

  bool _isPlaying = false;
  bool _hasError = false;

  bool get _isNetworkAudio {
    return widget.voicePath.startsWith('http://') ||
        widget.voicePath.startsWith('https://');
  }

  @override
  void initState() {
    super.initState();

    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );

    _completeSub = _player.onPlayerComplete.listen((_) {
      if (!mounted) return;

      _waveController.stop();
      _waveController.value = 0;

      setState(() {
        _isPlaying = false;
      });
    });
  }

  Future<void> _toggleAudio() async {
    try {
      if (_isPlaying) {
        await _player.pause();

        _waveController.stop();

        if (!mounted) return;

        setState(() {
          _isPlaying = false;
        });

        return;
      }

      if (_isNetworkAudio) {
        await _player.play(UrlSource(widget.voicePath));
      } else {
        await _player.play(DeviceFileSource(widget.voicePath));
      }

      _waveController.repeat();

      if (!mounted) return;

      setState(() {
        _isPlaying = true;
        _hasError = false;
      });
    } catch (_) {
      _waveController.stop();

      if (!mounted) return;

      setState(() {
        _hasError = true;
        _isPlaying = false;
      });
    }
  }

  @override
  void dispose() {
    _completeSub?.cancel();
    _waveController.dispose();
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final small = MediaQuery.of(context).size.width < 380;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: small ? 10 : 12,
        vertical: small ? 9 : 11,
      ),
      decoration: BoxDecoration(
        color: HomePage.primaryRed.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: HomePage.primaryRed.withOpacity(0.10),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          InkWell(
            onTap: _toggleAudio,
            borderRadius: BorderRadius.circular(99),
            child: Container(
              width: small ? 38 : 42,
              height: small ? 38 : 42,
              decoration: const BoxDecoration(
                color: HomePage.primaryRed,
                shape: BoxShape.circle,
              ),
              child: Icon(
                _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                color: Colors.white,
                size: small ? 23 : 26,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: SizedBox(
              height: small ? 34 : 38,
              child: AnimatedBuilder(
                animation: _waveController,
                builder: (context, child) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: List.generate(small ? 24 : 32, (index) {
                      final phase =
                          (_waveController.value * math.pi * 2) +
                          (index * 0.55);

                      final basePattern = <double>[
                        0.22,
                        0.44,
                        0.68,
                        0.35,
                        0.82,
                        0.50,
                        0.95,
                        0.40,
                        0.28,
                        0.74,
                        0.56,
                        0.88,
                      ];

                      final staticLevel =
                          basePattern[index % basePattern.length];

                      final motion =
                          _isPlaying ? (math.sin(phase).abs() * 0.55) : 0.0;

                      final level =
                          _isPlaying
                              ? (staticLevel * 0.45) + motion
                              : staticLevel;

                      final maxHeight = small ? 32.0 : 36.0;
                      const minHeight = 6.0;

                      final barHeight =
                          minHeight +
                          ((maxHeight - minHeight) * level).clamp(
                            0.0,
                            maxHeight,
                          );

                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 1.2),
                          child: Align(
                            alignment: Alignment.center,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 90),
                              height: barHeight,
                              decoration: BoxDecoration(
                                color:
                                    _hasError
                                        ? HomePage.textGrey
                                        : HomePage.primaryRed.withOpacity(
                                          _isPlaying ? 0.88 : 0.58,
                                        ),
                                borderRadius: BorderRadius.circular(99),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  );
                },
              ),
            ),
          ),
          const SizedBox(width: 10),
          Icon(
            Icons.mic_rounded,
            color: _hasError ? HomePage.textGrey : HomePage.primaryRed,
            size: small ? 21 : 23,
          ),
        ],
      ),
    );
  }
}

class _MediaLoading extends StatelessWidget {
  final String text;

  const _MediaLoading({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 180,
      width: double.infinity,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: HomePage.backgroundGrey,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const CircularProgressIndicator(
        color: HomePage.primaryRed,
        strokeWidth: 2,
      ),
    );
  }
}

class _MediaError extends StatelessWidget {
  final String text;

  const _MediaError({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 160,
      width: double.infinity,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: HomePage.backgroundGrey,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontFamily: HomePage.appFont,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: HomePage.textGrey,
        ),
      ),
    );
  }
}

class _CommentBottomSheet extends StatefulWidget {
  final InformasiItem item;
  final List<_CommentRecord> comments;
  final String currentAuthorName;
  final String currentAuthorNumber;

  const _CommentBottomSheet({
    required this.item,
    required this.comments,
    required this.currentAuthorName,
    required this.currentAuthorNumber,
  });

  @override
  State<_CommentBottomSheet> createState() => _CommentBottomSheetState();
}

class _CommentBottomSheetState extends State<_CommentBottomSheet> {
  final TextEditingController _controller = TextEditingController();

  Timer? _timer;

  @override
  void initState() {
    super.initState();

    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (!mounted) return;
      setState(() {});
    });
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

  double _scale(BuildContext context) {
    final width = MediaQuery.of(context).size.width;

    if (width < 360) return 0.90;
    if (width < 390) return 0.95;
    if (width < 430) return 1.00;
    if (width < 600) return 1.06;

    return 1.10;
  }

  double _horizontalPadding(BuildContext context) {
    final width = MediaQuery.of(context).size.width;

    if (width < 360) return 14;
    if (width < 430) return 18;
    if (width < 600) return 22;

    return 28;
  }

  TextStyle _style(
    BuildContext context, {
    required double size,
    required FontWeight weight,
    required Color color,
    double height = 1.2,
  }) {
    return TextStyle(
      fontFamily: HomePage.appFont,
      fontSize: size * _scale(context),
      fontWeight: weight,
      color: color,
      height: height,
    );
  }

  void _sendComment() {
    final text = _controller.text.trim();

    if (text.isEmpty) return;

    Navigator.pop(context, text);
  }

  String _roleLabel(String role) {
    final value = role.toLowerCase();

    if (value == 'ketua') {
      return 'Ketua RT';
    }

    return 'Warga';
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final comments = List<_CommentRecord>.from(widget.comments);

    comments.sort((a, b) => a.createdAt.compareTo(b.createdAt));

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.86,
        ),
        width: double.infinity,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              _horizontalPadding(context),
              16,
              _horizontalPadding(context),
              18,
            ),
            child: Column(
              children: [
                Container(
                  width: 42,
                  height: 5,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD1D5DB),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Komentar',
                        style: _style(
                          context,
                          size: 17,
                          weight: FontWeight.w700,
                          color: HomePage.textDark,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: HomePage.primaryRed.withOpacity(0.10),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        '${comments.length} komentar',
                        style: _style(
                          context,
                          size: 11,
                          weight: FontWeight.w700,
                          color: HomePage.primaryRed,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    widget.item.content,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: _style(
                      context,
                      size: 12,
                      weight: FontWeight.w500,
                      color: HomePage.textGrey,
                      height: 1.4,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child:
                      comments.isEmpty
                          ? Center(
                            child: Text(
                              'Belum ada komentar',
                              style: _style(
                                context,
                                size: 12,
                                weight: FontWeight.w600,
                                color: HomePage.textGrey,
                              ),
                            ),
                          )
                          : ListView.separated(
                            physics: const BouncingScrollPhysics(),
                            itemCount: comments.length,
                            separatorBuilder: (context, index) {
                              return const SizedBox(height: 10);
                            },
                            itemBuilder: (context, index) {
                              final comment = comments[index];
                              final time = InformasiItem.formatRelativeTime(
                                comment.createdAt,
                              );

                              return Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: HomePage.backgroundGrey,
                                  borderRadius: BorderRadius.circular(14),
                                  boxShadow: _softShadow(),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      width: 38,
                                      height: 38,
                                      decoration: const BoxDecoration(
                                        color: HomePage.primaryRed,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        comment.authorRole.toLowerCase() ==
                                                'ketua'
                                            ? Icons.admin_panel_settings_rounded
                                            : Icons.person_rounded,
                                        color: Colors.white,
                                        size: 21,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  comment.authorName,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: _style(
                                                    context,
                                                    size: 11.5,
                                                    weight: FontWeight.w700,
                                                    color: HomePage.textDark,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              Text(
                                                time,
                                                style: _style(
                                                  context,
                                                  size: 9.5,
                                                  weight: FontWeight.w500,
                                                  color: HomePage.textGrey,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            comment.authorNumber.trim().isEmpty
                                                ? _roleLabel(comment.authorRole)
                                                : '${_roleLabel(comment.authorRole)} • ${comment.authorNumber}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: _style(
                                              context,
                                              size: 9.5,
                                              weight: FontWeight.w500,
                                              color: HomePage.textGrey,
                                            ),
                                          ),
                                          const SizedBox(height: 5),
                                          Text(
                                            comment.message,
                                            style: _style(
                                              context,
                                              size: 12,
                                              weight: FontWeight.w500,
                                              color: HomePage.textDark,
                                              height: 1.35,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    'Komentar sebagai ${widget.currentAuthorName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _style(
                      context,
                      size: 10.5,
                      weight: FontWeight.w500,
                      color: HomePage.textGrey,
                    ),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: HomePage.backgroundGrey,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: _softShadow(),
                        ),
                        child: TextField(
                          controller: _controller,
                          minLines: 1,
                          maxLines: 3,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _sendComment(),
                          decoration: InputDecoration(
                            hintText: 'Tulis komentar...',
                            hintStyle: _style(
                              context,
                              size: 12,
                              weight: FontWeight.w500,
                              color: HomePage.textGrey,
                            ),
                            filled: true,
                            fillColor: HomePage.backgroundGrey,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          style: _style(
                            context,
                            size: 12.5,
                            weight: FontWeight.w500,
                            color: HomePage.textDark,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    InkWell(
                      onTap: _sendComment,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: HomePage.primaryRed,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: HomePage.primaryRed.withOpacity(0.24),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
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
            color: active ? HomePage.primaryRed : const Color(0xFF9E9E9E),
            size: small ? 20 : 22,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: HomePage.appFont,
              color: active ? HomePage.primaryRed : const Color(0xFF9E9E9E),
              fontSize: small ? 9.5 : 10.5,
              fontWeight: active ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
