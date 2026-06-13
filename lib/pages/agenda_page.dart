// agenda_page.dart
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'iuran_page.dart';
import 'pengaturan_page.dart';
import 'tambah_agenda_page.dart';
import '../services/chat_services.dart';

class AgendaStorage {
  static const String _storageKey = 'agenda_list_v1';

  static List<Map<String, dynamic>> get defaultAgendaList {
    final now = DateTime.now();

    return [
      {
        'id': '1',
        'jenis': 'Acara',
        'judul': 'Sosialisasi Cara Pemilahan Sampah',
        'tanggal': DateTime(now.year, now.month, now.day),
        'waktu': '19.00 WIB',
      },
      {
        'id': '2',
        'jenis': 'Ronda',
        'judul': 'Hakim dan Fahmi',
        'tanggal': DateTime(now.year, now.month, now.day),
        'waktu': '20.00 WIB',
      },
      {
        'id': '3',
        'jenis': 'Kondangan',
        'judul': 'Anak Ibu Yanti dan Pak Ahmad',
        'tanggal': DateTime(
          now.year,
          now.month,
          now.day,
        ).add(const Duration(days: 2)),
        'waktu': '19.00 WIB',
      },
    ];
  }

  static DateTime _safeDate(dynamic value) {
    if (value is DateTime) {
      return DateTime(value.year, value.month, value.day);
    }

    if (value is String) {
      final parsed = DateTime.tryParse(value);

      if (parsed != null) {
        return DateTime(parsed.year, parsed.month, parsed.day);
      }
    }

    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  static Map<String, dynamic> _toJsonMap(Map<String, dynamic> item) {
    final tanggal = _safeDate(item['tanggal']);

    return {
      'id': item['id']?.toString() ?? '',
      'jenis': item['jenis']?.toString() ?? 'Acara',
      'judul': item['judul']?.toString() ?? '',
      'tanggal': tanggal.toIso8601String(),
      'waktu': item['waktu']?.toString() ?? '',
    };
  }

  static Map<String, dynamic> _fromJsonMap(Map<String, dynamic> item) {
    final tanggal = _safeDate(item['tanggal']);

    return {
      'id':
          item['id']?.toString() ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      'jenis': item['jenis']?.toString() ?? 'Acara',
      'judul': item['judul']?.toString() ?? '',
      'tanggal': tanggal,
      'waktu': item['waktu']?.toString() ?? '',
    };
  }

  static Future<List<Map<String, dynamic>>> loadAgendaList() async {
    final prefs = await SharedPreferences.getInstance();

    if (!prefs.containsKey(_storageKey)) {
      return defaultAgendaList;
    }

    final rawData = prefs.getString(_storageKey);

    if (rawData == null || rawData.isEmpty) {
      return [];
    }

    try {
      final decoded = jsonDecode(rawData);

      if (decoded is! List) {
        return defaultAgendaList;
      }

      return decoded.whereType<Map>().map((item) {
        return _fromJsonMap(Map<String, dynamic>.from(item));
      }).toList();
    } catch (_) {
      return defaultAgendaList;
    }
  }

  static Future<void> saveAgendaList(List<Map<String, dynamic>> items) async {
    final prefs = await SharedPreferences.getInstance();

    final encoded = jsonEncode(items.map((item) => _toJsonMap(item)).toList());

    await prefs.setString(_storageKey, encoded);
  }
}

class AgendaPage extends StatefulWidget {
  const AgendaPage({super.key});

  static const String appFont = 'Poppins';

  static const Color primaryRed = Color(0xFFEF2028);
  static const Color backgroundGrey = Color(0xFFF5F6FA);
  static const Color textDark = Color(0xFF111827);
  static const Color textGrey = Color(0xFF6B7280);
  static const Color borderGrey = Color(0xFFC9C9D9);
  static const Color green = Color(0xFF17B857);

