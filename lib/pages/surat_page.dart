// surat_page.dart
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'iuran_page.dart';
import 'pengaturan_page.dart';

class SuratPage extends StatefulWidget {
  const SuratPage({super.key});

  static const String appFont = 'Poppins';

  static const Color primaryRed = Color(0xFFEF2028);
  static const Color backgroundGrey = Color(0xFFF5F6FA);
  static const Color textDark = Color(0xFF111827);
  static const Color textGrey = Color(0xFF6B7280);
  static const Color borderGrey = Color(0xFFC9C9D9);
  static const Color green = Color(0xFF17B857);

  @override
  State<SuratPage> createState() => _SuratPageState();
}

class SuratItem {
  final String id;
  final String title;
  final String namaWarga;
  final String tempatTanggalLahir;
  final String nik;
  final String nomorKtp;
  final String jenisKelamin;
  final String status;
  final String pekerjaan;
  final String alamat;
  final String kodeSurat;
  final String keperluan;
  final DateTime createdAt;
  final DateTime tanggalSurat;
  final String jamSurat;
  final String wordFileName;

  const SuratItem({
    required this.id,
    required this.title,
    required this.namaWarga,
    required this.tempatTanggalLahir,
    required this.nik,
    required this.nomorKtp,
    required this.jenisKelamin,
    required this.status,
    required this.pekerjaan,
    required this.alamat,
    required this.kodeSurat,
    required this.keperluan,
    required this.createdAt,
    required this.tanggalSurat,
    required this.jamSurat,
    required this.wordFileName,
  });

  String get nomorSuratValue {
    return kodeSurat
        .replaceFirst(
          RegExp(r'^(Kode Surat|Nomor)\s*:\s*', caseSensitive: false),
          '',
        )
        .trim();
  }

  String get nomorSuratDisplay {
    final value = kodeSurat.trim();

    if (value.toLowerCase().startsWith('nomor:') ||
        value.toLowerCase().startsWith('kode surat:')) {
      return value;
    }

    return 'Nomor: $value';
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'namaWarga': namaWarga,
      'tempatTanggalLahir': tempatTanggalLahir,
      'nik': nik,
      'nomorKtp': nomorKtp,
      'noKtp': nomorKtp,
      'jenisKelamin': jenisKelamin,
      'status': status,
      'pekerjaan': pekerjaan,
      'alamat': alamat,
      'kodeSurat': kodeSurat,
      'keperluan': keperluan,
      'createdAt': createdAt.toIso8601String(),
      'tanggalSurat': tanggalSurat.toIso8601String(),
      'jamSurat': jamSurat,
      'wordFileName': wordFileName,
    };
  }

  factory SuratItem.fromJson(Map<String, dynamic> json) {
    final nikValue = json['nik'] as String? ?? '';
    final nomorKtpValue =
        json['nomorKtp'] as String? ??
        json['nomor_ktp'] as String? ??
        json['noKtp'] as String? ??
        json['no_ktp'] as String? ??
        nikValue;

    return SuratItem(
      id:
          json['id'] as String? ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      title: json['title'] as String? ?? 'Surat Keterangan',
      namaWarga: json['namaWarga'] as String? ?? '',
      tempatTanggalLahir: json['tempatTanggalLahir'] as String? ?? '',
      nik: nikValue,
      nomorKtp: nomorKtpValue,
      jenisKelamin: json['jenisKelamin'] as String? ?? 'Laki-laki',
      status: json['status'] as String? ?? 'Belum Menikah',
      pekerjaan: json['pekerjaan'] as String? ?? 'Karyawan Swasta',
      alamat: json['alamat'] as String? ?? '',
      kodeSurat: json['kodeSurat'] as String? ?? '',
      keperluan: json['keperluan'] as String? ?? '',
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      tanggalSurat:
          DateTime.tryParse(json['tanggalSurat'] as String? ?? '') ??
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      jamSurat: json['jamSurat'] as String? ?? '-',
      wordFileName: json['wordFileName'] as String? ?? 'surat.docx',
    );
  }
}

class _SuratPageState extends State<SuratPage> {
  static const String _storageKey = 'surat_items_v2';
  static const String _templatePath =
      'assets/templates/template_surat_keterangan.docx';

  final TextEditingController _searchController = TextEditingController();

  List<SuratItem> _suratItems = [];
  bool _isLoading = true;
  bool _isGeneratingWord = false;

