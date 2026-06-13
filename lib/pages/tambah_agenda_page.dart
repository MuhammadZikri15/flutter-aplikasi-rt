import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class TambahAgendaPage extends StatefulWidget {
  final bool isEdit;
  final Map<String, dynamic>? initialData;

  const TambahAgendaPage({super.key, this.isEdit = false, this.initialData});

  static const String appFont = 'Poppins';

  static const Color primaryRed = Color(0xFFEF2028);
  static const Color backgroundGrey = Color(0xFFF5F6FA);
  static const Color textDark = Color(0xFF111827);
  static const Color textGrey = Color(0xFF6B7280);
  static const Color borderGrey = Color(0xFFE5E7EB);

  @override
  State<TambahAgendaPage> createState() => _TambahAgendaPageState();
}

class _TambahAgendaPageState extends State<TambahAgendaPage> {
  final TextEditingController _jenisController = TextEditingController();
  final TextEditingController _judulController = TextEditingController();
  final TextEditingController _waktuController = TextEditingController();

  DateTime _tanggal = DateTime.now();

  @override
  void initState() {
    super.initState();

    final data = widget.initialData;

    if (data != null) {
      _jenisController.text = data['jenis']?.toString() ?? '';
      _judulController.text = data['judul']?.toString() ?? '';
      _waktuController.text = data['waktu']?.toString() ?? '';

      final tanggal = data['tanggal'];

      if (tanggal is DateTime) {
        _tanggal = tanggal;
      }
    }
  }

  @override
  void dispose() {
    _jenisController.dispose();
    _judulController.dispose();
    _waktuController.dispose();
    super.dispose();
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

  TextStyle _style(
    BuildContext context, {
    required double size,
    required FontWeight weight,
    required Color color,
    double height = 1.2,
  }) {
    return TextStyle(
      fontFamily: TambahAgendaPage.appFont,
      fontSize: _font(context, size),
      fontWeight: weight,
      color: color,
      height: height,
    );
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

  Future<void> _pilihTanggal() async {
    final now = DateTime.now();

    final result = await showDatePicker(
      context: context,
      initialDate:
          _tanggal.isBefore(DateTime(now.year, now.month, now.day))
              ? now
              : _tanggal,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 5),
      helpText: 'Pilih Tanggal Agenda',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );

    if (result == null) return;

    setState(() {
      _tanggal = result;
    });
  }

  Future<void> _pilihWaktu() async {
    final result = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      helpText: 'Pilih Waktu Agenda',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );

    if (result == null) return;

    final hour = result.hour.toString().padLeft(2, '0');
    final minute = result.minute.toString().padLeft(2, '0');

    setState(() {
      _waktuController.text = '$hour.$minute WIB';
    });
  }

