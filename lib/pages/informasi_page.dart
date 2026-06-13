// informasi_page.dart
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

import 'iuran_page.dart';
import 'pengaturan_page.dart';
import 'tambah_informasi_page.dart';
import '../services/chat_services.dart';

class InformasiItem {
  final String? authorId;
  final String name;
  final String number;
  final String? profilePhotoPath;
  final DateTime createdAt;
  final String content;
  final String? imageUrl;
  final String? localImagePath;
  final String? voicePath;
  final String? videoPath;

  InformasiItem({
    this.authorId,
    required this.name,
    required this.number,
    this.profilePhotoPath,
    String? time,
    required this.content,
    DateTime? createdAt,
    this.imageUrl,
    this.localImagePath,
    this.voicePath,
    this.videoPath,
  }) : createdAt = createdAt ?? _createdAtFromLegacyTime(time);

  String get time {
    return formatRelativeTime(createdAt);
  }

  static String formatRelativeTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.isNegative || difference.inSeconds < 60) {
      return 'Baru saja';
    }

    if (difference.inMinutes < 60) {
      return '${difference.inMinutes} menit yang lalu';
    }

    if (difference.inHours < 24) {
      return '${difference.inHours} jam yang lalu';
    }

    if (difference.inDays < 7) {
      return '${difference.inDays} hari yang lalu';
    }

    if (difference.inDays < 30) {
      final weeks = (difference.inDays / 7).floor();
      return '$weeks minggu yang lalu';
    }

    if (difference.inDays < 365) {
      final months = (difference.inDays / 30).floor();
      return '$months bulan yang lalu';
    }

    final years = (difference.inDays / 365).floor();
    return '$years tahun yang lalu';
  }

  static DateTime _createdAtFromLegacyTime(String? rawTime) {
    final now = DateTime.now();
    final timeText = (rawTime ?? '').trim().toLowerCase();

    if (timeText.isEmpty || timeText.contains('baru')) {
      return now;
    }

    final numberMatch = RegExp(r'\d+').firstMatch(timeText);
    final amount = int.tryParse(numberMatch?.group(0) ?? '') ?? 0;

    if (amount <= 0) {
      return now;
    }

    if (timeText.contains('menit')) {
      return now.subtract(Duration(minutes: amount));
    }

    if (timeText.contains('jam')) {
      return now.subtract(Duration(hours: amount));
    }

    if (timeText.contains('hari')) {
      return now.subtract(Duration(days: amount));
    }

    if (timeText.contains('minggu')) {
      return now.subtract(Duration(days: amount * 7));
    }

    if (timeText.contains('bulan')) {
      return now.subtract(Duration(days: amount * 30));
    }

    if (timeText.contains('tahun')) {
      return now.subtract(Duration(days: amount * 365));
    }

    return now;
  }

  bool get hasImage {
    return (imageUrl != null && imageUrl!.trim().isNotEmpty) ||
        (localImagePath != null && localImagePath!.trim().isNotEmpty);
  }

  bool get hasVoice {
    return voicePath != null && voicePath!.trim().isNotEmpty;
  }

  bool get hasVideo {
    return videoPath != null && videoPath!.trim().isNotEmpty;
  }

  Map<String, dynamic> toJson() {
    return {
      'authorId': authorId,
      'idUser': authorId,
      'name': name,
      'number': number,
      'profilePhotoPath': profilePhotoPath,
      'fotoProfil': profilePhotoPath,
      'photoPath': profilePhotoPath,
      'time': time,
      'createdAt': createdAt.toIso8601String(),
      'content': content,
      'imageUrl': imageUrl,
      'localImagePath': localImagePath,
      'voicePath': voicePath,
      'videoPath': videoPath,
    };
  }

  factory InformasiItem.fromJson(Map<String, dynamic> json) {
    final rawCreatedAt = json['createdAt'] as String?;
    final parsedCreatedAt =
        rawCreatedAt == null ? null : DateTime.tryParse(rawCreatedAt);

    return InformasiItem(
      authorId: json['authorId'] as String? ?? json['idUser'] as String?,
      name: json['name'] as String? ?? 'Pengguna',
      number: json['number'] as String? ?? 'No: -',
      profilePhotoPath:
          json['profilePhotoPath'] as String? ??
          json['fotoProfil'] as String? ??
          json['photoPath'] as String?,
      createdAt:
          parsedCreatedAt ??
          _createdAtFromLegacyTime(json['time'] as String? ?? 'Baru saja'),
      content: json['content'] as String? ?? '',
      imageUrl: json['imageUrl'] as String?,
      localImagePath:
          json['localImagePath'] as String? ?? json['imagePath'] as String?,
      voicePath: json['voicePath'] as String?,
      videoPath: json['videoPath'] as String?,
    );
  }
}