  @override
  State<AgendaPage> createState() => _AgendaPageState();
}

class _AgendaPageState extends State<AgendaPage> {
  Timer? _timer;

  DateTime _now = DateTime.now();
  late DateTime _selectedDate;
  late DateTime _currentMonth;

  ChatLoginUser? _loginUser;
  bool _isLoading = true;

  final List<Map<String, dynamic>> agendaList = [];

  DateTime get today {
    return DateTime(_now.year, _now.month, _now.day);
  }

  bool get _isKetuaLogin {
    final user = _loginUser;

    if (user == null) return false;

    return user.role.toLowerCase() == 'ketua' ||
        user.idUser.toLowerCase() == 'ketua';
  }

  @override
  void initState() {
    super.initState();

    _selectedDate = _onlyDate(DateTime.now());
    _currentMonth = DateTime(_selectedDate.year, _selectedDate.month);

    _loadInitialData();

    _timer = Timer.periodic(const Duration(minutes: 1), (_) async {
      if (!mounted) return;

      bool shouldSave = false;

      setState(() {
        _now = DateTime.now();
        shouldSave = _hapusAgendaLewat();

        if (_onlyDate(_selectedDate).isBefore(today)) {
          _selectedDate = today;
          _currentMonth = DateTime(today.year, today.month);
        }
      });

      if (shouldSave) {
        await _saveAgendaList();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    final loginUser = await ChatService.getLoginSession();
    final loadedItems = await AgendaStorage.loadAgendaList();

    if (!mounted) return;

    bool shouldSave = false;

    setState(() {
      _loginUser = loginUser;

      agendaList
        ..clear()
        ..addAll(loadedItems.map(_normalizeAgendaItem));

      shouldSave = _hapusAgendaLewat();

      if (_onlyDate(_selectedDate).isBefore(today)) {
        _selectedDate = today;
        _currentMonth = DateTime(today.year, today.month);
      }

      _isLoading = false;
    });

    if (shouldSave) {
      await _saveAgendaList();
    }
  }

  Future<void> _saveAgendaList() async {
    await AgendaStorage.saveAgendaList(agendaList);
  }

  Map<String, dynamic> _normalizeAgendaItem(Map<String, dynamic> item) {
    final id = item['id']?.toString().trim();
    final jenis = item['jenis']?.toString().trim();
    final judul = item['judul']?.toString().trim();
    final waktu = item['waktu']?.toString().trim();

    return {
      'id':
          id == null || id.isEmpty
              ? DateTime.now().microsecondsSinceEpoch.toString()
              : id,
      'jenis': jenis == null || jenis.isEmpty ? 'Acara' : jenis,
      'judul': judul == null || judul.isEmpty ? 'Tanpa Judul' : judul,
      'tanggal': _safeDate(item['tanggal']),
      'waktu': waktu == null || waktu.isEmpty ? '-' : waktu,
    };
  }

  DateTime _safeDate(dynamic value) {
    if (value is DateTime) {
      return _onlyDate(value);
    }

    if (value is String) {
      final parsed = DateTime.tryParse(value);

      if (parsed != null) {
        return _onlyDate(parsed);
      }
    }

    return today;
  }

  bool _hapusAgendaLewat() {
    final beforeLength = agendaList.length;

    agendaList.removeWhere((item) {
      final date = _onlyDate(item['tanggal'] as DateTime);
      return date.isBefore(today);
    });

    return beforeLength != agendaList.length;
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

  double _pad(BuildContext context) {
    final width = _screenWidth(context);

    if (width < 360) return 14;
    if (width < 430) return 20;

    return 22;
  }

  double _headerHeight(BuildContext context) {
    return MediaQuery.of(context).viewPadding.top + 58;
  }

  TextStyle _style(
    BuildContext context, {
    required double size,
    required FontWeight weight,
    required Color color,
    double height = 1.2,
  }) {
    return TextStyle(
      fontFamily: AgendaPage.appFont,
      fontSize: _font(context, size),
      fontWeight: weight,
      color: color,
      height: height,
    );
  }

  DateTime _onlyDate(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  bool _isSameDate(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  bool _hasAgendaOnDate(DateTime date) {
    return agendaList.any((item) {
      final agendaDate = _onlyDate(item['tanggal'] as DateTime);

      return _isSameDate(agendaDate, date) && !agendaDate.isBefore(today);
    });
  }

  List<Map<String, dynamic>> get agendaBySelectedDate {
    final selected = _onlyDate(_selectedDate);

    final list =
        agendaList.where((item) {
          final date = _onlyDate(item['tanggal'] as DateTime);

          return _isSameDate(date, selected) && !date.isBefore(today);
        }).toList();

    list.sort((a, b) {
      final dateA = a['tanggal'] as DateTime;
      final dateB = b['tanggal'] as DateTime;

      final compareDate = dateA.compareTo(dateB);
      if (compareDate != 0) return compareDate;

      final timeA = a['waktu']?.toString() ?? '';
      final timeB = b['waktu']?.toString() ?? '';

      return timeA.compareTo(timeB);
    });

    return list;
  }

  void _showMessage(
    String message, {
    Color backgroundColor = AgendaPage.primaryRed,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontFamily: AgendaPage.appFont),
        ),
        backgroundColor: backgroundColor,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _openTambahAgenda() async {
    if (!_isKetuaLogin) {
      _showMessage('Hanya Ketua RT yang dapat menambahkan agenda.');
      return;
    }

    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(builder: (_) => const TambahAgendaPage()),
    );

    if (result == null) return;

    final newItem = _normalizeAgendaItem({
      ...result,
      'id': result['id'] ?? DateTime.now().millisecondsSinceEpoch.toString(),
    });

    setState(() {
      agendaList.add(newItem);
      _hapusAgendaLewat();

      final date = _onlyDate(newItem['tanggal'] as DateTime);
      _selectedDate = date;
      _currentMonth = DateTime(date.year, date.month);
    });

    await _saveAgendaList();

    _showMessage(
      'Agenda berhasil ditambahkan.',
      backgroundColor: AgendaPage.green,
    );
  }

  Future<void> _editAgenda(Map<String, dynamic> item) async {
    if (!_isKetuaLogin) {
      _showMessage('Hanya Ketua RT yang dapat mengubah agenda.');
      return;
    }

    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder:
            (_) => TambahAgendaPage(
              isEdit: true,
              initialData: Map<String, dynamic>.from(item),
            ),
      ),
    );

    if (result == null) return;

    final updatedItem = _normalizeAgendaItem({...result, 'id': item['id']});

    setState(() {
      final index = agendaList.indexWhere((agenda) {
        return agenda['id'] == item['id'];
      });

      if (index != -1) {
        agendaList[index] = updatedItem;
      }

      _hapusAgendaLewat();

      final date = _onlyDate(updatedItem['tanggal'] as DateTime);
      _selectedDate = date;
      _currentMonth = DateTime(date.year, date.month);
    });

    await _saveAgendaList();

    _showMessage(
      'Agenda berhasil diperbarui.',
      backgroundColor: AgendaPage.green,
    );
  }

  Future<void> _hapusAgenda(Map<String, dynamic> item) async {
    if (!_isKetuaLogin) {
      _showMessage('Hanya Ketua RT yang dapat menghapus agenda.');
      return;
    }

    final confirm = await showDialog<bool>(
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
                  color: AgendaPage.primaryRed.withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.delete_outline_rounded,
                  color: AgendaPage.primaryRed,
                  size: 34,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Hapus Agenda?',
                style: _style(
                  context,
                  size: 16,
                  weight: FontWeight.w600,
                  color: AgendaPage.textDark,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Kegiatan "${item['judul'] ?? ''}" akan dihapus dari daftar agenda.',
                textAlign: TextAlign.center,
                style: _style(
                  context,
                  size: 12,
                  weight: FontWeight.w400,
                  color: AgendaPage.textGrey,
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
                          foregroundColor: AgendaPage.textGrey,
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
                          backgroundColor: AgendaPage.primaryRed,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(9),
                          ),
                        ),
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Hapus'),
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

    if (confirm != true) return;

    setState(() {
      agendaList.removeWhere((agenda) {
        return agenda['id'] == item['id'];
      });
    });

    await _saveAgendaList();

    _showMessage('Agenda berhasil dihapus.', backgroundColor: AgendaPage.green);
  }

  void _goToPreviousMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month - 1);
    });
  }