  void _submit() {
    final jenis = _jenisController.text.trim();
    final judul = _judulController.text.trim();
    final waktu = _waktuController.text.trim();

    if (jenis.isEmpty) {
      _showMessage('Jenis kegiatan wajib diisi');
      return;
    }

    if (judul.isEmpty) {
      _showMessage('Judul kegiatan wajib diisi');
      return;
    }

    if (waktu.isEmpty) {
      _showMessage('Waktu kegiatan wajib diisi');
      return;
    }

    Navigator.pop<Map<String, dynamic>>(context, {
      'id':
          widget.initialData?['id'] ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      'jenis': jenis,
      'judul': judul,
      'tanggal': _tanggal,
      'waktu': waktu,
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: TambahAgendaPage.primaryRed,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.isEdit ? 'Edit Agenda' : 'Tambah Agenda';

    return Theme(
      data: Theme.of(context).copyWith(
        textTheme: Theme.of(
          context,
        ).textTheme.apply(fontFamily: TambahAgendaPage.appFont),
      ),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: TambahAgendaPage.primaryRed,
          statusBarIconBrightness: Brightness.light,
          systemNavigationBarColor: Colors.white,
          systemNavigationBarIconBrightness: Brightness.dark,
        ),
        child: Scaffold(
          backgroundColor: TambahAgendaPage.backgroundGrey,
          appBar: AppBar(
            backgroundColor: TambahAgendaPage.primaryRed,
            elevation: 0,
            centerTitle: true,
            toolbarHeight: _isSmall(context) ? 56 : 62,
            leading: IconButton(
              onPressed: () => Navigator.maybePop(context),
              icon: Icon(
                Icons.arrow_back_rounded,
                color: Colors.white,
                size: _isSmall(context) ? 23 : 25,
              ),
            ),
            title: Text(
              title,
              style: _style(
                context,
                size: 17,
                weight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
          body: SafeArea(
            top: false,
            child: ListView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                _pad(context),
                18,
                _pad(context),
                24 + MediaQuery.of(context).viewPadding.bottom,
              ),
              children: [
                _formCard(
                  context,
                  children: [
                    _label(context, 'Jenis Kegiatan'),
                    const SizedBox(height: 8),
                    _inputField(
                      context,
                      controller: _jenisController,
                      hint: 'Contoh: Ronda, Rapat, Kerja Bakti',
                      icon: Icons.category_outlined,
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: 16),
                    _label(context, 'Judul Kegiatan'),
                    const SizedBox(height: 8),
                    _inputField(
                      context,
                      controller: _judulController,
                      hint: 'Masukkan judul kegiatan',
                      icon: Icons.event_note_outlined,
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: 16),
                    _label(context, 'Tanggal'),
                    const SizedBox(height: 8),
                    _dateButton(context),
                    const SizedBox(height: 16),
                    _label(context, 'Waktu'),
                    const SizedBox(height: 8),
                    _timeInput(context),
                  ],
                ),
                const SizedBox(height: 20),
                _submitButton(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _formCard(BuildContext context, {required List<Widget> children}) {
    return Container(
      padding: EdgeInsets.all(_isSmall(context) ? 14 : 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(_isSmall(context) ? 16 : 20),
        border: Border.all(color: TambahAgendaPage.borderGrey),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.035),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  Widget _label(BuildContext context, String text) {
    return Text(
      text,
      style: _style(
        context,
        size: 12,
        weight: FontWeight.w600,
        color: TambahAgendaPage.textDark,
      ),
    );
  }

  Widget _inputField(
    BuildContext context, {
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputAction? textInputAction,
  }) {
    return TextField(
      controller: controller,
      textInputAction: textInputAction,
      style: _style(
        context,
        size: 12,
        weight: FontWeight.w500,
        color: TambahAgendaPage.textDark,
      ),
      decoration: _inputDecoration(context, hint: hint, icon: icon),
    );
  }

  Widget _dateButton(BuildContext context) {
    return InkWell(
      onTap: _pilihTanggal,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFF9FAFB),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: TambahAgendaPage.borderGrey),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.calendar_month_outlined,
              color: TambahAgendaPage.textGrey,
              size: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _formatTanggal(_tanggal),
                style: _style(
                  context,
                  size: 12,
                  weight: FontWeight.w500,
                  color: TambahAgendaPage.textDark,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _timeInput(BuildContext context) {
    return TextField(
      controller: _waktuController,
      readOnly: true,
      onTap: _pilihWaktu,
      style: _style(
        context,
        size: 12,
        weight: FontWeight.w500,
        color: TambahAgendaPage.textDark,
      ),
      decoration: _inputDecoration(
        context,
        hint: 'Pilih waktu kegiatan',
        icon: Icons.access_time_rounded,
      ),
    );
  }

  InputDecoration _inputDecoration(
    BuildContext context, {
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: _style(
        context,
        size: 12,
        weight: FontWeight.w400,
        color: TambahAgendaPage.textGrey,
      ),
      prefixIcon: Icon(
        icon,
        color: TambahAgendaPage.textGrey,
        size: _isSmall(context) ? 20 : 22,
      ),
      filled: true,
      fillColor: const Color(0xFFF9FAFB),
      contentPadding: EdgeInsets.symmetric(
        horizontal: _isSmall(context) ? 12 : 14,
        vertical: _isSmall(context) ? 12 : 14,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: TambahAgendaPage.borderGrey),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: TambahAgendaPage.primaryRed,
          width: 1.4,
        ),
      ),
    );
  }

  Widget _submitButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: _isSmall(context) ? 48 : 52,
      child: ElevatedButton.icon(
        onPressed: _submit,
        icon: const Icon(Icons.save_rounded, color: Colors.white),
        label: Text(
          widget.isEdit ? 'Simpan Perubahan' : 'Simpan Agenda',
          style: _style(
            context,
            size: 13,
            weight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: TambahAgendaPage.primaryRed,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}
