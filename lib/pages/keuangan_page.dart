import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'iuran_page.dart';
import 'pengaturan_page.dart';
import '../services/chat_services.dart';

class KeuanganPage extends StatefulWidget {
  const KeuanganPage({super.key});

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
  State<KeuanganPage> createState() => _KeuanganPageState();
}

class _KeuanganPageState extends State<KeuanganPage> {
  static const String _deletedTransactionIdsKey =
      'keuangan_deleted_transaction_ids_v2';

  DateTime _selectedMonth = DateTime.now();

  ChatLoginUser? _loginUser;
  List<KeuanganTransaction> _transactions = [];
  Set<String> _deletedTransactionIds = {};

  bool _isLoading = true;

  final TextEditingController _keteranganController = TextEditingController();
  final TextEditingController _nominalController = TextEditingController();
  final TextEditingController _kategoriController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  @override
  void dispose() {
    _keteranganController.dispose();
    _nominalController.dispose();
    _kategoriController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    final loginUser = await ChatService.getLoginSession();
    final deletedIds = await _loadDeletedTransactionIds();

    final iuranItems = await IuranStorage.loadItems();
    await KeuanganStorage.syncFromIuran(iuranItems);

    final transactions = await KeuanganStorage.loadTransactions();
    transactions.sort((a, b) => b.tanggal.compareTo(a.tanggal));

    if (!mounted) return;

    setState(() {
      _loginUser = loginUser;
      _deletedTransactionIds = deletedIds;
      _transactions = transactions;
      _isLoading = false;
    });
  }

  Future<void> _reloadKeuangan() async {
    final iuranItems = await IuranStorage.loadItems();
    await KeuanganStorage.syncFromIuran(iuranItems);

    final transactions = await KeuanganStorage.loadTransactions();
    transactions.sort((a, b) => b.tanggal.compareTo(a.tanggal));

    if (!mounted) return;

    setState(() {
      _transactions = transactions;
    });
  }

  Future<Set<String>> _loadDeletedTransactionIds() async {
    final prefs = await SharedPreferences.getInstance();
    final rawData = prefs.getString(_deletedTransactionIdsKey);

    if (rawData == null || rawData.trim().isEmpty) {
      return <String>{};
    }

    try {
      final decoded = jsonDecode(rawData);

      if (decoded is! List) {
        return <String>{};
      }

      return decoded
          .map((item) => item.toString())
          .where((item) => item.trim().isNotEmpty)
          .toSet();
    } catch (_) {
      return <String>{};
    }
  }

