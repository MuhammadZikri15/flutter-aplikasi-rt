// iuran_page.dart
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'pengaturan_page.dart';
import '../services/chat_services.dart';

class IuranPage extends StatefulWidget {
  const IuranPage({super.key});

  static const String appFont = 'Poppins';

  static const Color primaryRed = Color(0xFFEF2028);
  static const Color backgroundGrey = Color(0xFFF5F6FA);
  static const Color textDark = Color(0xFF111827);
  static const Color textGrey = Color(0xFF6B7280);
  static const Color green = Color(0xFF17B857);
  static const Color orange = Color(0xFFF59E0B);
  static const Color blue = Color(0xFF2F6BFF);
  static const Color redSoft = Color(0xFFFFE8EA);

  @override
  State<IuranPage> createState() => _IuranPageState();
}

class IuranItem {
  final String id;
  final String wargaId;
  final String namaWarga;
  final String nomorRumah;
  final String judulTagihan;
  final int bulan;
  final int tahun;
  final int nominal;
  final String status;
  final DateTime createdAt;
  final DateTime? tanggalBayar;

  const IuranItem({
    required this.id,
    required this.wargaId,
    required this.namaWarga,
    required this.nomorRumah,
    required this.judulTagihan,
    required this.bulan,
    required this.tahun,
    required this.nominal,
    required this.status,
    required this.createdAt,
    this.tanggalBayar,
  });

  IuranItem copyWith({
    String? id,
    String? wargaId,
    String? namaWarga,
    String? nomorRumah,
    String? judulTagihan,
    int? bulan,
    int? tahun,
    int? nominal,
    String? status,
    DateTime? createdAt,
    DateTime? tanggalBayar,
  }) {
    return IuranItem(
      id: id ?? this.id,
      wargaId: wargaId ?? this.wargaId,
      namaWarga: namaWarga ?? this.namaWarga,
      nomorRumah: nomorRumah ?? this.nomorRumah,
      judulTagihan: judulTagihan ?? this.judulTagihan,
      bulan: bulan ?? this.bulan,
      tahun: tahun ?? this.tahun,
      nominal: nominal ?? this.nominal,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      tanggalBayar: tanggalBayar ?? this.tanggalBayar,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'wargaId': wargaId,
      'namaWarga': namaWarga,
      'nomorRumah': nomorRumah,
      'judulTagihan': judulTagihan,
      'bulan': bulan,
      'tahun': tahun,
      'nominal': nominal,
      'status': status,
      'createdAt': createdAt.toIso8601String(),
      'tanggalBayar': tanggalBayar?.toIso8601String(),
    };
  }

  factory IuranItem.fromJson(Map<String, dynamic> json) {
    return IuranItem(
      id:
          json['id'] as String? ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      wargaId: json['wargaId'] as String? ?? 'warga_a',
      namaWarga: json['namaWarga'] as String? ?? 'Ayu Lestari',
      nomorRumah: json['nomorRumah'] as String? ?? 'No: 12 RT:03 RW:012',
      judulTagihan: json['judulTagihan'] as String? ?? 'Iuran Bulanan',
      bulan:
          json['bulan'] is int
              ? json['bulan'] as int
              : int.tryParse(json['bulan']?.toString() ?? '') ??
                  DateTime.now().month,
      tahun:
          json['tahun'] is int
              ? json['tahun'] as int
              : int.tryParse(json['tahun']?.toString() ?? '') ??
                  DateTime.now().year,
      nominal:
          json['nominal'] is int
              ? json['nominal'] as int
              : int.tryParse(json['nominal']?.toString() ?? '') ?? 100000,
      status: json['status'] as String? ?? 'Belum Bayar',
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      tanggalBayar: DateTime.tryParse(json['tanggalBayar'] as String? ?? ''),
    );
  }
}

class KeuanganTransaction {
  final String id;
  final String jenis;
  final String kategori;
  final String keterangan;
  final int nominal;
  final DateTime tanggal;
  final String? refIuranId;
  final String? namaWarga;

  const KeuanganTransaction({
    required this.id,
    required this.jenis,
    required this.kategori,
    required this.keterangan,
    required this.nominal,
    required this.tanggal,
    this.refIuranId,
    this.namaWarga,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'jenis': jenis,
      'kategori': kategori,
      'keterangan': keterangan,
      'nominal': nominal,
      'tanggal': tanggal.toIso8601String(),
      'refIuranId': refIuranId,
      'namaWarga': namaWarga,
    };
  }