class InformasiStorage {
  static const String _storageKey = 'informasi_items_v1';

  static List<InformasiItem> get defaultItems {
    final twoHoursAgo = DateTime.now().subtract(const Duration(hours: 2));

    return [
      InformasiItem(
        authorId: 'warga_a',
        name: 'Ayu Lestari',
        number: 'Nomor: 12 RT:03 RW:012',
        createdAt: twoHoursAgo,
        content: 'Di Pos RT ada seminar anak kampus',
        imageUrl:
            'https://images.unsplash.com/photo-1559027615-cd4628902d4a?auto=format&fit=crop&w=900&q=80',
      ),
      InformasiItem(
        name: 'Wahyudi',
        number: 'Nomor: 12 RT:03 RW:012',
        createdAt: twoHoursAgo,
        content: 'Di Pos RT ada seminar anak kampus',
      ),
    ];
  }

  static Future<List<InformasiItem>> loadItems() async {
    final prefs = await SharedPreferences.getInstance();

    if (!prefs.containsKey(_storageKey)) {
      final items = defaultItems;
      await saveItems(items);
      return items;
    }

    final rawData = prefs.getString(_storageKey);

    if (rawData == null || rawData.isEmpty) {
      return [];
    }

    try {
      final decoded = jsonDecode(rawData);

      if (decoded is! List) {
        return defaultItems;
      }

      return decoded.whereType<Map>().map((item) {
        return InformasiItem.fromJson(Map<String, dynamic>.from(item));
      }).toList();
    } catch (_) {
      return defaultItems;
    }
  }

  static Future<void> saveItems(List<InformasiItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(items.map((item) => item.toJson()).toList());

    await prefs.setString(_storageKey, encoded);
  }
}

class InformasiPage extends StatefulWidget {
  final List<InformasiItem>? initialItems;
  final ValueChanged<List<InformasiItem>>? onItemsChanged;

  const InformasiPage({super.key, this.initialItems, this.onItemsChanged});

  static const String appFont = 'Poppins';

  static const Color primaryRed = Color(0xFFEF2028);
  static const Color backgroundGrey = Color(0xFFF5F6FA);
  static const Color textDark = Color(0xFF111827);
  static const Color textGrey = Color(0xFF6B7280);
  static const Color borderGrey = Color(0xFFC9C9D9);

  @override
  State<InformasiPage> createState() => _InformasiPageState();
}