  void _goToNextMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month + 1);
    });
  }

  void _selectDate(DateTime date) {
    if (date.isBefore(today)) {
      _showMessage('Tanggal yang sudah lewat tidak bisa dipilih.');
      return;
    }

    setState(() {
      _selectedDate = _onlyDate(date);
    });
  }

  String _formatTanggal(DateTime date) {
    const bulan = [
      '',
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

    return '${date.day} ${bulan[date.month]} ${date.year}';
  }

  String _formatTanggalLengkap(DateTime date) {
    const hari = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];

    return '${hari[date.weekday - 1]}, ${_formatTanggal(date)}';
  }

  String _formatBulan(DateTime date) {
    const bulan = [
      '',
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

    return '${bulan[date.month]} ${date.year}';
  }

  int _daysInMonth(DateTime date) {
    return DateTime(date.year, date.month + 1, 0).day;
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

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(
        textTheme: Theme.of(
          context,
        ).textTheme.apply(fontFamily: AgendaPage.appFont),
      ),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: AgendaPage.primaryRed,
          statusBarIconBrightness: Brightness.light,
          systemNavigationBarColor: Colors.white,
          systemNavigationBarIconBrightness: Brightness.dark,
        ),
        child: Scaffold(
          backgroundColor: AgendaPage.backgroundGrey,
          body: SafeArea(
            top: false,
            bottom: false,
            child: Stack(
              children: [
                if (_isLoading)
                  Padding(
                    padding: EdgeInsets.only(top: _headerHeight(context)),
                    child: const Center(
                      child: CircularProgressIndicator(
                        color: AgendaPage.primaryRed,
                      ),
                    ),
                  )
                else
                  SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.only(
                      top: _headerHeight(context),
                      bottom: 100 + MediaQuery.of(context).viewPadding.bottom,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _calendarCard(context),
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: _pad(context),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Kegiatan ${_formatTanggal(_selectedDate)}',
                                  style: _style(
                                    context,
                                    size: 15,
                                    weight: FontWeight.w600,
                                    color: AgendaPage.textDark,
                                  ),
                                ),
                              ),
                              Text(
                                _isKetuaLogin ? 'Kelola' : 'Lihat',
                                style: _style(
                                  context,
                                  size: 10.5,
                                  weight: FontWeight.w600,
                                  color: AgendaPage.textGrey,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (agendaBySelectedDate.isEmpty)
                          _emptyCard(
                            context,
                            'Belum ada kegiatan pada tanggal ini',
                          )
                        else
                          ...agendaBySelectedDate.map((item) {
                            return _eventItem(
                              context,
                              item: item,
                              label: item['jenis'] ?? '',
                              value: item['judul'] ?? '',
                              tanggal: _formatTanggalLengkap(
                                item['tanggal'] as DateTime,
                              ),
                              waktu: item['waktu'] ?? '',
                            );
                          }),
                      ],
                    ),
                  ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: _bottomNav(context),
                ),
                Align(alignment: Alignment.topCenter, child: _header(context)),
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
      height: topPadding + 58,
      color: AgendaPage.primaryRed,
      padding: EdgeInsets.fromLTRB(_pad(context), topPadding, _pad(context), 0),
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
            'Agenda',
            style: _style(
              context,
              size: 17,
              weight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          if (_isKetuaLogin)
            Align(
              alignment: Alignment.centerRight,
              child: GestureDetector(
                onTap: _openTambahAgenda,
                behavior: HitTestBehavior.opaque,
                child: SizedBox(
                  width: 42,
                  height: 42,
                  child: Icon(
                    Icons.add_circle_rounded,
                    color: Colors.white,
                    size: _isSmall(context) ? 27 : 30,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _calendarCard(BuildContext context) {
    final firstDayOfMonth = DateTime(
      _currentMonth.year,
      _currentMonth.month,
      1,
    );

    final totalDays = _daysInMonth(_currentMonth);
    final firstWeekdayIndex = firstDayOfMonth.weekday - 1;
    final totalCells = firstWeekdayIndex + totalDays;
    final totalRows = (totalCells / 7).ceil();

    return Container(
      margin: EdgeInsets.fromLTRB(_pad(context), 18, _pad(context), 22),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.16),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: _goToPreviousMonth,
                behavior: HitTestBehavior.opaque,
                child: const SizedBox(
                  width: 34,
                  height: 34,
                  child: Icon(
                    Icons.arrow_back,
                    size: 18,
                    color: AgendaPage.textGrey,
                  ),
                ),
              ),
              Expanded(
                child: Center(
                  child: Text(
                    _formatBulan(_currentMonth),
                    style: _style(
                      context,
                      size: 14,
                      weight: FontWeight.w600,
                      color: AgendaPage.textDark,
                    ),
                  ),
                ),
              ),
              GestureDetector(
                onTap: _goToNextMonth,
                behavior: HitTestBehavior.opaque,
                child: const SizedBox(
                  width: 34,
                  height: 34,
                  child: Icon(
                    Icons.arrow_forward,
                    size: 18,
                    color: AgendaPage.textGrey,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Row(
            children: [
              _DayText('Senin'),
              _DayText('Selasa'),
              _DayText('Rabu'),
              _DayText('Kamis'),
              _DayText('Jumat'),
              _DayText('Sabtu'),
              _DayText('Minggu'),
            ],
          ),
          const SizedBox(height: 6),
          ...List.generate(totalRows, (row) {
            return Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: List.generate(7, (column) {
                  final cellIndex = row * 7 + column;
                  final dayNumber = cellIndex - firstWeekdayIndex + 1;

                  if (dayNumber < 1 || dayNumber > totalDays) {
                    return const Expanded(child: SizedBox(height: 32));
                  }

                  final date = DateTime(
                    _currentMonth.year,
                    _currentMonth.month,
                    dayNumber,
                  );

                  final isSelected = _isSameDate(date, _selectedDate);
                  final isToday = _isSameDate(date, today);
                  final isPast = date.isBefore(today);
                  final hasAgenda = _hasAgendaOnDate(date);

                  return Expanded(
                    child: GestureDetector(
                      onTap: () => _selectDate(date),
                      behavior: HitTestBehavior.opaque,
                      child: Center(
                        child: Container(
                          width: _isSmall(context) ? 30 : 32,
                          height: _isSmall(context) ? 30 : 32,
                          decoration: BoxDecoration(
                            color:
                                isSelected
                                    ? AgendaPage.primaryRed
                                    : Colors.transparent,
                            boxShadow:
                                isToday && !isSelected
                                    ? [
                                      BoxShadow(
                                        color: AgendaPage.primaryRed
                                            .withOpacity(0.18),
                                        blurRadius: 8,
                                        offset: const Offset(0, 3),
                                      ),
                                    ]
                                    : null,
                            shape: BoxShape.circle,
                          ),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Text(
                                '$dayNumber',
                                style: _style(
                                  context,
                                  size: 10,
                                  weight:
                                      isSelected
                                          ? FontWeight.w600
                                          : FontWeight.w500,
                                  color:
                                      isSelected
                                          ? Colors.white
                                          : isPast
                                          ? AgendaPage.textGrey.withOpacity(
                                            0.45,
                                          )
                                          : AgendaPage.textDark,
                                ),
                              ),
                              if (hasAgenda && !isSelected)
                                Positioned(
                                  bottom: 3,
                                  child: Container(
                                    width: 4,
                                    height: 4,
                                    decoration: const BoxDecoration(
                                      color: AgendaPage.primaryRed,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _eventItem(
    BuildContext context, {
    required Map<String, dynamic> item,
    required String label,
    required String value,
    required String tanggal,
    required String waktu,
  }) {
    return Container(
      width: double.infinity,
      margin: EdgeInsets.fromLTRB(_pad(context), 0, _pad(context), 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(9),
        boxShadow: _softShadow(),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: AgendaPage.primaryRed.withOpacity(0.09),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.event_note_rounded,
              color: AgendaPage.primaryRed,
              size: 23,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: _style(
                    context,
                    size: 10,
                    weight: FontWeight.w400,
                    color: AgendaPage.textGrey,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: _style(
                    context,
                    size: 11.5,
                    weight: FontWeight.w600,
                    color: AgendaPage.textDark,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  tanggal,
                  style: _style(
                    context,
                    size: 9.5,
                    weight: FontWeight.w400,
                    color: AgendaPage.textGrey,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  waktu,
                  style: _style(
                    context,
                    size: 9,
                    weight: FontWeight.w400,
                    color: AgendaPage.textGrey,
                  ),
                ),
              ],
            ),
          ),
          if (_isKetuaLogin) ...[
            const SizedBox(width: 8),
            PopupMenuButton<String>(
              icon: const Icon(
                Icons.more_vert_rounded,
                color: AgendaPage.textGrey,
                size: 22,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              onSelected: (value) {
                if (value == 'edit') {
                  _editAgenda(item);
                } else if (value == 'hapus') {
                  _hapusAgenda(item);
                }
              },
              itemBuilder: (context) {
                return const [
                  PopupMenuItem<String>(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(
                          Icons.edit_outlined,
                          size: 20,
                          color: AgendaPage.textDark,
                        ),
                        SizedBox(width: 10),
                        Text(
                          'Edit',
                          style: TextStyle(
                            fontFamily: AgendaPage.appFont,
                            color: AgendaPage.textDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuItem<String>(
                    value: 'hapus',
                    child: Row(
                      children: [
                        Icon(
                          Icons.delete_outline_rounded,
                          size: 20,
                          color: AgendaPage.primaryRed,
                        ),
                        SizedBox(width: 10),
                        Text(
                          'Hapus',
                          style: TextStyle(
                            fontFamily: AgendaPage.appFont,
                            color: AgendaPage.primaryRed,
                          ),
                        ),
                      ],
                    ),
                  ),
                ];
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _emptyCard(BuildContext context, String text) {
    return Container(
      width: double.infinity,
      margin: EdgeInsets.fromLTRB(_pad(context), 0, _pad(context), 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(9),
        boxShadow: _softShadow(),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: AgendaPage.textGrey,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: _style(
                context,
                size: 11,
                weight: FontWeight.w400,
                color: AgendaPage.textGrey,
              ),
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

class _DayText extends StatelessWidget {
  final String label;

  const _DayText(this.label);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Center(
        child: Text(
          label,
          maxLines: 1,
          style: const TextStyle(
            fontFamily: AgendaPage.appFont,
            fontSize: 9,
            fontWeight: FontWeight.w500,
            color: AgendaPage.textDark,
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
    final bool small = MediaQuery.of(context).size.width < 380;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            color: active ? AgendaPage.primaryRed : const Color(0xFF9E9E9E),
            size: small ? 20 : 22,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: AgendaPage.appFont,
              color: active ? AgendaPage.primaryRed : const Color(0xFF9E9E9E),
              fontSize: small ? 9.5 : 10.5,
              fontWeight: active ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