  factory KeuanganTransaction.fromJson(Map<String, dynamic> json) {
    return KeuanganTransaction(
      id:
          json['id'] as String? ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      jenis: json['jenis'] as String? ?? 'Pemasukan',
      kategori: json['kategori'] as String? ?? 'Iuran',
      keterangan: json['keterangan'] as String? ?? '',
      nominal:
          json['nominal'] is int
              ? json['nominal'] as int
              : int.tryParse(json['nominal']?.toString() ?? '') ?? 0,
      tanggal:
          DateTime.tryParse(json['tanggal'] as String? ?? '') ?? DateTime.now(),
      refIuranId: json['refIuranId'] as String?,
      namaWarga: json['namaWarga'] as String?,
    );
  }
}

class IuranStorage {
  static const String _storageKey = 'iuran_items_v1';

  static List<IuranItem> defaultItems() {
    final now = DateTime.now();
    final bulanIni = DateTime(now.year, now.month);
    final bulanLalu = DateTime(now.year, now.month - 1);

    return [
      IuranItem(
        id: 'iuran_warga_a_${bulanIni.year}_${bulanIni.month}',
        wargaId: 'warga_a',
        namaWarga: 'Ayu Lestari',
        nomorRumah: 'No: 12 RT:03 RW:012',
        judulTagihan: 'Iuran Bulanan',
        bulan: bulanIni.month,
        tahun: bulanIni.year,
        nominal: 100000,
        status: 'Belum Bayar',
        createdAt: DateTime.now(),
      ),
      IuranItem(
        id: 'iuran_warga_b_${bulanIni.year}_${bulanIni.month}',
        wargaId: 'warga_b',
        namaWarga: 'Fahri',
        nomorRumah: 'No: 13 RT:03 RW:012',
        judulTagihan: 'Iuran Bulanan',
        bulan: bulanIni.month,
        tahun: bulanIni.year,
        nominal: 100000,
        status: 'Belum Bayar',
        createdAt: DateTime.now(),
      ),
      IuranItem(
        id: 'iuran_warga_a_${bulanLalu.year}_${bulanLalu.month}',
        wargaId: 'warga_a',
        namaWarga: 'Ayu Lestari',
        nomorRumah: 'No: 12 RT:03 RW:012',
        judulTagihan: 'Iuran Bulanan',
        bulan: bulanLalu.month,
        tahun: bulanLalu.year,
        nominal: 100000,
        status: 'Lunas',
        createdAt: DateTime.now(),
        tanggalBayar: DateTime.now().subtract(const Duration(days: 18)),
      ),
    ];
  }

  static Future<List<IuranItem>> loadItems() async {
    final prefs = await SharedPreferences.getInstance();

    if (!prefs.containsKey(_storageKey)) {
      final items = defaultItems();
      await saveItems(items);
      await KeuanganStorage.syncFromIuran(items);
      return items;
    }

    final rawData = prefs.getString(_storageKey);

    if (rawData == null || rawData.isEmpty) {
      return [];
    }

    try {
      final decoded = jsonDecode(rawData);

      if (decoded is! List) {
        final items = defaultItems();
        await saveItems(items);
        await KeuanganStorage.syncFromIuran(items);
        return items;
      }

      final items =
          decoded.whereType<Map>().map((item) {
            return IuranItem.fromJson(Map<String, dynamic>.from(item));
          }).toList();

      await KeuanganStorage.syncFromIuran(items);

      return items;
    } catch (_) {
      final items = defaultItems();
      await saveItems(items);
      await KeuanganStorage.syncFromIuran(items);
      return items;
    }
  }

  static Future<void> saveItems(List<IuranItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(items.map((item) => item.toJson()).toList());
    await prefs.setString(_storageKey, encoded);
  }
}

class KeuanganStorage {
  static const String _storageKey = 'keuangan_transactions_v1';

  static List<KeuanganTransaction> defaultTransactions() {
    final now = DateTime.now();

    return [
      KeuanganTransaction(
        id: 'pengeluaran_lampu_${now.year}_${now.month}',
        jenis: 'Pengeluaran',
        kategori: 'Fasilitas',
        keterangan: 'Beli lampu pos ronda',
        nominal: 150000,
        tanggal: DateTime(now.year, now.month, 6),
      ),
      KeuanganTransaction(
        id: 'pengeluaran_konsumsi_${now.year}_${now.month}',
        jenis: 'Pengeluaran',
        kategori: 'Kegiatan',
        keterangan: 'Konsumsi kerja bakti',
        nominal: 200000,
        tanggal: DateTime(now.year, now.month, 12),
      ),
    ];
  }