  @override
  void initState() {
    super.initState();
    _loadSuratItems();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<SuratItem> get _defaultSuratItems {
    return [
      SuratItem(
        id: '1',
        title: 'Surat Keterangan',
        namaWarga: 'Budianto',
        tempatTanggalLahir: 'Jakarta, 12 Mei 1999',
        nik: '3276011205990001',
        nomorKtp: '3276011205990001',
        jenisKelamin: 'Laki-laki',
        status: 'Belum Menikah',
        pekerjaan: 'Karyawan Swasta',
        alamat: 'Jl. Melati No. 12, RT 03 RW 012',
        kodeSurat: 'Nomor: 001/SKT/RT003/RW012/V/2026',
        keperluan: 'keperluan administrasi domisili.',
        createdAt: DateTime(2026, 5, 12),
        tanggalSurat: DateTime(2026, 5, 12),
        jamSurat: '09:00',
        wordFileName: 'surat_keterangan_budianto.docx',
      ),
      SuratItem(
        id: '2',
        title: 'Surat Keterangan',
        namaWarga: 'Siti Aminah',
        tempatTanggalLahir: 'Jakarta, 22 Juni 1998',
        nik: '3276012206980002',
        nomorKtp: '3276012206980002',
        jenisKelamin: 'Perempuan',
        status: 'Menikah',
        pekerjaan: 'Belum Bekerja',
        alamat: 'Jl. Anggrek No. 8, RT 03 RW 012',
        kodeSurat: 'Nomor: 002/SKT/RT003/RW012/V/2026',
        keperluan: 'izin kegiatan keluarga.',
        createdAt: DateTime(2026, 5, 12),
        tanggalSurat: DateTime(2026, 5, 12),
        jamSurat: '10:00',
        wordFileName: 'surat_keterangan_siti_aminah.docx',
      ),
      SuratItem(
        id: '3',
        title: 'Surat Keterangan',
        namaWarga: 'Rahmat Hidayat',
        tempatTanggalLahir: 'Jakarta, 17 Juli 2001',
        nik: '3276011707010003',
        nomorKtp: '3276011707010003',
        jenisKelamin: 'Laki-laki',
        status: 'Belum Menikah',
        pekerjaan: 'Pegawai Negeri Sipil',
        alamat: 'Jl. Mawar No. 21, RT 03 RW 012',
        kodeSurat: 'Nomor: 003/SKT/RT003/RW012/V/2026',
        keperluan: 'keperluan pengajuan bantuan.',
        createdAt: DateTime(2026, 5, 12),
        tanggalSurat: DateTime(2026, 5, 12),
        jamSurat: '13:00',
        wordFileName: 'surat_keterangan_rahmat_hidayat.docx',
      ),
    ];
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

  Future<void> _loadSuratItems() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedData = prefs.getString(_storageKey);

      if (savedData == null || savedData.isEmpty) {
        if (!mounted) return;

        setState(() {
          _suratItems = _defaultSuratItems;
          _isLoading = false;
        });

        await _saveSuratItems();
        return;
      }

      final decoded = jsonDecode(savedData);

      if (decoded is! List) {
        throw const FormatException('Format data surat tidak valid');
      }

      final items =
          decoded.whereType<Map>().map((item) {
            return SuratItem.fromJson(Map<String, dynamic>.from(item));
          }).toList();

      if (!mounted) return;

      setState(() {
        _suratItems = items;
        _isLoading = false;
      });
    } catch (error) {
      debugPrint('Gagal load surat: $error');

      if (!mounted) return;

      setState(() {
        _suratItems = _defaultSuratItems;
        _isLoading = false;
      });

      await _saveSuratItems();
    }
  }

  Future<void> _saveSuratItems() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(
      _suratItems.map((item) => item.toJson()).toList(),
    );