  Future<void> _saveDeletedTransactionIds() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_deletedTransactionIds.toList());

    await prefs.setString(_deletedTransactionIdsKey, encoded);
  }

  bool get _isKetuaLogin {
    final user = _loginUser;

    if (user == null) return false;

    return user.role.toLowerCase() == 'ketua' ||
        user.idUser.toLowerCase() == 'ketua';
  }

  List<KeuanganTransaction> get _activeTransactions {
    return _transactions.where((item) {
      return !_deletedTransactionIds.contains(item.id);
    }).toList();
  }

  List<KeuanganTransaction> get _filteredTransactions {
    return _activeTransactions.where((item) {
      return item.tanggal.month == _selectedMonth.month &&
          item.tanggal.year == _selectedMonth.year;
    }).toList();
  }

  int get _totalPemasukan {
    return _filteredTransactions
        .where((item) => item.jenis == 'Pemasukan')
        .fold<int>(0, (sum, item) => sum + item.nominal);
  }

  int get _totalPengeluaran {
    return _filteredTransactions
        .where((item) => item.jenis == 'Pengeluaran')
        .fold<int>(0, (sum, item) => sum + item.nominal);
  }

  int get _saldoAkhir {
    return _totalPemasukan - _totalPengeluaran;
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
      fontFamily: KeuanganPage.appFont,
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

  String _selectedMonthLabel() {
    return '${_monthName(_selectedMonth.month)} ${_selectedMonth.year}';
  }

  String _formatDate(DateTime date) {
    return '${date.day} ${_monthName(date.month)} ${date.year}';
  }

  String _rupiah(int value) {
    final text = value.abs().toString();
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
    Color backgroundColor = KeuanganPage.primaryRed,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontFamily: KeuanganPage.appFont),
        ),
        backgroundColor: backgroundColor,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _pickMonth() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedMonth,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: 'Pilih Bulan Keuangan',
      confirmText: 'Pilih',
      cancelText: 'Batal',
    );

    if (pickedDate == null || !mounted) return;

    setState(() {
      _selectedMonth = DateTime(pickedDate.year, pickedDate.month);
    });
  }

  Future<void> _showAddTransactionSheet() async {
    if (!_isKetuaLogin) {
      _showMessage('Hanya Ketua RT yang dapat menambah transaksi.');
      return;
    }

    String selectedJenis = 'Pengeluaran';
    bool sheetSaving = false;

    _keteranganController.clear();
    _nominalController.clear();
    _kategoriController.text = 'Operasional';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final bottomInset = MediaQuery.of(sheetContext).viewInsets.bottom;

        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            final isIncome = selectedJenis == 'Pemasukan';

            return Padding(
              padding: EdgeInsets.only(bottom: bottomInset),
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
                ),
                child: SafeArea(
                  top: false,
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      _horizontalPadding(context),
                      18,
                      _horizontalPadding(context),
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
                          'Tambah Transaksi',
                          style: _style(
                            context,
                            size: 17,
                            weight: FontWeight.w600,
                            color: KeuanganPage.textDark,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Ketua RT dapat mencatat pemasukan dan pengeluaran kas RT.',
                          style: _style(
                            context,
                            size: 11.5,
                            weight: FontWeight.w500,
                            color: KeuanganPage.textGrey,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 18),
                        _inputLabel(context, 'Jenis Transaksi'),
                        Row(
                          children: [
                            Expanded(
                              child: _jenisOption(
                                context,
                                title: 'Pemasukan',
                                icon: Icons.trending_up_rounded,
                                color: KeuanganPage.green,
                                selected: selectedJenis == 'Pemasukan',
                                onTap: () {
                                  setSheetState(() {
                                    selectedJenis = 'Pemasukan';

                                    if (_kategoriController.text
                                            .trim()
                                            .isEmpty ||
                                        _kategoriController.text.trim() ==
                                            'Operasional') {
                                      _kategoriController.text =
                                          'Pendapatan Lain';
                                    }
                                  });
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _jenisOption(
                                context,
                                title: 'Pengeluaran',
                                icon: Icons.trending_down_rounded,
                                color: KeuanganPage.orange,
                                selected: selectedJenis == 'Pengeluaran',
                                onTap: () {
                                  setSheetState(() {
                                    selectedJenis = 'Pengeluaran';

                                    if (_kategoriController.text
                                            .trim()
                                            .isEmpty ||
                                        _kategoriController.text.trim() ==
                                            'Pendapatan Lain') {
                                      _kategoriController.text = 'Operasional';
                                    }
                                  });
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _inputLabel(context, 'Kategori'),
                        TextField(
                          controller: _kategoriController,
                          textInputAction: TextInputAction.next,
                          decoration: _inputDecoration(
                            context,
                            hintText:
                                isIncome
                                    ? 'Contoh: Pendapatan Lain'
                                    : 'Contoh: Operasional',
                          ),
                          style: _style(
                            context,
                            size: 12.5,
                            weight: FontWeight.w500,
                            color: KeuanganPage.textDark,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _inputLabel(context, 'Keterangan'),
                        TextField(
                          controller: _keteranganController,
                          textInputAction: TextInputAction.next,
                          decoration: _inputDecoration(
                            context,
                            hintText:
                                isIncome
                                    ? 'Contoh: Donasi warga'
                                    : 'Contoh: Beli lampu pos ronda',
                          ),
                          style: _style(
                            context,
                            size: 12.5,
                            weight: FontWeight.w500,
                            color: KeuanganPage.textDark,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _inputLabel(context, 'Nominal'),
                        TextField(
                          controller: _nominalController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: _inputDecoration(
                            context,
                            hintText: 'Contoh: 150000',
                          ),
                          style: _style(
                            context,
                            size: 12.5,
                            weight: FontWeight.w500,
                            color: KeuanganPage.textDark,
                          ),
                        ),
                        const SizedBox(height: 22),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton.icon(
                            onPressed:
                                sheetSaving
                                    ? null
                                    : () async {
                                      setSheetState(() {
                                        sheetSaving = true;
                                      });

                                      final saved = await _saveTransaction(
                                        selectedJenis,
                                      );

                                      if (!saved && mounted) {
                                        setSheetState(() {
                                          sheetSaving = false;
                                        });
                                      }
                                    },
                            icon: const Icon(Icons.save_rounded),
                            label: Text(
                              sheetSaving ? 'Menyimpan...' : 'Simpan Transaksi',
                              style: _style(
                                context,
                                size: 13,
                                weight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: KeuanganPage.primaryRed,
                              disabledBackgroundColor: KeuanganPage.primaryRed
                                  .withOpacity(0.55),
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
          },
        );
      },
    );
  }

  Widget _jenisOption(
    BuildContext context, {
    required String title,
    required IconData icon,
    required Color color,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 50,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? color.withOpacity(0.12) : const Color(0xFFF9FAFB),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? color : const Color(0xFFE5E7EB),
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: selected ? color : KeuanganPage.textGrey,
              size: 19,
            ),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _style(
                  context,
                  size: 11.5,
                  weight: FontWeight.w700,
                  color: selected ? color : KeuanganPage.textGrey,
                ),
              ),
            ),
          ],
        ),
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
          color: KeuanganPage.textDark,
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(BuildContext context, {String? hintText}) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: _style(
        context,
        size: 11.5,
        weight: FontWeight.w500,
        color: KeuanganPage.textGrey,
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

  Future<bool> _saveTransaction(String jenis) async {
    final kategori = _kategoriController.text.trim();
    final keterangan = _keteranganController.text.trim();
    final nominal = int.tryParse(_nominalController.text.trim()) ?? 0;

    if (kategori.isEmpty || keterangan.isEmpty || nominal <= 0) {
      _showMessage('Lengkapi kategori, keterangan, dan nominal transaksi.');
      return false;
    }

    final transaction = KeuanganTransaction(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      jenis: jenis,
      kategori: kategori,
      keterangan: keterangan,
      nominal: nominal,
      tanggal: DateTime.now(),
    );

    try {
      await KeuanganStorage.addTransaction(transaction);

      if (!mounted) return false;

      Navigator.pop(context);

      await _reloadKeuangan();

      if (!mounted) return false;

      _showMessage(
        jenis == 'Pemasukan'
            ? 'Pemasukan berhasil ditambahkan.'
            : 'Pengeluaran berhasil ditambahkan.',
        backgroundColor: KeuanganPage.green,
      );

      return true;
    } catch (_) {
      if (!mounted) return false;

      _showMessage('Transaksi gagal disimpan. Coba lagi.');
      return false;
    }
  }

  Future<void> _deleteTransaction(KeuanganTransaction item) async {
    if (!_isKetuaLogin) {
      _showMessage('Hanya Ketua RT yang dapat menghapus transaksi.');
      return;
    }

    final confirmed = await _showDeleteConfirm(item);

    if (!confirmed || !mounted) return;

    setState(() {
      _deletedTransactionIds.add(item.id);
    });

    await _saveDeletedTransactionIds();

    if (!mounted) return;

    _showMessage(
      'Transaksi berhasil dihapus dari laporan keuangan.',
      backgroundColor: KeuanganPage.green,
    );
  }

  Future<bool> _showDeleteConfirm(KeuanganTransaction item) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final isIncome = item.jenis == 'Pemasukan';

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
                  color: KeuanganPage.primaryRed.withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.delete_outline_rounded,
                  color: KeuanganPage.primaryRed,
                  size: 34,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Hapus Transaksi?',
                textAlign: TextAlign.center,
                style: _style(
                  context,
                  size: 16,
                  weight: FontWeight.w600,
                  color: KeuanganPage.textDark,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                isIncome
                    ? 'Yakin ingin menghapus transaksi pemasukan ini dari laporan keuangan?'
                    : 'Yakin ingin menghapus transaksi pengeluaran ini dari laporan keuangan?',
                textAlign: TextAlign.center,
                style: _style(
                  context,
                  size: 12,
                  weight: FontWeight.w400,
                  color: KeuanganPage.textGrey,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: KeuanganPage.backgroundGrey,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${item.keterangan}\n${_rupiah(item.nominal)}',
                  textAlign: TextAlign.center,
                  style: _style(
                    context,
                    size: 11.5,
                    weight: FontWeight.w600,
                    color: KeuanganPage.textDark,
                    height: 1.45,
                  ),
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
                          foregroundColor: KeuanganPage.textGrey,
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
                          backgroundColor: KeuanganPage.primaryRed,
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

  void _goBack() {
    Navigator.maybePop(context);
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
        ).textTheme.apply(fontFamily: KeuanganPage.appFont),
      ),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: KeuanganPage.primaryRed,
          statusBarIconBrightness: Brightness.light,
          systemNavigationBarColor: Colors.white,
          systemNavigationBarIconBrightness: Brightness.dark,
        ),
        child: Scaffold(
          backgroundColor: KeuanganPage.backgroundGrey,
          body: SafeArea(
            top: false,
            bottom: false,
            child: Stack(
              children: [
                Column(
                  children: [
                    _header(context),
                    Expanded(
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: _maxContentWidth(context),
                          ),
                          child:
                              _isLoading
                                  ? const Center(
                                    child: CircularProgressIndicator(
                                      color: KeuanganPage.primaryRed,
                                    ),
                                  )
                                  : SingleChildScrollView(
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
                                        _monthPicker(context),
                                        const SizedBox(height: 16),
                                        _summaryCard(context),
                                        const SizedBox(height: 16),
                                        _smallSummaryRow(context),
                                        const SizedBox(height: 22),
                                        _sectionHeader(context),
                                        const SizedBox(height: 12),
                                        _transactionList(context),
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
      color: KeuanganPage.primaryRed,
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
            'Keuangan',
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
                onTap: _showAddTransactionSheet,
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

  Widget _monthPicker(BuildContext context) {
    return GestureDetector(
      onTap: _pickMonth,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: _isSmall(context) ? 50 : 54,
        padding: const EdgeInsets.symmetric(horizontal: 15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: _softShadow(),
        ),
        child: Row(
          children: [
            Icon(
              Icons.calendar_month_rounded,
              color: KeuanganPage.primaryRed,
              size: _isSmall(context) ? 20 : 22,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _selectedMonthLabel(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _style(
                  context,
                  size: 12.5,
                  weight: FontWeight.w500,
                  color: KeuanganPage.textDark,
                ),
              ),
            ),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              color: KeuanganPage.textGrey,
              size: _isSmall(context) ? 22 : 24,
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(_isSmall(context) ? 18 : 20),
      decoration: BoxDecoration(
        color: KeuanganPage.primaryRed,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: KeuanganPage.primaryRed.withOpacity(0.26),
            blurRadius: 14,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Saldo Kas ${_selectedMonthLabel()}',
            style: _style(
              context,
              size: 12,
              weight: FontWeight.w500,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _saldoAkhir < 0 ? '-${_rupiah(_saldoAkhir)}' : _rupiah(_saldoAkhir),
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
            _isKetuaLogin
                ? 'Laporan ini berisi pemasukan dan pengeluaran RT. Ketua RT dapat menambah serta menghapus transaksi.'
                : 'Laporan ini berisi pemasukan dan pengeluaran RT. Warga hanya dapat melihat laporan.',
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
            title: 'Pemasukan',
            value: _rupiah(_totalPemasukan),
            icon: Icons.trending_up_rounded,
            color: KeuanganPage.green,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _miniCard(
            context,
            title: 'Pengeluaran',
            value: _rupiah(_totalPengeluaran),
            icon: Icons.trending_down_rounded,
            color: KeuanganPage.orange,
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
                    color: KeuanganPage.textGrey,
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
                    color: KeuanganPage.textDark,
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
            'Riwayat Keuangan',
            style: _style(
              context,
              size: 13.5,
              weight: FontWeight.w600,
              color: KeuanganPage.textDark,
            ),
          ),
        ),
        Text(
          '${_filteredTransactions.length} transaksi',
          style: _style(
            context,
            size: 10.5,
            weight: FontWeight.w600,
            color: KeuanganPage.textGrey,
          ),
        ),
      ],
    );
  }

  Widget _transactionList(BuildContext context) {
    final items = _filteredTransactions;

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
          'Belum ada transaksi pada bulan ini.',
          style: _style(
            context,
            size: 12,
            weight: FontWeight.w500,
            color: KeuanganPage.textGrey,
          ),
        ),
      );
    }

    return Column(
      children: List.generate(items.length, (index) {
        final item = items[index];

        return Padding(
          padding: EdgeInsets.only(bottom: index == items.length - 1 ? 0 : 12),
          child: _transactionCard(context, item),
        );
      }),
    );
  }

  Widget _transactionCard(BuildContext context, KeuanganTransaction item) {
    final isIncome = item.jenis == 'Pemasukan';
    final color = isIncome ? KeuanganPage.green : KeuanganPage.orange;
    final icon =
        isIncome ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded;
    final prefix = isIncome ? '+' : '-';

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(_isSmall(context) ? 13 : 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: _softShadow(),
      ),
      child: Row(
        children: [
          Container(
            width: _isSmall(context) ? 42 : 46,
            height: _isSmall(context) ? 42 : 46,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: _isSmall(context) ? 21 : 23),
          ),
          SizedBox(width: _isSmall(context) ? 10 : 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.keterangan,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: _style(
                    context,
                    size: 12.5,
                    weight: FontWeight.w600,
                    color: KeuanganPage.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${item.kategori} • ${_formatDate(item.tanggal)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _style(
                    context,
                    size: 10.2,
                    weight: FontWeight.w500,
                    color: KeuanganPage.textGrey,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$prefix${_rupiah(item.nominal)}',
                style: _style(
                  context,
                  size: 11.5,
                  weight: FontWeight.w600,
                  color: color,
                ),
              ),
              if (_isKetuaLogin) ...[
                const SizedBox(height: 6),
                InkWell(
                  onTap: () => _deleteTransaction(item),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: KeuanganPage.primaryRed.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.delete_outline_rounded,
                          color: KeuanganPage.primaryRed,
                          size: 14,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          'Hapus',
                          style: _style(
                            context,
                            size: 8.5,
                            weight: FontWeight.w700,
                            color: KeuanganPage.primaryRed,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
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
            color: active ? KeuanganPage.primaryRed : const Color(0xFF9E9E9E),
            size: small ? 20 : 22,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: KeuanganPage.appFont,
              color: active ? KeuanganPage.primaryRed : const Color(0xFF9E9E9E),
              fontSize: small ? 9.5 : 10.5,
              fontWeight: active ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