class _InformasiPageState extends State<InformasiPage>
    with WidgetsBindingObserver {
  static const String _profilesKey = 'pengaturan_profiles_v2';
  static const String _likeRecordsKey = 'informasi_like_records_v1';
  static const String _commentRecordsKey = 'informasi_comment_records_v1';

  late List<InformasiItem> _items;
  Timer? _relativeTimeTimer;

  ChatLoginUser? _loginUser;
  String _loginDisplayName = 'Pengguna';
  String _loginNumber = 'Status: Warga RT 03 RW 012';
  String? _loginPhotoPath;

  List<_SavedProfile> _savedProfiles = [];

  final Map<String, List<_LikeRecord>> _likes = {};
  final Map<String, List<_CommentRecord>> _comments = {};

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _items = List<InformasiItem>.from(
      widget.initialItems ?? InformasiStorage.defaultItems,
    );

    _loadLoginProfile();
    _loadInteractionState();

    _relativeTimeTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (!mounted) return;
      setState(() {});
    });

    if (widget.initialItems == null) {
      _loadSavedItems();
    }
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
      _loadLoginProfile();
      _loadSavedItems();
      _loadInteractionState();
    }
  }

  Future<void> _loadLoginProfile() async {
    final profiles = await _loadSavedProfiles();
    final author = await _resolveCurrentAuthor(profiles: profiles);

    if (!mounted) return;

    setState(() {
      _savedProfiles = profiles;
      _loginUser = author.user;
      _loginDisplayName = author.name;
      _loginNumber = author.number;
      _loginPhotoPath = author.photoPath;
    });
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

  Future<_InfoAuthor> _resolveCurrentAuthor({
    List<_SavedProfile>? profiles,
  }) async {
    final user = await ChatService.getLoginSession();

    if (user == null) {
      return const _InfoAuthor(
        user: null,
        id: null,
        name: 'Pengguna',
        role: 'warga',
        number: 'Status: Warga RT 03 RW 012',
        photoPath: null,
      );
    }

    final savedProfile = await _findSavedProfile(
      user.idUser,
      profiles: profiles,
    );

    if (savedProfile != null) {
      return _InfoAuthor(
        user: user,
        id: savedProfile.idUser,
        name: savedProfile.name,
        role: savedProfile.role,
        number: savedProfile.numberText,
        photoPath: savedProfile.profilePhotoPath,
      );
    }

    return _InfoAuthor(
      user: user,
      id: user.idUser,
      name: user.namaUser.trim().isEmpty ? 'Pengguna' : user.namaUser.trim(),
      role: user.role,
      number: _numberFromLoginUser(user),
      photoPath: null,
    );
  }

  Future<_SavedProfile?> _findSavedProfile(
    String idUser, {
    List<_SavedProfile>? profiles,
  }) async {
    final source = profiles ?? await _loadSavedProfiles();

    for (final profile in source) {
      if (profile.idUser.toLowerCase() == idUser.toLowerCase()) {
        return profile;
      }
    }

    return null;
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

  String? _stringValue(Map<String, dynamic> map, String key) {
    final value = map[key];

    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }

    return null;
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

  Future<void> _loadSavedItems() async {
    final items = await InformasiStorage.loadItems();

    if (!mounted) return;

    setState(() {
      _items = items;
    });
  }

  Future<void> _saveAndNotify() async {
    await InformasiStorage.saveItems(_items);
    widget.onItemsChanged?.call(List<InformasiItem>.from(_items));
  }

  Future<void> _loadInteractionState() async {
    final prefs = await SharedPreferences.getInstance();

    final rawLikes = prefs.getString(_likeRecordsKey);
    final rawComments = prefs.getString(_commentRecordsKey);
    final legacyRawComments = prefs.getString('informasi_comments_v2');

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
      if (rawComments != null && rawComments.trim().isNotEmpty) {
        final decoded = jsonDecode(rawComments);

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
                      .where((item) {
                        return item.message.trim().isNotEmpty;
                      })
                      .toList();
            }
          });
        }
      } else if (legacyRawComments != null &&
          legacyRawComments.trim().isNotEmpty) {
        final decoded = jsonDecode(legacyRawComments);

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
                      .where((item) {
                        return item.message.trim().isNotEmpty;
                      })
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

  Future<void> _saveInteractionState() async {
    final prefs = await SharedPreferences.getInstance();

    final encodedLikes = _likes.map((key, value) {
      return MapEntry(key, value.map((item) => item.toJson()).toList());
    });

    final encodedComments = _comments.map((key, value) {
      return MapEntry(key, value.map((item) => item.toJson()).toList());
    });

    await prefs.setString(_likeRecordsKey, jsonEncode(encodedLikes));
    await prefs.setString(_commentRecordsKey, jsonEncode(encodedComments));
  }

  String _itemKey(InformasiItem item) {
    return '${item.name}|${item.number}|${item.createdAt.toIso8601String()}|${item.content}';
  }

  String _activeUserId() {
    final user = _loginUser;

    if (user != null && user.idUser.trim().isNotEmpty) {
      return user.idUser.trim();
    }

    return 'guest_${_loginDisplayName.trim().toLowerCase()}';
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

  String? _likePreviewText(String key) {
    final records = List<_LikeRecord>.from(_likes[key] ?? <_LikeRecord>[]);

    if (records.isEmpty) return null;

    records.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final names = records.take(2).map((item) => item.name).toList();
    final latestTime = InformasiItem.formatRelativeTime(
      records.first.createdAt,
    );

    if (records.length == 1) {
      return 'Disukai oleh ${names.first} • $latestTime';
    }

    if (records.length == 2) {
      return 'Disukai oleh ${names[0]} dan ${names[1]} • $latestTime';
    }

    return 'Disukai oleh ${names[0]}, ${names[1]}, dan ${records.length - 2} lainnya • $latestTime';
  }

  Future<void> _toggleLike(String key) async {
    final profiles = await _loadSavedProfiles();
    final author = await _resolveCurrentAuthor(profiles: profiles);

    if (!mounted) return;

    final userId =
        author.user?.idUser.trim().isNotEmpty == true
            ? author.user!.idUser.trim()
            : 'guest_${author.name.trim().toLowerCase()}';

    setState(() {
      _savedProfiles = profiles;
      _loginUser = author.user;
      _loginDisplayName = author.name;
      _loginNumber = author.number;
      _loginPhotoPath = author.photoPath;

      final current = List<_LikeRecord>.from(_likes[key] ?? <_LikeRecord>[]);
      final index = current.indexWhere((item) => item.userId == userId);

      if (index == -1) {
        current.add(_LikeRecord.fromAuthor(author));
      } else {
        current.removeAt(index);
      }

      _likes[key] = current;
    });

    await _saveInteractionState();
  }

  Future<void> _openCommentSheet(InformasiItem item, String key) async {
    final profiles = await _loadSavedProfiles();
    final author = await _resolveCurrentAuthor(profiles: profiles);

    if (!mounted) return;

    setState(() {
      _savedProfiles = profiles;
      _loginUser = author.user;
      _loginDisplayName = author.name;
      _loginNumber = author.number;
      _loginPhotoPath = author.photoPath;
    });

    final newCommentText = await showModalBottomSheet<String>(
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
          currentAuthorPhotoPath: author.photoPath,
          profiles: profiles,
        );
      },
    );

    if (newCommentText == null || newCommentText.trim().isEmpty) return;

    final latestProfiles = await _loadSavedProfiles();
    final latestAuthor = await _resolveCurrentAuthor(profiles: latestProfiles);

    if (!mounted) return;

    setState(() {
      _savedProfiles = latestProfiles;
      _loginUser = latestAuthor.user;
      _loginDisplayName = latestAuthor.name;
      _loginNumber = latestAuthor.number;
      _loginPhotoPath = latestAuthor.photoPath;

      final current = List<_CommentRecord>.from(
        _comments[key] ?? <_CommentRecord>[],
      );

      current.add(
        _CommentRecord.fromAuthor(
          author: latestAuthor,
          message: newCommentText.trim(),
        ),
      );

      _comments[key] = current;
    });

    await _saveInteractionState();
  }

  Future<void> _editItem(int index) async {
    if (index < 0 || index >= _items.length) return;

    final oldItem = _items[index];
    final oldKey = _itemKey(oldItem);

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
      name: oldItem.name,
      number: oldItem.number,
      profilePhotoPath: _photoPathForItem(oldItem),
      createdAt: oldItem.createdAt,
      content: _stringValue(result, 'content') ?? '',
      imageUrl: _stringValue(result, 'imageUrl'),
      localImagePath:
          _stringValue(result, 'imagePath') ??
          _stringValue(result, 'localImagePath'),
      voicePath: _stringValue(result, 'voicePath'),
      videoPath: _stringValue(result, 'videoPath'),
    );

    final newKey = _itemKey(updatedItem);

    setState(() {
      _items[index] = updatedItem;

      if (oldKey != newKey) {
        _likes[newKey] = List<_LikeRecord>.from(_likes[oldKey] ?? []);
        _comments[newKey] = List<_CommentRecord>.from(_comments[oldKey] ?? []);

        _likes.remove(oldKey);
        _comments.remove(oldKey);
      }
    });

    await _saveAndNotify();
    await _saveInteractionState();
  }

  Future<void> _deleteItem(int index) async {
    if (index < 0 || index >= _items.length) return;

    final itemKey = _itemKey(_items[index]);

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text(
            'Hapus Informasi?',
            style: TextStyle(
              fontFamily: InformasiPage.appFont,
              fontWeight: FontWeight.w600,
            ),
          ),
          content: const Text(
            'Informasi ini akan dihapus dari daftar.',
            style: TextStyle(fontFamily: InformasiPage.appFont),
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
                style: TextStyle(color: InformasiPage.primaryRed),
              ),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    setState(() {
      _items.removeAt(index);
      _likes.remove(itemKey);
      _comments.remove(itemKey);
    });

    await _saveAndNotify();
    await _saveInteractionState();
  }

  void _closePage() {
    Navigator.pop<List<InformasiItem>>(
      context,
      List<InformasiItem>.from(_items),
    );
  }

  Future<void> _openTambahInformasiPage() async {
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(builder: (_) => const TambahInformasiPage()),
    );

    if (result == null) return;

    final profiles = await _loadSavedProfiles();
    final author = await _resolveCurrentAuthor(profiles: profiles);

    if (!mounted) return;

    setState(() {
      _savedProfiles = profiles;
      _loginUser = author.user;
      _loginDisplayName = author.name;
      _loginNumber = author.number;
      _loginPhotoPath = author.photoPath;
    });

    final newItem = InformasiItem(
      authorId: author.id,
      name: author.name,
      number: author.number,
      profilePhotoPath: author.photoPath,
      createdAt: DateTime.now(),
      content: _stringValue(result, 'content') ?? '',
      imageUrl: _stringValue(result, 'imageUrl'),
      localImagePath:
          _stringValue(result, 'imagePath') ??
          _stringValue(result, 'localImagePath'),
      voicePath: _stringValue(result, 'voicePath'),
      videoPath: _stringValue(result, 'videoPath'),
    );

    setState(() {
      _items.insert(0, newItem);
    });

    await _saveAndNotify();
  }

  Future<void> _openBerandaPage() async {
    await _saveAndNotify();

    if (!mounted) return;

    Navigator.popUntil(context, (route) => route.isFirst);
  }

  Future<void> _openIuranPage() async {
    await _saveAndNotify();

    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const IuranPage()),
    );
  }

  Future<void> _openPengaturanPage() async {
    await _saveAndNotify();

    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const PengaturanPage()),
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
    double height = 1.25,
  }) {
    return TextStyle(
      fontFamily: InformasiPage.appFont,
      fontSize: _font(context, size),
      fontWeight: weight,
      color: color,
      height: height,
    );
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        _closePage();
        return false;
      },
      child: Theme(
        data: Theme.of(context).copyWith(
          textTheme: Theme.of(
            context,
          ).textTheme.apply(fontFamily: InformasiPage.appFont),
        ),
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          value: const SystemUiOverlayStyle(
            statusBarColor: InformasiPage.primaryRed,
            statusBarIconBrightness: Brightness.light,
            systemNavigationBarColor: Colors.white,
            systemNavigationBarIconBrightness: Brightness.dark,
          ),
          child: Scaffold(
            backgroundColor: InformasiPage.backgroundGrey,
            appBar: AppBar(
              backgroundColor: InformasiPage.primaryRed,
              elevation: 0,
              centerTitle: true,
              toolbarHeight: _isSmall(context) ? 56 : 62,
              leading: IconButton(
                onPressed: _closePage,
                icon: Icon(
                  Icons.arrow_back_rounded,
                  color: Colors.white,
                  size: _isSmall(context) ? 23 : 25,
                ),
              ),
              title: Text(
                'Informasi',
                style: _textStyle(
                  context,
                  size: 17,
                  weight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              actions: [
                Padding(
                  padding: EdgeInsets.only(right: _isSmall(context) ? 8 : 12),
                  child: IconButton(
                    tooltip: 'Tambah Informasi',
                    onPressed: _openTambahInformasiPage,
                    icon: Icon(
                      Icons.add_circle_rounded,
                      color: Colors.white,
                      size: _isSmall(context) ? 27 : 30,
                    ),
                  ),
                ),
              ],
            ),
            body: SafeArea(
              top: false,
              bottom: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: _maxContentWidth(context),
                  ),
                  child: Column(
                    children: [
                      _activeAccountBar(context),
                      Expanded(
                        child:
                            _items.isEmpty
                                ? Center(
                                  child: Text(
                                    'Belum ada informasi',
                                    style: _textStyle(
                                      context,
                                      size: 13,
                                      weight: FontWeight.w500,
                                      color: InformasiPage.textGrey,
                                    ),
                                  ),
                                )
                                : ListView.separated(
                                  physics: const BouncingScrollPhysics(),
                                  padding: EdgeInsets.fromLTRB(
                                    _horizontalPadding(context),
                                    _isSmall(context) ? 14 : 16,
                                    _horizontalPadding(context),
                                    110 +
                                        MediaQuery.of(
                                          context,
                                        ).viewPadding.bottom,
                                  ),
                                  itemCount: _items.length,
                                  separatorBuilder:
                                      (_, __) => SizedBox(
                                        height: _isSmall(context) ? 12 : 14,
                                      ),
                                  itemBuilder: (context, index) {
                                    final item = _items[index];
                                    final key = _itemKey(item);

                                    return InformasiCard(
                                      item: item,
                                      profilePhotoPath: _photoPathForItem(item),
                                      isLiked: _isLiked(key),
                                      likeCount: _getLikeCount(key),
                                      commentCount: _getCommentCount(key),
                                      likePreviewText: _likePreviewText(key),
                                      onLike: () => _toggleLike(key),
                                      onComment:
                                          () => _openCommentSheet(item, key),
                                      onEdit: () => _editItem(index),
                                      onDelete: () => _deleteItem(index),
                                    );
                                  },
                                ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            bottomNavigationBar: _bottomNav(context),
          ),
        ),
      ),
    );
  }

  Widget _activeAccountBar(BuildContext context) {
    final role = _loginUser?.role.toLowerCase() ?? '';

    return Container(
      width: double.infinity,
      margin: EdgeInsets.fromLTRB(
        _horizontalPadding(context),
        _isSmall(context) ? 14 : 18,
        _horizontalPadding(context),
        0,
      ),
      padding: EdgeInsets.symmetric(
        horizontal: _isSmall(context) ? 12 : 14,
        vertical: _isSmall(context) ? 10 : 11,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.07),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          _ProfileAvatar(
            size: _isSmall(context) ? 36 : 40,
            photoPath: _loginPhotoPath,
            isKetua: role == 'ketua' || _loginUser?.idUser == 'ketua',
            backgroundColor: InformasiPage.primaryRed,
            iconColor: Colors.white,
            iconSize: _isSmall(context) ? 20 : 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Posting sebagai $_loginDisplayName',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _textStyle(
                    context,
                    size: 11.8,
                    weight: FontWeight.w700,
                    color: InformasiPage.textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _loginNumber,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _textStyle(
                    context,
                    size: 10,
                    weight: FontWeight.w500,
                    color: InformasiPage.textGrey,
                  ),
                ),
              ],
            ),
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
              child: _BottomNavItem(
                icon: Icons.house_rounded,
                label: 'Beranda',
                active: false,
                onTap: _openBerandaPage,
              ),
            ),
            Expanded(
              child: _BottomNavItem(
                icon: Icons.handshake_rounded,
                label: 'Iuran',
                active: false,
                onTap: _openIuranPage,
              ),
            ),
            Expanded(
              child: _BottomNavItem(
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

class _InfoAuthor {
  final ChatLoginUser? user;
  final String? id;
  final String name;
  final String role;
  final String number;
  final String? photoPath;

  const _InfoAuthor({
    required this.user,
    required this.id,
    required this.name,
    required this.role,
    required this.number,
    required this.photoPath,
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
  final String? authorPhotoPath;
  final String message;
  final DateTime createdAt;

  const _CommentRecord({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.authorRole,
    required this.authorNumber,
    required this.authorPhotoPath,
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
      authorPhotoPath: author.photoPath,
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
        authorPhotoPath: null,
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
      authorPhotoPath: null,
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
      authorPhotoPath:
          json['authorPhotoPath'] as String? ??
          json['profilePhotoPath'] as String? ??
          json['fotoProfil'] as String? ??
          json['photoPath'] as String?,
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
      'authorPhotoPath': authorPhotoPath,
      'profilePhotoPath': authorPhotoPath,
      'message': message,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}

class InformasiCard extends StatelessWidget {
  final InformasiItem item;
  final String? profilePhotoPath;
  final bool compact;
  final bool isLiked;
  final int likeCount;
  final int commentCount;
  final String? likePreviewText;
  final VoidCallback? onLike;
  final VoidCallback? onComment;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const InformasiCard({
    super.key,
    required this.item,
    this.profilePhotoPath,
    this.compact = false,
    this.isLiked = false,
    this.likeCount = 0,
    this.commentCount = 0,
    this.likePreviewText,
    this.onLike,
    this.onComment,
    this.onEdit,
    this.onDelete,
  });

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
      fontFamily: InformasiPage.appFont,
      fontSize: size * _scale(context),
      fontWeight: weight,
      color: color,
      height: height,
    );
  }

  List<BoxShadow> _cardShadow() {
    return [
      BoxShadow(
        color: Colors.black.withOpacity(0.08),
        blurRadius: 14,
        offset: const Offset(0, 4),
      ),
    ];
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

  bool get _isKetuaPost {
    final authorId = item.authorId?.toLowerCase() ?? '';
    final number = item.number.toLowerCase();

    return authorId == 'ketua' || number.contains('ketua');
  }

  @override
  Widget build(BuildContext context) {
    final small = MediaQuery.of(context).size.width < 380;

    final likeColor =
        isLiked ? InformasiPage.primaryRed : InformasiPage.textGrey;
    final commentColor =
        commentCount > 0 ? InformasiPage.primaryRed : InformasiPage.textGrey;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(small ? 13 : 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: _cardShadow(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _ProfileAvatar(
                size: small ? 42 : 46,
                photoPath: profilePhotoPath ?? item.profilePhotoPath,
                isKetua: _isKetuaPost,
                backgroundColor: InformasiPage.primaryRed,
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
                        color: InformasiPage.textDark,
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
                        color: InformasiPage.textGrey,
                      ),
                    ),
                  ],
                ),
              ),
              if (onEdit != null || onDelete != null)
                PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  icon: const Icon(
                    Icons.more_vert_rounded,
                    color: InformasiPage.textGrey,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  onSelected: (value) {
                    if (value == 'edit') {
                      onEdit?.call();
                    } else if (value == 'delete') {
                      onDelete?.call();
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
              maxLines: compact ? 4 : null,
              overflow: compact ? TextOverflow.ellipsis : null,
              style: _style(
                context,
                size: 12.5,
                weight: FontWeight.w500,
                color: InformasiPage.textDark,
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
          Container(
            height: 1,
            color: InformasiPage.borderGrey.withOpacity(0.35),
          ),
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
                color: InformasiPage.borderGrey.withOpacity(0.45),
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
          if (likePreviewText != null &&
              likePreviewText!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            _PreviewLine(
              icon: Icons.favorite_rounded,
              text: likePreviewText!,
              color: InformasiPage.primaryRed,
            ),
          ],
        ],
      ),
    );
  }
}

class _PreviewLine extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;

  const _PreviewLine({
    required this.icon,
    required this.text,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final small = MediaQuery.of(context).size.width < 380;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: small ? 15 : 16, color: color),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: InformasiPage.appFont,
              fontSize: small ? 10.5 : 11,
              fontWeight: FontWeight.w500,
              color: InformasiPage.textGrey,
              height: 1.35,
            ),
          ),
        ),
      ],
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
                color: InformasiPage.primaryRed,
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
        color: InformasiPage.backgroundGrey,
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

  Future<void> _togglePlay() async {
    final controller = _controller;

    if (controller == null || !controller.value.isInitialized) return;

    if (controller.value.isPlaying) {
      await controller.pause();
    } else {
      if (controller.value.position >= controller.value.duration) {
        await controller.seekTo(Duration.zero);
      }

      await controller.play();
    }

    if (!mounted) return;

    setState(() {});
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
              Positioned.fill(
                child: Material(
                  color: Colors.black.withOpacity(0.18),
                  child: InkWell(
                    onTap: _togglePlay,
                    child: Center(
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
                          color: InformasiPage.primaryRed,
                          size: 38,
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
        color: InformasiPage.primaryRed.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: InformasiPage.primaryRed.withOpacity(0.10),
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
                color: InformasiPage.primaryRed,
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
                                        ? InformasiPage.textGrey
                                        : InformasiPage.primaryRed.withOpacity(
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
            color:
                _hasError ? InformasiPage.textGrey : InformasiPage.primaryRed,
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
        color: InformasiPage.backgroundGrey,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const CircularProgressIndicator(
        color: InformasiPage.primaryRed,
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
        color: InformasiPage.backgroundGrey,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontFamily: InformasiPage.appFont,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: InformasiPage.textGrey,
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
  final String? currentAuthorPhotoPath;
  final List<_SavedProfile> profiles;

  const _CommentBottomSheet({
    required this.item,
    required this.comments,
    required this.currentAuthorName,
    required this.currentAuthorNumber,
    required this.currentAuthorPhotoPath,
    required this.profiles,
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
      fontFamily: InformasiPage.appFont,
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

  String? _photoPathForComment(_CommentRecord comment) {
    final authorId = comment.authorId.trim().toLowerCase();
    final name = comment.authorName.trim().toLowerCase();
    final number = comment.authorNumber.trim().toLowerCase();

    for (final profile in widget.profiles) {
      if (authorId.isNotEmpty && profile.idUser.toLowerCase() == authorId) {
        return profile.profilePhotoPath ?? comment.authorPhotoPath;
      }
    }

    for (final profile in widget.profiles) {
      if (profile.name.trim().toLowerCase() == name) {
        return profile.profilePhotoPath ?? comment.authorPhotoPath;
      }
    }

    for (final profile in widget.profiles) {
      if (profile.numberText.trim().toLowerCase() == number) {
        return profile.profilePhotoPath ?? comment.authorPhotoPath;
      }
    }

    return comment.authorPhotoPath;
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
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.10),
              blurRadius: 18,
              offset: const Offset(0, -4),
            ),
          ],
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
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Komentar',
                        style: _style(
                          context,
                          size: 15,
                          weight: FontWeight.w700,
                          color: InformasiPage.textDark,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: InformasiPage.primaryRed.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        '${comments.length} komentar',
                        style: _style(
                          context,
                          size: 11,
                          weight: FontWeight.w700,
                          color: InformasiPage.primaryRed,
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
                      size: 11.5,
                      weight: FontWeight.w500,
                      color: InformasiPage.textGrey,
                      height: 1.35,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child:
                      comments.isEmpty
                          ? Center(
                            child: Text(
                              'Belum ada komentar',
                              style: _style(
                                context,
                                size: 12,
                                weight: FontWeight.w500,
                                color: InformasiPage.textGrey,
                              ),
                            ),
                          )
                          : ListView.separated(
                            physics: const BouncingScrollPhysics(),
                            itemCount: comments.length,
                            separatorBuilder:
                                (_, __) => const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final comment = comments[index];
                              final time = InformasiItem.formatRelativeTime(
                                comment.createdAt,
                              );

                              return Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: InformasiPage.backgroundGrey,
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.04),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _ProfileAvatar(
                                      size: 38,
                                      photoPath: _photoPathForComment(comment),
                                      isKetua:
                                          comment.authorRole.toLowerCase() ==
                                          'ketua',
                                      backgroundColor: InformasiPage.primaryRed,
                                      iconColor: Colors.white,
                                      iconSize: 21,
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
                                                    color:
                                                        InformasiPage.textDark,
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
                                                  color: InformasiPage.textGrey,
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
                                              color: InformasiPage.textGrey,
                                            ),
                                          ),
                                          const SizedBox(height: 5),
                                          Text(
                                            comment.message,
                                            style: _style(
                                              context,
                                              size: 12,
                                              weight: FontWeight.w500,
                                              color: InformasiPage.textDark,
                                              height: 1.45,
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
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      _ProfileAvatar(
                        size: 26,
                        photoPath: widget.currentAuthorPhotoPath,
                        isKetua: widget.currentAuthorNumber
                            .toLowerCase()
                            .contains('ketua'),
                        backgroundColor: InformasiPage.primaryRed,
                        iconColor: Colors.white,
                        iconSize: 15,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Komentar sebagai ${widget.currentAuthorName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _style(
                            context,
                            size: 10.5,
                            weight: FontWeight.w500,
                            color: InformasiPage.textGrey,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  children: [
                    Expanded(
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
                            size: 11.5,
                            weight: FontWeight.w500,
                            color: InformasiPage.textGrey.withOpacity(0.75),
                          ),
                          filled: true,
                          fillColor: InformasiPage.backgroundGrey,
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
                          size: 12,
                          weight: FontWeight.w500,
                          color: InformasiPage.textDark,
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
                          color: InformasiPage.primaryRed,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: InformasiPage.primaryRed.withOpacity(0.24),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.send_rounded,
                          color: Colors.white,
                          size: 23,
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

class _BottomNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback? onTap;

  const _BottomNavItem({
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
            color: active ? const Color(0xFFEF2028) : const Color(0xFF9E9E9E),
            size: small ? 20 : 22,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: InformasiPage.appFont,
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