  static Future<List<KeuanganTransaction>> loadTransactions() async {
    final prefs = await SharedPreferences.getInstance();

    if (!prefs.containsKey(_storageKey)) {
      final items = defaultTransactions();
      await saveTransactions(items);
      return items;
    }

    final rawData = prefs.getString(_storageKey);

    if (rawData == null || rawData.isEmpty) {
      return [];
    }

    try {
      final decoded = jsonDecode(rawData);

      if (decoded is! List) {
        final items = defaultTransactions();
        await saveTransactions(items);
        return items;
      }

      return decoded.whereType<Map>().map((item) {
        return KeuanganTransaction.fromJson(Map<String, dynamic>.from(item));
      }).toList();
    } catch (_) {
      final items = defaultTransactions();
      await saveTransactions(items);
      return items;
    }
  }

  static Future<void> saveTransactions(List<KeuanganTransaction> items) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(items.map((item) => item.toJson()).toList());
    await prefs.setString(_storageKey, encoded);
  }

  static Future<void> addTransaction(KeuanganTransaction transaction) async {
    final items = await loadTransactions();
    items.insert(0, transaction);
    await saveTransactions(items);
  }

  static Future<void> addOrReplaceIuranIncome(IuranItem item) async {
    final items = await loadTransactions();

    final filtered =
        items.where((trx) {
          return trx.refIuranId != item.id;
        }).toList();

    filtered.insert(
      0,
      KeuanganTransaction(
        id: 'trx_${item.id}',
        jenis: 'Pemasukan',
        kategori: 'Iuran',
        keterangan:
            '${item.judulTagihan} ${item.namaWarga} ${_monthNameStatic(item.bulan)} ${item.tahun}',
        nominal: item.nominal,
        tanggal: item.tanggalBayar ?? DateTime.now(),
        refIuranId: item.id,
        namaWarga: item.namaWarga,
      ),
    );

    await saveTransactions(filtered);
  }

  static Future<void> removeIuranIncome(String iuranId) async {
    final items = await loadTransactions();

    final filtered =
        items.where((trx) {
          return trx.refIuranId != iuranId;
        }).toList();

    await saveTransactions(filtered);
  }

  static Future<void> syncFromIuran(List<IuranItem> items) async {
    final transactions = await loadTransactions();
    final paidIuranIds =
        items
            .where((item) => item.status == 'Lunas')
            .map((item) => item.id)
            .toSet();

    bool changed = false;

    final syncedTransactions =
        transactions.where((trx) {
          if (trx.refIuranId == null) return true;

          return paidIuranIds.contains(trx.refIuranId);
        }).toList();

    if (syncedTransactions.length != transactions.length) {
      changed = true;
    }

    for (final item in items) {
      if (item.status != 'Lunas') continue;

      final index = syncedTransactions.indexWhere((trx) {
        return trx.refIuranId == item.id;
      });

      final income = KeuanganTransaction(
        id: 'trx_${item.id}',
        jenis: 'Pemasukan',
        kategori: 'Iuran',
        keterangan:
            '${item.judulTagihan} ${item.namaWarga} ${_monthNameStatic(item.bulan)} ${item.tahun}',
        nominal: item.nominal,
        tanggal: item.tanggalBayar ?? DateTime.now(),
        refIuranId: item.id,
        namaWarga: item.namaWarga,
      );

      if (index == -1) {
        syncedTransactions.insert(0, income);
        changed = true;
      } else {
        final old = syncedTransactions[index];

        if (old.nominal != income.nominal ||
            old.keterangan != income.keterangan ||
            old.tanggal != income.tanggal ||
            old.namaWarga != income.namaWarga) {
          syncedTransactions[index] = income;
          changed = true;
        }
      }
    }

    if (changed) {
      await saveTransactions(syncedTransactions);
    }
  }

  static String _monthNameStatic(int month) {
    const months = [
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

    if (month < 1 || month > 12) return '-';
    return months[month];
  }
}

class _BillingResident {
  final String idUser;
  final String nama;
  final String nomorRumah;
  final String rt;
  final String rw;

  const _BillingResident({
    required this.idUser,
    required this.nama,
    required this.nomorRumah,
    required this.rt,
    required this.rw,
  });

  String get nomorLabel {
    return 'No: $nomorRumah RT:$rt RW:$rw';
  }

  factory _BillingResident.fromJson(Map<String, dynamic> json) {
    return _BillingResident(
      idUser: json['idUser'] as String? ?? json['id'] as String? ?? '',
      nama: json['nama'] as String? ?? json['name'] as String? ?? 'Warga',
      nomorRumah:
          json['nomorRumah'] as String? ?? json['number'] as String? ?? '-',
      rt: json['rt'] as String? ?? '03',
      rw: json['rw'] as String? ?? '012',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'idUser': idUser,
      'nama': nama,
      'nomorRumah': nomorRumah,
      'rt': rt,
      'rw': rw,
    };
  }
}