    await prefs.setString(_storageKey, encoded);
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
    if (width < 430) return 22;
    if (width < 600) return 24;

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
      fontFamily: SuratPage.appFont,
      fontSize: _font(context, size),
      fontWeight: weight,
      color: color,
      height: height,
    );
  }

  List<SuratItem> get _filteredSurat {
    final query = _searchController.text.trim().toLowerCase();

    if (query.isEmpty) return _suratItems;

    return _suratItems.where((item) {
      return item.title.toLowerCase().contains(query) ||
          item.namaWarga.toLowerCase().contains(query) ||
          item.tempatTanggalLahir.toLowerCase().contains(query) ||
          item.nik.toLowerCase().contains(query) ||
          item.nomorKtp.toLowerCase().contains(query) ||
          item.jenisKelamin.toLowerCase().contains(query) ||
          item.status.toLowerCase().contains(query) ||
          item.pekerjaan.toLowerCase().contains(query) ||
          item.kodeSurat.toLowerCase().contains(query) ||
          item.keperluan.toLowerCase().contains(query) ||
          item.alamat.toLowerCase().contains(query);
    }).toList();
  }

  String _dateLabel(DateTime date) {
    return 'Dibuat ${_fullDateLabel(date)}';
  }

  String _fullDateLabel(DateTime date) {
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

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _romanMonth(int month) {
    const roman = [
      'I',
      'II',
      'III',
      'IV',
      'V',
      'VI',
      'VII',
      'VIII',
      'IX',
      'X',
      'XI',
      'XII',
    ];

    return roman[month - 1];
  }

  String _generateKodeSurat(String title) {
    final now = DateTime.now();
    final nomor = (_suratItems.length + 1).toString().padLeft(3, '0');
    final lowerTitle = title.toLowerCase();

    String jenis = 'SKT';

    if (lowerTitle.contains('izin')) jenis = 'SI';
    if (lowerTitle.contains('pengantar')) jenis = 'SP';
    if (lowerTitle.contains('domisili')) jenis = 'SD';

    return 'Nomor: $nomor/$jenis/RT003/RW012/${_romanMonth(now.month)}/${now.year}';
  }

  String _cleanFilePart(String value) {
    final cleaned = value
        .toLowerCase()
        .trim()
        .replaceAll(RegExp(r'[^a-z0-9\s_]'), '')
        .replaceAll(RegExp(r'\s+'), '_');

    return cleaned.isEmpty ? 'surat' : cleaned;
  }

  String _generateWordFileName(String title, String name) {
    final cleanTitle = _cleanFilePart(title);
    final cleanName = _cleanFilePart(name);

    return '${cleanTitle}_$cleanName.docx';
  }

  void _showMessage(
    String message, {
    Color backgroundColor = SuratPage.primaryRed,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontFamily: SuratPage.appFont),
        ),
        backgroundColor: backgroundColor,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  SuratItem? _getCurrentItem(String id) {
    final index = _suratItems.indexWhere((item) => item.id == id);

    if (index == -1) return null;

    return _suratItems[index];
  }

  String _escapeXml(String value) {
    return value
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&apos;');
  }

  String _replacePlaceholderInXml({
    required String xml,
    required String placeholder,
    required String value,
  }) {
    var result = xml.replaceAll(placeholder, value);

    final flexiblePattern = placeholder
        .split('')
        .map(RegExp.escape)
        .join(r'(?:<[^>]+>)*');

    result = result.replaceAll(RegExp(flexiblePattern), value);

    return result;
  }

  Future<Uint8List?> _buildWordBytes(SuratItem item) async {
    final templateData = await rootBundle.load(_templatePath);

    final templateBytes = Uint8List.fromList(
      templateData.buffer.asUint8List(
        templateData.offsetInBytes,
        templateData.lengthInBytes,
      ),
    );

    final oldArchive = ZipDecoder().decodeBytes(templateBytes);
    final newArchive = Archive();

    final replacements = <String, String>{
      '{kode_surat}': item.nomorSuratDisplay,
      '{nomor_surat}': item.nomorSuratValue,
      '{nomor}': item.nomorSuratValue,
      '{jenis_surat}': item.title.toUpperCase(),
      '{nama}': item.namaWarga,
      '{tempat_tanggal_lahir}': item.tempatTanggalLahir,
      '{ttl}': item.tempatTanggalLahir,
      '{nik}': item.nik,
      '{nomor_ktp}': item.nomorKtp,
      '{no_ktp}': item.nomorKtp,
      '{ktp}': item.nomorKtp,
      '{jenis_kelamin}': item.jenisKelamin,
      '{status}': item.status,
      '{pekerjaan}': item.pekerjaan,
      '{pekerjaan)': item.pekerjaan,
      '{alamat}': item.alamat,
      '{keperluan}': item.keperluan,
      '{tanggal_surat}': _fullDateLabel(item.tanggalSurat),
    };

    for (final file in oldArchive.files) {
      final isXmlFile =
          file.name == 'word/document.xml' ||
          file.name.startsWith('word/header') ||
          file.name.startsWith('word/footer');

      if (file.isFile && isXmlFile) {
        final content = file.content;

        if (content is List<int>) {
          var xml = utf8.decode(content);

          replacements.forEach((placeholder, value) {
            xml = _replacePlaceholderInXml(
              xml: xml,
              placeholder: placeholder,
              value: _escapeXml(value),
            );
          });

          final encodedXml = utf8.encode(xml);

          newArchive.addFile(
            ArchiveFile(file.name, encodedXml.length, encodedXml),
          );
        } else {
          newArchive.addFile(file);
        }
      } else {
        newArchive.addFile(file);
      }
    }

    final outputBytes = ZipEncoder().encode(newArchive);

    if (outputBytes == null || outputBytes.isEmpty) {
      return null;
    }

    return Uint8List.fromList(outputBytes);
  }

  Future<File> _saveWordToAppFolder(
    SuratItem item,
    Uint8List outputBytes,
  ) async {
    final directory = await getApplicationDocumentsDirectory();
    final file = File('${directory.path}/${item.wordFileName}');

    await file.writeAsBytes(outputBytes, flush: true);

    return file;
  }

  Future<File> _saveWordToTemporaryFolder(
    SuratItem item,
    Uint8List outputBytes,
  ) async {
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/${item.wordFileName}');

    await file.writeAsBytes(outputBytes, flush: true);

    return file;
  }

  Future<void> _deleteGeneratedWordFile(SuratItem item) async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final file = File('${directory.path}/${item.wordFileName}');

      if (await file.exists()) {
        await file.delete();
      }
    } catch (error) {
      debugPrint('Gagal menghapus file Word: $error');
    }
  }

  Future<void> _createSuratWordSilently(SuratItem item) async {
    try {
      final outputBytes = await _buildWordBytes(item);

      if (outputBytes == null || outputBytes.isEmpty) {
        if (mounted) {
          _showMessage('Data surat tersimpan, tetapi file Word kosong.');
        }

        return;
      }

      final savedFile = await _saveWordToAppFolder(item, outputBytes);
      debugPrint('File Word otomatis dibuat di: ${savedFile.path}');
    } catch (error, stackTrace) {
      debugPrint('Gagal membuat Word otomatis: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (mounted) {
        _showMessage('Data surat tersimpan, tetapi file Word gagal dibuat.');
      }
    }
  }

  Future<void> _generateSuratWord(SuratItem item) async {
    if (_isGeneratingWord) return;

    setState(() {
      _isGeneratingWord = true;
    });

    try {
      final outputBytes = await _buildWordBytes(item);

      if (outputBytes == null || outputBytes.isEmpty) {
        _showMessage('Gagal membuat file Word. Hasil generate kosong.');
        return;
      }

      final savedFile = await _saveWordToAppFolder(item, outputBytes);
      final shareFile = await _saveWordToTemporaryFolder(item, outputBytes);

      debugPrint('File Word tersimpan di aplikasi: ${savedFile.path}');
      debugPrint('File Word siap dibagikan: ${shareFile.path}');

      await Share.shareXFiles([
        XFile(shareFile.path),
      ], text: 'File surat berhasil dibuat.');

      _showMessage(
        'File Word berhasil dibuat. Pilih tempat menyimpan file.',
        backgroundColor: SuratPage.green,
      );
    } on FlutterError catch (error, stackTrace) {
      debugPrint('FlutterError saat membuat Word: $error');
      debugPrintStack(stackTrace: stackTrace);

      _showMessage('Gagal membuat Word. Cek template dan pubspec.yaml.');
    } catch (error, stackTrace) {
      debugPrint('Error saat membuat Word: $error');
      debugPrintStack(stackTrace: stackTrace);

      _showMessage('Gagal membuat Word: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isGeneratingWord = false;
        });
      }
    }
  }

  Future<void> _openAddSuratSheet() async {
    final newItem = await showModalBottomSheet<SuratItem>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return _AddSuratSheet(
          textStyleBuilder: _textStyle,
          inputDecorationBuilder: _inputDecoration,
          inputTextStyleBuilder: _inputTextStyle,
          inputLabelBuilder: _inputLabel,
          pickerBoxBuilder: _pickerBox,
          fullDateLabel: _fullDateLabel,
          horizontalPadding: _horizontalPadding,
          generateKodeSurat: _generateKodeSurat,
          generateWordFileName: _generateWordFileName,
          showMessage: _showMessage,
        );
      },
    );

    if (newItem == null || !mounted) return;

    setState(() {
      _suratItems = [newItem, ..._suratItems];
    });

    await _saveSuratItems();

    if (!mounted) return;

    _showMessage(
      'Surat berhasil dibuat dan masuk ke daftar.',
      backgroundColor: SuratPage.green,
    );

    unawaited(_createSuratWordSilently(newItem));
  }

  Future<void> _deleteSuratItem(SuratItem item) async {
    final currentItem = _getCurrentItem(item.id) ?? item;
    final confirmed = await _showDeleteConfirm(currentItem);

    if (!confirmed || !mounted) return;

    setState(() {
      _suratItems.removeWhere((surat) => surat.id == currentItem.id);
    });

    await _saveSuratItems();
    await _deleteGeneratedWordFile(currentItem);

    if (!mounted) return;

    _showMessage('Surat berhasil dihapus.', backgroundColor: SuratPage.green);
  }

  Future<bool> _showDeleteConfirm(SuratItem item) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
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
                  color: SuratPage.primaryRed.withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.delete_outline_rounded,
                  color: SuratPage.primaryRed,
                  size: 34,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Hapus Surat?',
                style: _textStyle(
                  context,
                  size: 16,
                  weight: FontWeight.w600,
                  color: SuratPage.textDark,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Yakin ingin menghapus ${item.title} atas nama ${item.namaWarga}?',
                textAlign: TextAlign.center,
                style: _textStyle(
                  context,
                  size: 12,
                  weight: FontWeight.w400,
                  color: SuratPage.textGrey,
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
                          foregroundColor: SuratPage.textGrey,
                          side: BorderSide.none,
                          backgroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(9),
                          ),
                        ),
                        onPressed: () => Navigator.pop(dialogContext, false),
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
                          backgroundColor: SuratPage.primaryRed,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(9),
                          ),
                        ),
                        onPressed: () => Navigator.pop(dialogContext, true),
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

  TextStyle _inputTextStyle(BuildContext context) {
    return _textStyle(
      context,
      size: 12.5,
      weight: FontWeight.w500,
      color: SuratPage.textDark,
    );
  }

  Widget _inputLabel(BuildContext context, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Text(
        label,
        style: _textStyle(
          context,
          size: 11.5,
          weight: FontWeight.w600,
          color: SuratPage.textDark,
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(BuildContext context, {String? hintText}) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: _textStyle(
        context,
        size: 11.5,
        weight: FontWeight.w500,
        color: SuratPage.textGrey,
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
        borderSide: BorderSide.none,
      ),
    );
  }

  Widget _pickerBox(
    BuildContext context, {
    required String label,
    required String value,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _inputLabel(context, label),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(14),
              boxShadow: _softShadow(),
            ),
            child: Row(
              children: [
                Icon(icon, color: SuratPage.primaryRed, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _textStyle(
                      context,
                      size: 11,
                      weight: FontWeight.w500,
                      color: SuratPage.textDark,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _openDetailSheet(SuratItem item) async {
    final currentItem = _getCurrentItem(item.id) ?? item;

    final action = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return _DetailSuratSheet(
          item: currentItem,
          textStyleBuilder: _textStyle,
          horizontalPadding: _horizontalPadding,
          fullDateLabel: _fullDateLabel,
          detailRowBuilder: _detailRow,
          buttonTextStyleBuilder: _buttonTextStyle,
        );
      },
    );

    if (!mounted) return;

    final latestItem = _getCurrentItem(currentItem.id) ?? currentItem;

    if (action == 'download') {
      await _generateSuratWord(latestItem);
    } else if (action == 'delete') {
      await _deleteSuratItem(latestItem);
    }
  }

  TextStyle _buttonTextStyle(BuildContext context) {
    return _textStyle(
      context,
      size: 12.5,
      weight: FontWeight.w600,
      color: Colors.white,
    );
  }

  Widget _detailRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: _textStyle(
                context,
                size: 11,
                weight: FontWeight.w500,
                color: SuratPage.textGrey,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: _textStyle(
                context,
                size: 11,
                weight: FontWeight.w500,
                color: SuratPage.textDark,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _printSurat(SuratItem item) async {
    final latestItem = _getCurrentItem(item.id) ?? item;
    await _generateSuratWord(latestItem);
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
    final filteredItems = _filteredSurat;

    return Theme(
      data: Theme.of(context).copyWith(
        textTheme: Theme.of(
          context,
        ).textTheme.apply(fontFamily: SuratPage.appFont),
      ),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: SuratPage.primaryRed,
          statusBarIconBrightness: Brightness.light,
          systemNavigationBarColor: Colors.white,
          systemNavigationBarIconBrightness: Brightness.dark,
        ),
        child: Scaffold(
          backgroundColor: SuratPage.backgroundGrey,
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
                          child: Column(
                            children: [
                              _buildSearchSection(context),
                              Expanded(
                                child:
                                    _isLoading
                                        ? const Center(
                                          child: CircularProgressIndicator(
                                            color: SuratPage.primaryRed,
                                          ),
                                        )
                                        : filteredItems.isEmpty
                                        ? _emptyState(context)
                                        : ListView.separated(
                                          physics:
                                              const BouncingScrollPhysics(),
                                          padding: EdgeInsets.fromLTRB(
                                            _horizontalPadding(context),
                                            0,
                                            _horizontalPadding(context),
                                            110 +
                                                MediaQuery.of(
                                                  context,
                                                ).viewPadding.bottom,
                                          ),
                                          itemBuilder: (context, index) {
                                            final item = filteredItems[index];

                                            return SuratCard(
                                              item: item,
                                              dateText: _dateLabel(
                                                item.createdAt,
                                              ),
                                              textStyleBuilder: _textStyle,
                                              isSmall: _isSmall(context),
                                              onTap:
                                                  () => _openDetailSheet(item),
                                              onPrint: () => _printSurat(item),
                                              onDelete:
                                                  () => _deleteSuratItem(item),
                                            );
                                          },
                                          separatorBuilder: (context, index) {
                                            return SizedBox(
                                              height:
                                                  _isSmall(context) ? 10 : 12,
                                            );
                                          },
                                          itemCount: filteredItems.length,
                                        ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (_isGeneratingWord)
                  Container(
                    color: Colors.black.withOpacity(0.25),
                    child: const Center(
                      child: CircularProgressIndicator(
                        color: SuratPage.primaryRed,
                      ),
                    ),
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
      color: SuratPage.primaryRed,
      padding: EdgeInsets.fromLTRB(
        _horizontalPadding(context),
        topPadding + 22,
        _horizontalPadding(context),
        _isSmall(context) ? 12 : 14,
      ),
      child: Row(
        children: [
          InkWell(
            onTap: () => Navigator.maybePop(context),
            borderRadius: BorderRadius.circular(99),
            child: Container(
              width: 42,
              height: 42,
              alignment: Alignment.center,
              child: const Icon(
                Icons.arrow_back_rounded,
                color: Colors.white,
                size: 24,
              ),
            ),
          ),
          Expanded(
            child: Text(
              'Surat',
              textAlign: TextAlign.center,
              style: _textStyle(
                context,
                size: 16,
                weight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 42),
        ],
      ),
    );
  }

  Widget _buildSearchSection(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        _horizontalPadding(context),
        _isSmall(context) ? 14 : 16,
        _horizontalPadding(context),
        _isSmall(context) ? 12 : 14,
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: _isSmall(context) ? 52 : 56,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                boxShadow: _softShadow(),
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  border: InputBorder.none,
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: Colors.grey.shade600,
                    size: _isSmall(context) ? 23 : 25,
                  ),
                  hintText: 'Cari surat......',
                  hintStyle: _textStyle(
                    context,
                    size: 11.5,
                    weight: FontWeight.w500,
                    color: SuratPage.textGrey,
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 16),
                ),
                style: _textStyle(
                  context,
                  size: 12.5,
                  weight: FontWeight.w500,
                  color: SuratPage.textDark,
                ),
              ),
            ),
          ),
          SizedBox(width: _isSmall(context) ? 8 : 10),
          InkWell(
            onTap: _openAddSuratSheet,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: _isSmall(context) ? 52 : 56,
              height: _isSmall(context) ? 52 : 56,
              decoration: BoxDecoration(
                color: SuratPage.primaryRed,
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: SuratPage.primaryRed.withOpacity(0.28),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(
                Icons.add_rounded,
                color: Colors.white,
                size: _isSmall(context) ? 31 : 34,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: _horizontalPadding(context)),
      child: Center(
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: _softShadow(),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.search_off_rounded,
                color: SuratPage.textGrey,
                size: 42,
              ),
              const SizedBox(height: 10),
              Text(
                'Surat tidak ditemukan',
                textAlign: TextAlign.center,
                style: _textStyle(
                  context,
                  size: 12.5,
                  weight: FontWeight.w600,
                  color: SuratPage.textDark,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Coba gunakan kata kunci lain.',
                textAlign: TextAlign.center,
                style: _textStyle(
                  context,
                  size: 11,
                  weight: FontWeight.w500,
                  color: SuratPage.textGrey,
                ),
              ),
            ],
          ),
        ),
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

class _AddSuratSheet extends StatefulWidget {
  final TextStyle Function(
    BuildContext context, {
    required double size,
    required FontWeight weight,
    required Color color,
    double height,
  })
  textStyleBuilder;
  final InputDecoration Function(BuildContext context, {String? hintText})
  inputDecorationBuilder;
  final TextStyle Function(BuildContext context) inputTextStyleBuilder;
  final Widget Function(BuildContext context, String label) inputLabelBuilder;
  final Widget Function(
    BuildContext context, {
    required String label,
    required String value,
    required IconData icon,
    required VoidCallback onTap,
  })
  pickerBoxBuilder;
  final String Function(DateTime date) fullDateLabel;
  final double Function(BuildContext context) horizontalPadding;
  final String Function(String title) generateKodeSurat;
  final String Function(String title, String name) generateWordFileName;
  final void Function(String message, {Color backgroundColor}) showMessage;

  const _AddSuratSheet({
    required this.textStyleBuilder,
    required this.inputDecorationBuilder,
    required this.inputTextStyleBuilder,
    required this.inputLabelBuilder,
    required this.pickerBoxBuilder,
    required this.fullDateLabel,
    required this.horizontalPadding,
    required this.generateKodeSurat,
    required this.generateWordFileName,
    required this.showMessage,
  });

  @override
  State<_AddSuratSheet> createState() => _AddSuratSheetState();
}

class _AddSuratSheetState extends State<_AddSuratSheet> {
  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _tempatTanggalLahirController =
      TextEditingController();
  final TextEditingController _nikController = TextEditingController();
  final TextEditingController _nomorKtpController = TextEditingController();
  final TextEditingController _alamatController = TextEditingController();
  final TextEditingController _keperluanController = TextEditingController();

  String _selectedType = 'Surat Keterangan';
  String _selectedJenisKelamin = 'Laki-laki';
  String _selectedStatus = 'Belum Menikah';
  String _selectedPekerjaan = 'Karyawan Swasta';
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = TimeOfDay.now();

  @override
  void dispose() {
    _namaController.dispose();
    _tempatTanggalLahirController.dispose();
    _nikController.dispose();
    _nomorKtpController.dispose();
    _alamatController.dispose();
    _keperluanController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (pickedDate == null || !mounted) return;

    setState(() {
      _selectedDate = pickedDate;
    });
  }

  Future<void> _pickTime() async {
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );

    if (pickedTime == null || !mounted) return;

    setState(() {
      _selectedTime = pickedTime;
    });
  }

  void _submit() {
    FocusScope.of(context).unfocus();

    final nama = _namaController.text.trim();
    final tempatTanggalLahir = _tempatTanggalLahirController.text.trim();
    final nik = _nikController.text.trim();
    final nomorKtpRaw = _nomorKtpController.text.trim();
    final nomorKtp = nomorKtpRaw.isEmpty ? nik : nomorKtpRaw;
    final alamat = _alamatController.text.trim();
    final keperluan = _keperluanController.text.trim();

    if (nama.isEmpty ||
        tempatTanggalLahir.isEmpty ||
        nik.isEmpty ||
        alamat.isEmpty ||
        keperluan.isEmpty) {
      widget.showMessage('Lengkapi semua data surat terlebih dahulu');
      return;
    }

    if (nik.length != 16) {
      widget.showMessage('NIK harus berisi 16 digit');
      return;
    }

    if (nomorKtp.length != 16) {
      widget.showMessage('Nomor KTP harus berisi 16 digit');
      return;
    }

    final now = DateTime.now();

    final newItem = SuratItem(
      id: now.millisecondsSinceEpoch.toString(),
      title: _selectedType,
      namaWarga: nama,
      tempatTanggalLahir: tempatTanggalLahir,
      nik: nik,
      nomorKtp: nomorKtp,
      jenisKelamin: _selectedJenisKelamin,
      status: _selectedStatus,
      pekerjaan: _selectedPekerjaan,
      alamat: alamat,
      kodeSurat: widget.generateKodeSurat(_selectedType),
      keperluan: keperluan,
      createdAt: now,
      tanggalSurat: _selectedDate,
      jamSurat: _selectedTime.format(context),
      wordFileName: widget.generateWordFileName(_selectedType, nama),
    );

    Navigator.of(context).pop(newItem);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              widget.horizontalPadding(context),
              18,
              widget.horizontalPadding(context),
              24,
            ),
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
                  'Buat Surat',
                  style: widget.textStyleBuilder(
                    context,
                    size: 17,
                    weight: FontWeight.w600,
                    color: SuratPage.textDark,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Isi data surat sesuai template, lalu tekan tombol Buat Surat. File Word akan dibuat otomatis.',
                  style: widget.textStyleBuilder(
                    context,
                    size: 11.5,
                    weight: FontWeight.w500,
                    color: SuratPage.textGrey,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 18),
                widget.inputLabelBuilder(context, 'Jenis Surat'),
                DropdownButtonFormField<String>(
                  value: _selectedType,
                  items: const [
                    DropdownMenuItem(
                      value: 'Surat Keterangan',
                      child: Text('Surat Keterangan'),
                    ),
                    DropdownMenuItem(
                      value: 'Surat Izin',
                      child: Text('Surat Izin'),
                    ),
                    DropdownMenuItem(
                      value: 'Surat Pengantar',
                      child: Text('Surat Pengantar'),
                    ),
                    DropdownMenuItem(
                      value: 'Surat Domisili',
                      child: Text('Surat Domisili'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value == null) return;

                    setState(() {
                      _selectedType = value;
                    });
                  },
                  decoration: widget.inputDecorationBuilder(context),
                  style: widget.textStyleBuilder(
                    context,
                    size: 12.5,
                    weight: FontWeight.w500,
                    color: SuratPage.textDark,
                  ),
                ),
                const SizedBox(height: 14),
                widget.inputLabelBuilder(context, 'Nama'),
                TextField(
                  controller: _namaController,
                  textInputAction: TextInputAction.next,
                  decoration: widget.inputDecorationBuilder(
                    context,
                    hintText: 'Contoh: Budianto',
                  ),
                  style: widget.inputTextStyleBuilder(context),
                ),
                const SizedBox(height: 14),
                widget.inputLabelBuilder(context, 'Tempat & Tanggal Lahir'),
                TextField(
                  controller: _tempatTanggalLahirController,
                  textInputAction: TextInputAction.next,
                  decoration: widget.inputDecorationBuilder(
                    context,
                    hintText: 'Contoh: Jakarta, 12 Mei 1999',
                  ),
                  style: widget.inputTextStyleBuilder(context),
                ),
                const SizedBox(height: 14),
                widget.inputLabelBuilder(context, 'NIK'),
                TextField(
                  controller: _nikController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(16),
                  ],
                  textInputAction: TextInputAction.next,
                  decoration: widget.inputDecorationBuilder(
                    context,
                    hintText: 'Contoh: 3276011205990001',
                  ),
                  style: widget.inputTextStyleBuilder(context),
                ),
                const SizedBox(height: 14),
                widget.inputLabelBuilder(context, 'Nomor KTP'),
                TextField(
                  controller: _nomorKtpController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(16),
                  ],
                  textInputAction: TextInputAction.next,
                  decoration: widget.inputDecorationBuilder(
                    context,
                    hintText: 'Kosongkan jika sama dengan NIK',
                  ),
                  style: widget.inputTextStyleBuilder(context),
                ),
                const SizedBox(height: 14),
                widget.inputLabelBuilder(context, 'Jenis Kelamin'),
                DropdownButtonFormField<String>(
                  value: _selectedJenisKelamin,
                  items: const [
                    DropdownMenuItem(
                      value: 'Laki-laki',
                      child: Text('Laki-laki'),
                    ),
                    DropdownMenuItem(
                      value: 'Perempuan',
                      child: Text('Perempuan'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value == null) return;

                    setState(() {
                      _selectedJenisKelamin = value;
                    });
                  },
                  decoration: widget.inputDecorationBuilder(context),
                  style: widget.textStyleBuilder(
                    context,
                    size: 12.5,
                    weight: FontWeight.w500,
                    color: SuratPage.textDark,
                  ),
                ),
                const SizedBox(height: 14),
                widget.inputLabelBuilder(context, 'Status Pernikahan'),
                DropdownButtonFormField<String>(
                  value: _selectedStatus,
                  items: const [
                    DropdownMenuItem(
                      value: 'Belum Menikah',
                      child: Text('Belum Menikah'),
                    ),
                    DropdownMenuItem(value: 'Menikah', child: Text('Menikah')),
                  ],
                  onChanged: (value) {
                    if (value == null) return;

                    setState(() {
                      _selectedStatus = value;
                    });
                  },
                  decoration: widget.inputDecorationBuilder(context),
                  style: widget.textStyleBuilder(
                    context,
                    size: 12.5,
                    weight: FontWeight.w500,
                    color: SuratPage.textDark,
                  ),
                ),
                const SizedBox(height: 14),
                widget.inputLabelBuilder(context, 'Pekerjaan'),
                DropdownButtonFormField<String>(
                  value: _selectedPekerjaan,
                  items: const [
                    DropdownMenuItem(
                      value: 'Karyawan Swasta',
                      child: Text('Karyawan Swasta'),
                    ),
                    DropdownMenuItem(
                      value: 'Pegawai Negeri Sipil',
                      child: Text('Pegawai Negeri Sipil'),
                    ),
                    DropdownMenuItem(
                      value: 'Belum Bekerja',
                      child: Text('Belum Bekerja'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value == null) return;

                    setState(() {
                      _selectedPekerjaan = value;
                    });
                  },
                  decoration: widget.inputDecorationBuilder(context),
                  style: widget.textStyleBuilder(
                    context,
                    size: 12.5,
                    weight: FontWeight.w500,
                    color: SuratPage.textDark,
                  ),
                ),
                const SizedBox(height: 14),
                widget.inputLabelBuilder(context, 'Alamat'),
                TextField(
                  controller: _alamatController,
                  textInputAction: TextInputAction.next,
                  decoration: widget.inputDecorationBuilder(
                    context,
                    hintText: 'Contoh: Jl. Melati No. 12, RT 03 RW 012',
                  ),
                  style: widget.inputTextStyleBuilder(context),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: widget.pickerBoxBuilder(
                        context,
                        label: 'Tanggal Surat',
                        value: widget.fullDateLabel(_selectedDate),
                        icon: Icons.calendar_month_rounded,
                        onTap: _pickDate,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: widget.pickerBoxBuilder(
                        context,
                        label: 'Jam Surat',
                        value: _selectedTime.format(context),
                        icon: Icons.access_time_rounded,
                        onTap: _pickTime,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                widget.inputLabelBuilder(context, 'Keperluan Surat'),
                TextField(
                  controller: _keperluanController,
                  minLines: 3,
                  maxLines: 4,
                  decoration: widget.inputDecorationBuilder(
                    context,
                    hintText: 'Contoh: keperluan administrasi domisili.',
                  ),
                  style: widget.textStyleBuilder(
                    context,
                    size: 12.5,
                    weight: FontWeight.w500,
                    color: SuratPage.textDark,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: _submit,
                    icon: const Icon(Icons.description_rounded),
                    label: Text(
                      'Buat Surat',
                      style: widget.textStyleBuilder(
                        context,
                        size: 13.5,
                        weight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SuratPage.primaryRed,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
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

class _DetailSuratSheet extends StatelessWidget {
  final SuratItem item;
  final TextStyle Function(
    BuildContext context, {
    required double size,
    required FontWeight weight,
    required Color color,
    double height,
  })
  textStyleBuilder;
  final double Function(BuildContext context) horizontalPadding;
  final String Function(DateTime date) fullDateLabel;
  final Widget Function(BuildContext context, String label, String value)
  detailRowBuilder;
  final TextStyle Function(BuildContext context) buttonTextStyleBuilder;

  const _DetailSuratSheet({
    required this.item,
    required this.textStyleBuilder,
    required this.horizontalPadding,
    required this.fullDateLabel,
    required this.detailRowBuilder,
    required this.buttonTextStyleBuilder,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.90,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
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
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            horizontalPadding(context),
            18,
            horizontalPadding(context),
            24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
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
              Row(
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: SuratPage.primaryRed,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.mark_email_unread_rounded,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textStyleBuilder(
                            context,
                            size: 15.5,
                            weight: FontWeight.w600,
                            color: SuratPage.textDark,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.namaWarga,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textStyleBuilder(
                            context,
                            size: 11.5,
                            weight: FontWeight.w500,
                            color: SuratPage.textGrey,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              detailRowBuilder(
                context,
                'Dibuat',
                fullDateLabel(item.createdAt),
              ),
              detailRowBuilder(
                context,
                'Tanggal Surat',
                fullDateLabel(item.tanggalSurat),
              ),
              detailRowBuilder(context, 'Jam Surat', item.jamSurat),
              detailRowBuilder(context, 'Kode Surat', item.nomorSuratDisplay),
              detailRowBuilder(context, 'Jenis Surat', item.title),
              detailRowBuilder(context, 'Nama', item.namaWarga),
              detailRowBuilder(
                context,
                'Tempat & Tanggal Lahir',
                item.tempatTanggalLahir,
              ),
              detailRowBuilder(context, 'NIK', item.nik),
              detailRowBuilder(context, 'Nomor KTP', item.nomorKtp),
              detailRowBuilder(context, 'Jenis Kelamin', item.jenisKelamin),
              detailRowBuilder(context, 'Status', item.status),
              detailRowBuilder(context, 'Pekerjaan', item.pekerjaan),
              detailRowBuilder(context, 'Alamat', item.alamat),
              detailRowBuilder(context, 'Keperluan', item.keperluan),
              detailRowBuilder(context, 'File Word', item.wordFileName),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.of(context).pop('download'),
                  icon: const Icon(Icons.download_rounded),
                  label: Text(
                    'Download Word',
                    style: buttonTextStyleBuilder(context),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SuratPage.green,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.of(context).pop('delete'),
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: Text(
                    'Hapus Surat',
                    style: buttonTextStyleBuilder(context),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SuratPage.primaryRed,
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
    );
  }
}

class SuratCard extends StatelessWidget {
  final SuratItem item;
  final String dateText;
  final TextStyle Function(
    BuildContext context, {
    required double size,
    required FontWeight weight,
    required Color color,
    double height,
  })
  textStyleBuilder;
  final bool isSmall;
  final VoidCallback onTap;
  final VoidCallback onPrint;
  final VoidCallback onDelete;

  const SuratCard({
    super.key,
    required this.item,
    required this.dateText,
    required this.textStyleBuilder,
    required this.isSmall,
    required this.onTap,
    required this.onPrint,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final iconSize = isSmall ? 62.0 : 64.0;
    final actionButtonHeight = isSmall ? 26.0 : 27.0;
    final actionButtonWidth = isSmall ? 48.0 : 50.0;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(isSmall ? 13 : 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: iconSize,
              height: iconSize,
              decoration: BoxDecoration(
                color: SuratPage.primaryRed,
                borderRadius: BorderRadius.circular(7),
              ),
              child: Icon(
                Icons.mark_email_unread_rounded,
                color: Colors.white,
                size: isSmall ? 27 : 30,
              ),
            ),
            SizedBox(width: isSmall ? 10 : 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textStyleBuilder(
                      context,
                      size: 13.5,
                      weight: FontWeight.w600,
                      color: SuratPage.textDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.namaWarga,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textStyleBuilder(
                      context,
                      size: 10.8,
                      weight: FontWeight.w500,
                      color: SuratPage.textDark,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    dateText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textStyleBuilder(
                      context,
                      size: 10,
                      weight: FontWeight.w500,
                      color: SuratPage.textGrey,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    item.nomorSuratDisplay,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textStyleBuilder(
                      context,
                      size: 9.6,
                      weight: FontWeight.w500,
                      color: SuratPage.textGrey,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: isSmall ? 6 : 8),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _actionButton(
                  context,
                  icon: Icons.print_rounded,
                  label: 'Cetak',
                  color: SuratPage.green,
                  height: actionButtonHeight,
                  width: actionButtonWidth,
                  onTap: onPrint,
                ),
                const SizedBox(height: 4),
                _actionButton(
                  context,
                  icon: Icons.delete_outline_rounded,
                  label: 'Hapus',
                  color: SuratPage.primaryRed,
                  height: actionButtonHeight,
                  width: actionButtonWidth,
                  onTap: onDelete,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
    required double height,
    required double width,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.08),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: color, size: 13),
                const SizedBox(width: 3),
                Text(
                  label,
                  style: textStyleBuilder(
                    context,
                    size: 8,
                    weight: FontWeight.w700,
                    color: color,
                    height: 1,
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
            color: active ? SuratPage.primaryRed : const Color(0xFF9E9E9E),
            size: small ? 20 : 22,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: SuratPage.appFont,
              color: active ? SuratPage.primaryRed : const Color(0xFF9E9E9E),
              fontSize: small ? 9.5 : 10.5,
              fontWeight: active ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