class _IuranPageState extends State<IuranPage> {
  static const String _profilesKey = 'pengaturan_profiles_v2';

  List<IuranItem> _items = [];
  List<_BillingResident> _residents = [];

  ChatLoginUser? _loginUser;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadIuran();
  }

  Future<void> _loadIuran() async {
    final loginUser = await ChatService.getLoginSession();
    final residents = await _loadResidents();
    final items = await IuranStorage.loadItems();

    items.sort((a, b) {
      final dateA = DateTime(a.tahun, a.bulan);
      final dateB = DateTime(b.tahun, b.bulan);
      return dateB.compareTo(dateA);
    });

    if (!mounted) return;

    setState(() {
      _loginUser = loginUser;
      _residents = residents;
      _items = items;
      _isLoading = false;
    });
  }

  Future<List<_BillingResident>> _loadResidents() async {
    final prefs = await SharedPreferences.getInstance();
    final rawData = prefs.getString(_profilesKey);

    if (rawData == null || rawData.trim().isEmpty) {
      return _defaultResidents();
    }

    try {
      final decoded = jsonDecode(rawData);

      if (decoded is! List) {
        return _defaultResidents();
      }

      final residents =
          decoded
              .whereType<Map>()
              .map((item) {
                return Map<String, dynamic>.from(item);
              })
              .where((item) {
                final role = item['role']?.toString().toLowerCase() ?? '';
                final idUser = item['idUser']?.toString().toLowerCase() ?? '';
                return role != 'ketua' && idUser != 'ketua';
              })
              .map((item) {
                return _BillingResident.fromJson(item);
              })
              .where((item) {
                return item.idUser.trim().isNotEmpty;
              })
              .toList();

      if (residents.isEmpty) {
        return _defaultResidents();
      }

      return residents;
    } catch (_) {
      return _defaultResidents();
    }
  }

  List<_BillingResident> _defaultResidents() {
    return const [
      _BillingResident(
        idUser: 'warga_a',
        nama: 'Ayu Lestari',
        nomorRumah: '12',
        rt: '03',
        rw: '012',
      ),
      _BillingResident(
        idUser: 'warga_b',
        nama: 'Fahri',
        nomorRumah: '13',
        rt: '03',
        rw: '012',
      ),
    ];
  }

  bool get _isKetuaLogin {
    final user = _loginUser;

    if (user == null) return false;

    return user.role.toLowerCase() == 'ketua' ||
        user.idUser.toLowerCase() == 'ketua';
  }

  List<IuranItem> get _visibleItems {
    final user = _loginUser;

    if (user == null) return _items;

    if (_isKetuaLogin) return _items;

    return _items.where((item) {
      return item.wargaId == user.idUser;
    }).toList();
  }

  int get _totalTagihan {
    return _visibleItems
        .where((item) => item.status != 'Lunas')
        .fold<int>(0, (sum, item) => sum + item.nominal);
  }

  int get _jumlahBelumBayar {
    return _visibleItems.where((item) => item.status != 'Lunas').length;
  }

  int get _jumlahLunas {
    return _visibleItems.where((item) => item.status == 'Lunas').length;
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

  TextStyle _style(
    BuildContext context, {
    required double size,
    required FontWeight weight,
    required Color color,
    double height = 1.2,
  }) {
    return TextStyle(
      fontFamily: IuranPage.appFont,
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
        blurRadius: 14,
        offset: const Offset(0, 4),
      ),
    ];
  }

  String _monthName(int month) {
    const months = [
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

    if (month < 1 || month > 12) return '-';
    return months[month];
  }

  String _rupiah(int value) {
    final text = value.toString();
    final buffer = StringBuffer();

    for (int i = 0; i < text.length; i++) {
      final reverseIndex = text.length - i;

      buffer.write(text[i]);

      if (reverseIndex > 1 && reverseIndex % 3 == 1) {
        buffer.write('.');
      }
    }

    return 'Rp ${buffer.toString()}';
  }

  void _showMessage(
    String message, {
    Color backgroundColor = IuranPage.primaryRed,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontFamily: IuranPage.appFont),
        ),
        backgroundColor: backgroundColor,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _openAddIuranSheet() async {
    if (!_isKetuaLogin) {
      _showMessage('Hanya Ketua RT yang dapat membuat tagihan iuran.');
      return;
    }

    if (_residents.isEmpty) {
      _showMessage('Belum ada data warga untuk dibuatkan tagihan.');
      return;
    }

    final result = await showModalBottomSheet<List<IuranItem>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return _AddIuranSheet(residents: _residents, monthName: _monthName);
      },
    );

    if (result == null || result.isEmpty) return;

    setState(() {
      _items.insertAll(0, result);
    });

    await IuranStorage.saveItems(_items);
    await KeuanganStorage.syncFromIuran(_items);

    if (!mounted) return;

    _showMessage(
      'Tagihan iuran berhasil dibuat untuk ${result.length} warga.',
      backgroundColor: IuranPage.green,
    );
  }

  Future<void> _bayarIuran(IuranItem item) async {
    final user = _loginUser;

    if (user == null) {
      _showMessage('Silakan login terlebih dahulu.');
      return;
    }

    if (_isKetuaLogin) {
      _showMessage(
        'Ketua RT hanya mengelola tagihan. Pembayaran dilakukan dari akun warga.',
      );
      return;
    }

    if (item.wargaId != user.idUser) {
      _showMessage('Tagihan ini bukan milik akun yang sedang login.');
      return;
    }

    final index = _items.indexWhere((element) => element.id == item.id);

    if (index == -1) return;

    final updatedItem = item.copyWith(
      status: 'Lunas',
      tanggalBayar: DateTime.now(),
    );

    setState(() {
      _items[index] = updatedItem;
    });

    await IuranStorage.saveItems(_items);
    await KeuanganStorage.addOrReplaceIuranIncome(updatedItem);

    if (!mounted) return;

    _showMessage(
      'Iuran berhasil dibayar dan masuk ke Keuangan sebagai pemasukan.',
      backgroundColor: IuranPage.green,
    );
  }

  Future<void> _hapusIuran(IuranItem item) async {
    if (!_isKetuaLogin) {
      _showMessage('Hanya Ketua RT yang dapat menghapus tagihan iuran.');
      return;
    }

    final confirmed = await _showDeleteConfirm(item);

    if (!confirmed) return;

    setState(() {
      _items.removeWhere((element) => element.id == item.id);
    });

    await IuranStorage.saveItems(_items);
    await KeuanganStorage.removeIuranIncome(item.id);

    if (!mounted) return;

    _showMessage(
      'Tagihan iuran berhasil dihapus.',
      backgroundColor: IuranPage.green,
    );
  }

  Future<bool> _showDeleteConfirm(IuranItem item) async {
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
                  color: IuranPage.primaryRed.withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.delete_outline_rounded,
                  color: IuranPage.primaryRed,
                  size: 34,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Hapus Tagihan?',
                style: _style(
                  context,
                  size: 16,
                  weight: FontWeight.w600,
                  color: IuranPage.textDark,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Tagihan ${item.judulTagihan} milik ${item.namaWarga} akan dihapus.',
                textAlign: TextAlign.center,
                style: _style(
                  context,
                  size: 12,
                  weight: FontWeight.w400,
                  color: IuranPage.textGrey,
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
                          foregroundColor: IuranPage.textGrey,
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
                          backgroundColor: IuranPage.primaryRed,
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

    return result ?? false;
  }

  void _goBack() {
    Navigator.maybePop(context);
  }

  void _openBerandaPage() {
    Navigator.popUntil(context, (route) => route.isFirst);
  }

  void _openIuranPage() {
    setState(() {});
  }

  void _openPengaturanPage() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const PengaturanPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibleItems = _visibleItems;

    return Theme(
      data: Theme.of(context).copyWith(
        textTheme: Theme.of(
          context,
        ).textTheme.apply(fontFamily: IuranPage.appFont),
      ),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: IuranPage.primaryRed,
          statusBarIconBrightness: Brightness.light,
          systemNavigationBarColor: Colors.white,
          systemNavigationBarIconBrightness: Brightness.dark,
        ),
        child: Scaffold(
          backgroundColor: IuranPage.backgroundGrey,
          body: SafeArea(
            top: false,
            bottom: false,
            child: Stack(
              children: [
                Column(
                  children: [
                    _header(context),
                    Expanded(
                      child:
                          _isLoading
                              ? const Center(
                                child: CircularProgressIndicator(
                                  color: IuranPage.primaryRed,
                                ),
                              )
                              : Align(
                                alignment: Alignment.topCenter,
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxWidth: _maxContentWidth(context),
                                  ),
                                  child: SingleChildScrollView(
                                    physics: const BouncingScrollPhysics(),
                                    padding: EdgeInsets.fromLTRB(
                                      _horizontalPadding(context),
                                      _isSmall(context) ? 14 : 18,
                                      _horizontalPadding(context),
                                      84 +
                                          MediaQuery.of(
                                            context,
                                          ).viewPadding.bottom,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        _mainBillCard(context),
                                        const SizedBox(height: 16),
                                        _smallSummaryRow(context),
                                        const SizedBox(height: 22),
                                        _sectionHeader(context),
                                        const SizedBox(height: 12),
                                        _iuranList(context, visibleItems),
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

  Widget _header(BuildContext context) {
    final topPadding = MediaQuery.of(context).viewPadding.top;

    return Container(
      width: double.infinity,
      height: topPadding + 58,
      color: IuranPage.primaryRed,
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
              onTap: _goBack,
              behavior: HitTestBehavior.opaque,
              child: SizedBox(
                width: 42,
                height: 42,
                child: Icon(
                  Icons.arrow_back_rounded,
                  color: Colors.white,
                  size: _isSmall(context) ? 21 : 23,
                ),
              ),
            ),
          ),
          Text(
            _isKetuaLogin ? 'Kelola Iuran' : 'Iuran Saya',
            style: _style(
              context,
              size: 16.5,
              weight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          if (_isKetuaLogin)
            Align(
              alignment: Alignment.centerRight,
              child: GestureDetector(
                onTap: _openAddIuranSheet,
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

  Widget _mainBillCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(_isSmall(context) ? 18 : 20),
      decoration: BoxDecoration(
        color: IuranPage.primaryRed,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: IuranPage.primaryRed.withOpacity(0.26),
            blurRadius: 14,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _isKetuaLogin
                ? 'Total Tagihan Belum Dibayar Warga'
                : 'Total Tagihan Belum Dibayar',
            style: _style(
              context,
              size: 12,
              weight: FontWeight.w500,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _rupiah(_totalTagihan),
            style: _style(
              context,
              size: _isSmall(context) ? 26 : 29,
              weight: FontWeight.w600,
              color: Colors.white,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 13),
          Text(
            _jumlahBelumBayar == 0
                ? 'Semua tagihan sudah lunas.'
                : _isKetuaLogin
                ? 'Ada $_jumlahBelumBayar tagihan warga yang belum dibayar.'
                : 'Ada $_jumlahBelumBayar tagihan yang belum dibayar.',
            style: _style(
              context,
              size: 11.5,
              weight: FontWeight.w500,
              color: Colors.white,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _smallSummaryRow(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _miniCard(
            context,
            title: 'Belum Bayar',
            value: '$_jumlahBelumBayar Tagihan',
            icon: Icons.error_rounded,
            color: IuranPage.orange,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _miniCard(
            context,
            title: 'Lunas',
            value: '$_jumlahLunas Tagihan',
            icon: Icons.check_circle_rounded,
            color: IuranPage.green,
          ),
        ),
      ],
    );
  }

  Widget _miniCard(
    BuildContext context, {
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: EdgeInsets.all(_isSmall(context) ? 13 : 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: _softShadow(),
      ),
      child: Row(
        children: [
          Container(
            width: _isSmall(context) ? 34 : 38,
            height: _isSmall(context) ? 34 : 38,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: _isSmall(context) ? 19 : 21),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _style(
                    context,
                    size: 10.5,
                    weight: FontWeight.w500,
                    color: IuranPage.textGrey,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _style(
                    context,
                    size: 12,
                    weight: FontWeight.w600,
                    color: IuranPage.textDark,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            _isKetuaLogin ? 'Tagihan Warga' : 'Tagihan Saya',
            style: _style(
              context,
              size: 13.5,
              weight: FontWeight.w600,
              color: IuranPage.textDark,
            ),
          ),
        ),
        Text(
          '${_visibleItems.length} tagihan',
          style: _style(
            context,
            size: 10.5,
            weight: FontWeight.w600,
            color: IuranPage.textGrey,
          ),
        ),
      ],
    );
  }

  Widget _iuranList(BuildContext context, List<IuranItem> items) {
    if (items.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: _softShadow(),
        ),
        child: Text(
          _isKetuaLogin
              ? 'Belum ada tagihan warga.'
              : 'Belum ada tagihan untuk akun ini.',
          style: _style(
            context,
            size: 12,
            weight: FontWeight.w500,
            color: IuranPage.textGrey,
          ),
        ),
      );
    }

    return Column(
      children: List.generate(items.length, (index) {
        final item = items[index];

        return Padding(
          padding: EdgeInsets.only(bottom: index == items.length - 1 ? 0 : 12),
          child: _iuranCard(context, item),
        );
      }),
    );
  }

  Widget _iuranCard(BuildContext context, IuranItem item) {
    final isLunas = item.status == 'Lunas';
    final statusColor = isLunas ? IuranPage.green : IuranPage.orange;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(_isSmall(context) ? 13 : 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: _softShadow(),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: _isSmall(context) ? 42 : 46,
                height: _isSmall(context) ? 42 : 46,
                decoration: const BoxDecoration(
                  color: IuranPage.primaryRed,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.receipt_long_rounded,
                  color: Colors.white,
                  size: _isSmall(context) ? 22 : 24,
                ),
              ),
              SizedBox(width: _isSmall(context) ? 10 : 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${item.judulTagihan} ${_monthName(item.bulan)} ${item.tahun}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _style(
                        context,
                        size: 12.5,
                        weight: FontWeight.w600,
                        color: IuranPage.textDark,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _isKetuaLogin
                          ? '${item.namaWarga} • ${item.nomorRumah}'
                          : item.nomorRumah,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _style(
                        context,
                        size: 10.2,
                        weight: FontWeight.w500,
                        color: IuranPage.textGrey,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _rupiah(item.nominal),
                      style: _style(
                        context,
                        size: 11.2,
                        weight: FontWeight.w500,
                        color: IuranPage.textDark,
                      ),
                    ),
                    if (item.tanggalBayar != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Dibayar: ${item.tanggalBayar!.day}/${item.tanggalBayar!.month}/${item.tanggalBayar!.year}',
                        style: _style(
                          context,
                          size: 9.5,
                          weight: FontWeight.w500,
                          color: IuranPage.textGrey,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: _isSmall(context) ? 8 : 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  item.status,
                  style: _style(
                    context,
                    size: 9.5,
                    weight: FontWeight.w600,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          if (!isLunas && !_isKetuaLogin) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 42,
              child: ElevatedButton.icon(
                onPressed: () => _bayarIuran(item),
                icon: const Icon(Icons.payments_rounded, size: 18),
                label: Text(
                  'Bayar Sekarang',
                  style: _style(
                    context,
                    size: 12,
                    weight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: IuranPage.primaryRed,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
              ),
            ),
          ],
          if (_isKetuaLogin) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 40,
              child: OutlinedButton.icon(
                onPressed: () => _hapusIuran(item),
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                label: Text(
                  'Hapus Tagihan',
                  style: _style(
                    context,
                    size: 11.5,
                    weight: FontWeight.w600,
                    color: IuranPage.primaryRed,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: IuranPage.primaryRed,
                  side: BorderSide(
                    color: IuranPage.primaryRed.withOpacity(0.28),
                  ),
                  backgroundColor: IuranPage.redSoft.withOpacity(0.55),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
              ),
            ),
          ],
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
                active: true,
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

class _AddIuranSheet extends StatefulWidget {
  final List<_BillingResident> residents;
  final String Function(int month) monthName;

  const _AddIuranSheet({required this.residents, required this.monthName});

  @override
  State<_AddIuranSheet> createState() => _AddIuranSheetState();
}

class _AddIuranSheetState extends State<_AddIuranSheet> {
  final TextEditingController _judulController = TextEditingController(
    text: 'Iuran Bulanan',
  );
  final TextEditingController _nominalController = TextEditingController(
    text: '100000',
  );

  DateTime _selectedMonth = DateTime.now();

  @override
  void dispose() {
    _judulController.dispose();
    _nominalController.dispose();
    super.dispose();
  }

  Future<void> _pickMonth() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedMonth,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: 'Pilih Bulan Tagihan',
      confirmText: 'Pilih',
      cancelText: 'Batal',
    );

    if (pickedDate == null || !mounted) return;

    setState(() {
      _selectedMonth = DateTime(pickedDate.year, pickedDate.month);
    });
  }

  void _submit() {
    final judul = _judulController.text.trim();
    final nominal = int.tryParse(_nominalController.text.trim()) ?? 0;

    if (judul.isEmpty || nominal <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Judul tagihan dan nominal wajib diisi.',
            style: TextStyle(fontFamily: IuranPage.appFont),
          ),
          backgroundColor: IuranPage.primaryRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (widget.residents.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Belum ada data warga untuk dibuatkan tagihan.',
            style: TextStyle(fontFamily: IuranPage.appFont),
          ),
          backgroundColor: IuranPage.primaryRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final now = DateTime.now();

    final items =
        widget.residents.map((resident) {
          return IuranItem(
            id:
                'iuran_${resident.idUser}_${_selectedMonth.year}_${_selectedMonth.month}_${now.microsecondsSinceEpoch}',
            wargaId: resident.idUser,
            namaWarga: resident.nama,
            nomorRumah: resident.nomorLabel,
            judulTagihan: judul,
            bulan: _selectedMonth.month,
            tahun: _selectedMonth.year,
            nominal: nominal,
            status: 'Belum Bayar',
            createdAt: now,
          );
        }).toList();

    Navigator.pop(context, items);
  }

  TextStyle _style(
    BuildContext context, {
    required double size,
    required FontWeight weight,
    required Color color,
    double height = 1.2,
  }) {
    return TextStyle(
      fontFamily: IuranPage.appFont,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
    );
  }

  InputDecoration _inputDecoration(BuildContext context, {String? hintText}) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: _style(
        context,
        size: 11.5,
        weight: FontWeight.w500,
        color: IuranPage.textGrey,
      ),
      filled: true,
      fillColor: const Color(0xFFF9FAFB),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: IuranPage.primaryRed.withOpacity(0.35)),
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
          weight: FontWeight.w600,
          color: IuranPage.textDark,
        ),
      ),
    );
  }

  Widget _allResidentsInfo(BuildContext context) {
    final count = widget.residents.length;
    final previewNames = widget.residents
        .take(3)
        .map((resident) => resident.nama)
        .join(', ');
    final moreCount = count > 3 ? ' dan ${count - 3} warga lainnya' : '';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: IuranPage.primaryRed.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: IuranPage.primaryRed.withOpacity(0.14)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: IuranPage.primaryRed.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.groups_rounded,
              color: IuranPage.primaryRed,
              size: 21,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tagihan untuk semua warga',
                  style: _style(
                    context,
                    size: 12.5,
                    weight: FontWeight.w600,
                    color: IuranPage.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  count == 0
                      ? 'Belum ada warga terdaftar.'
                      : '$count warga akan dibuatkan tagihan otomatis.',
                  style: _style(
                    context,
                    size: 11,
                    weight: FontWeight.w500,
                    color: IuranPage.textGrey,
                    height: 1.35,
                  ),
                ),
                if (previewNames.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    '$previewNames$moreCount',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: _style(
                      context,
                      size: 10.5,
                      weight: FontWeight.w500,
                      color: IuranPage.textGrey,
                      height: 1.35,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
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
                Center(
                  child: Container(
                    width: 42,
                    height: 5,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD1D5DB),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Buat Tagihan Iuran',
                  style: _style(
                    context,
                    size: 17,
                    weight: FontWeight.w700,
                    color: IuranPage.textDark,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Tagihan akan dibuat otomatis untuk semua warga yang terdaftar pada data warga.',
                  style: _style(
                    context,
                    size: 11.5,
                    weight: FontWeight.w500,
                    color: IuranPage.textGrey,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 18),
                _inputLabel(context, 'Warga'),
                _allResidentsInfo(context),
                const SizedBox(height: 14),
                _inputLabel(context, 'Judul Tagihan'),
                TextField(
                  controller: _judulController,
                  textInputAction: TextInputAction.next,
                  decoration: _inputDecoration(
                    context,
                    hintText: 'Contoh: Iuran Bulanan',
                  ),
                  style: _style(
                    context,
                    size: 12.5,
                    weight: FontWeight.w600,
                    color: IuranPage.textDark,
                  ),
                ),
                const SizedBox(height: 14),
                _inputLabel(context, 'Bulan Tagihan'),
                InkWell(
                  onTap: _pickMonth,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    height: 52,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF9FAFB),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.calendar_month_rounded,
                          color: IuranPage.primaryRed,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${widget.monthName(_selectedMonth.month)} ${_selectedMonth.year}',
                            style: _style(
                              context,
                              size: 12.5,
                              weight: FontWeight.w600,
                              color: IuranPage.textDark,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: IuranPage.textGrey,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                _inputLabel(context, 'Nominal'),
                TextField(
                  controller: _nominalController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: _inputDecoration(
                    context,
                    hintText: 'Contoh: 100000',
                  ),
                  style: _style(
                    context,
                    size: 12.5,
                    weight: FontWeight.w600,
                    color: IuranPage.textDark,
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: _submit,
                    icon: const Icon(Icons.save_rounded),
                    label: Text(
                      'Simpan untuk Semua Warga',
                      style: _style(
                        context,
                        size: 13,
                        weight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: IuranPage.primaryRed,
                      foregroundColor: Colors.white,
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
            color: active ? IuranPage.primaryRed : const Color(0xFF9E9E9E),
            size: small ? 20 : 22,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: IuranPage.appFont,
              color: active ? IuranPage.primaryRed : const Color(0xFF9E9E9E),
              fontSize: small ? 9.5 : 10.5,
              fontWeight: active ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
