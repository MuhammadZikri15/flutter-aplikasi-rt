import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class TambahWargaPage extends StatefulWidget {
  final Map<String, dynamic>? editData;

  const TambahWargaPage({super.key, this.editData});

  static const String appFont = 'Poppins';

  @override
  State<TambahWargaPage> createState() => _TambahWargaPageState();
}

class _TambahWargaPageState extends State<TambahWargaPage> {
  static const String appFont = TambahWargaPage.appFont;

  static const Color primaryRed = Color(0xFFEF2028);
  static const Color backgroundGrey = Color(0xFFF5F6FA);
  static const Color textDark = Color(0xFF111827);
  static const Color textGrey = Color(0xFF6B7280);
  static const Color borderGrey = Color(0xFFC9C9D9);
  static const Color green = Color(0xFF17B857);
  static const Color blue = Color(0xFF2F6BFF);

  late final TextEditingController _namaController;
  late final TextEditingController _emailController;
  late final TextEditingController _passwordController;
  late final TextEditingController _nomorRumahController;
  late final TextEditingController _rtController;
  late final TextEditingController _rwController;
  late final TextEditingController _noHpController;
  late final TextEditingController _alamatController;
  late final TextEditingController _istriController;
  late final TextEditingController _anakController;

  String _tag = 'Warga Tetap';
  bool _obscurePassword = true;

  bool get _isEdit => widget.editData != null;

  @override
  void initState() {
    super.initState();

    final data = widget.editData ?? <String, dynamic>{};

    final nama = _stringValue(data, 'nama') ?? _stringValue(data, 'name') ?? '';
    final idUser = _stringValue(data, 'idUser') ?? _stringValue(data, 'id');

    final email =
        _stringValue(data, 'email') ??
        _stringValue(data, 'gmail') ??
        _defaultEmailFromName(nama, idUser: idUser);

    final password =
        _stringValue(data, 'password') ?? _stringValue(data, 'kataSandi') ?? '';

    final nomorRumah =
        _stringValue(data, 'nomorRumah') ??
        _stringValue(data, 'number') ??
        _extractHouseNumber(_stringValue(data, 'address') ?? '') ??
        '';

    final rt = _stringValue(data, 'rt') ?? '03';
    final rw = _stringValue(data, 'rw') ?? '012';

    final noHp =
        _stringValue(data, 'noHp') ??
        _stringValue(data, 'phone') ??
        _stringValue(data, 'phoneNumber') ??
        '';

    final alamat =
        _stringValue(data, 'alamat') ?? _stringValue(data, 'address') ?? '';

    _namaController = TextEditingController(text: nama);
    _emailController = TextEditingController(text: email);
    _passwordController = TextEditingController(text: password);
    _nomorRumahController = TextEditingController(text: nomorRumah);
    _rtController = TextEditingController(text: rt);
    _rwController = TextEditingController(text: rw);
    _noHpController = TextEditingController(text: noHp);
    _alamatController = TextEditingController(text: alamat);
    _istriController = TextEditingController(text: _joinList(data['wives']));
    _anakController = TextEditingController(text: _joinList(data['children']));

    final initialTag = _stringValue(data, 'tag') ?? 'Warga Tetap';
    _tag = _allowedTags.contains(initialTag) ? initialTag : 'Warga Tetap';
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
    _istriController.dispose();
    _anakController.dispose();
    super.dispose();
  }

  List<String> get _allowedTags {
    return const ['Warga Tetap', 'Pendatang'];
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
      fontFamily: appFont,
      fontSize: _font(context, size),
      fontWeight: weight,
      color: color,
      height: height,
    );
  }

  String? _stringValue(Map<String, dynamic> map, String key) {
    final value = map[key];

    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }

    return null;
  }

  String _joinList(dynamic value) {
    if (value is List) {
      return value
          .map((item) => item.toString().trim())
          .where((item) => item.isNotEmpty)
          .join(', ');
    }

    if (value is String) {
      return value.trim();
    }

    return '';
  }

  List<String> _splitList(String value) {
    return value
        .split(',')
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList();
  }

  String? _extractHouseNumber(String address) {
    final matches = RegExp(r'\d+').allMatches(address).toList();

    if (matches.isEmpty) return null;

    return matches.last.group(0);
  }

  String _defaultEmailFromName(String name, {String? idUser}) {
    if (name.trim().isEmpty && (idUser == null || idUser.trim().isEmpty)) {
      return '';
    }

    final base = (name.trim().isNotEmpty ? name : idUser!)
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '.')
        .replaceAll(RegExp(r'\.+'), '.')
        .replaceAll(RegExp(r'^\.|\.$'), '');

    if (base.isEmpty) return '';

    return '$base@gmail.com';
  }

  String _buildIdUser({required String name, required String email}) {
    final editData = widget.editData;
    final oldId =
        editData == null
            ? null
            : _stringValue(editData, 'idUser') ?? _stringValue(editData, 'id');

    if (oldId != null && oldId.trim().isNotEmpty) {
      return oldId.trim();
    }

    final emailPrefix = email.split('@').first.trim();
    final rawBase = emailPrefix.isNotEmpty ? emailPrefix : name;

    final cleanBase = rawBase
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');

    final safeBase = cleanBase.isEmpty ? 'warga' : cleanBase;
    final millis = DateTime.now().millisecondsSinceEpoch;

    return 'warga_${safeBase}_$millis';
  }

  bool _isValidEmail(String value) {
    final email = value.trim();
    final pattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
    return pattern.hasMatch(email);
  }

  void _showMessage(String message, {Color backgroundColor = primaryRed}) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontFamily: appFont)),
        backgroundColor: backgroundColor,
        behavior: SnackBarBehavior.floating,
      ),
    );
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
    final wives = _splitList(_istriController.text);
    final children = _splitList(_anakController.text);

    if (nama.isEmpty ||
        email.isEmpty ||
        password.isEmpty ||
        nomorRumah.isEmpty ||
        rt.isEmpty ||
        rw.isEmpty ||
        noHp.isEmpty ||
        alamat.isEmpty) {
      _showMessage(
        'Nama, Gmail, password, nomor rumah, RT, RW, no. HP, dan alamat wajib diisi.',
      );
      return;
    }

    if (!_isValidEmail(email)) {
      _showMessage('Format Gmail belum benar. Contoh: warga@gmail.com');
      return;
    }

    if (password.length < 4) {
      _showMessage('Password minimal 4 karakter.');
      return;
    }

    final idUser = _buildIdUser(name: nama, email: email);
    final status = 'Warga Aktif';
    final address = alamat.isNotEmpty ? alamat : 'Blok A No. $nomorRumah';

    final result = <String, dynamic>{
      ...?widget.editData,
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
      'noHp': noHp,
      'phone': noHp,
      'phoneNumber': noHp,
      'alamat': alamat,
      'address': address,
      'status': status,
      'tag': _tag,
      'wives': wives,
      'children': children,
    };

    Navigator.pop(context, result);
  }

  void _fillEmailFromName() {
    final currentEmail = _emailController.text.trim();

    if (currentEmail.isNotEmpty) return;

    final generated = _defaultEmailFromName(_namaController.text);

    if (generated.isEmpty) return;

    setState(() {
      _emailController.text = generated;
    });
  }

  InputDecoration _inputDecoration(
    BuildContext context, {
    String? hintText,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: _style(
        context,
        size: 11.5,
        weight: FontWeight.w500,
        color: textGrey,
      ),
      suffixIcon: suffixIcon,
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

  Widget _inputLabel(
    BuildContext context,
    String label, {
    bool required = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        children: [
          Text(
            label,
            style: _style(
              context,
              size: 11.5,
              weight: FontWeight.w600,
              color: textDark,
            ),
          ),
          if (required) ...[
            const SizedBox(width: 3),
            Text(
              '*',
              style: _style(
                context,
                size: 11.5,
                weight: FontWeight.w700,
                color: primaryRed,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _inputField(
    BuildContext context, {
    required String label,
    required TextEditingController controller,
    String? hintText,
    TextInputType keyboardType = TextInputType.text,
    bool required = true,
    bool obscureText = false,
    Widget? suffixIcon,
    List<TextInputFormatter>? inputFormatters,
    int maxLines = 1,
    ValueChanged<String>? onChanged,
  }) {
    final bool isMultiline = !obscureText && maxLines > 1;
    final TextInputType effectiveKeyboardType =
        isMultiline ? TextInputType.multiline : keyboardType;
    final TextInputAction effectiveTextInputAction =
        isMultiline ? TextInputAction.newline : TextInputAction.next;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _inputLabel(context, label, required: required),
        TextField(
          controller: controller,
          keyboardType: effectiveKeyboardType,
          obscureText: obscureText,
          inputFormatters: inputFormatters,
          maxLines: obscureText ? 1 : maxLines,
          onChanged: onChanged,
          textInputAction: effectiveTextInputAction,
          decoration: _inputDecoration(
            context,
            hintText: hintText,
            suffixIcon: suffixIcon,
          ),
          style: _style(
            context,
            size: 12.5,
            weight: FontWeight.w600,
            color: textDark,
          ),
        ),
        const SizedBox(height: 14),
      ],
    );
  }

  Widget _infoBox(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: blue.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: blue.withOpacity(0.12)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline_rounded, color: blue, size: 20),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              'Gmail dan password yang diisi di sini akan ikut tersimpan ke data profil warga. Data ini dapat digunakan sebagai akun login warga apabila halaman login membaca data dari pengaturan_profiles_v2.',
              style: _style(
                context,
                size: 10.8,
                weight: FontWeight.w500,
                color: textGrey,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _formCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(_isSmall(context) ? 15 : 17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: _softShadow(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Data Akun Login',
            style: _style(
              context,
              size: 13.5,
              weight: FontWeight.w700,
              color: textDark,
            ),
          ),
          const SizedBox(height: 12),
          _inputField(
            context,
            label: 'Nama Warga',
            controller: _namaController,
            hintText: 'Masukkan nama warga',
            onChanged: (_) => _fillEmailFromName(),
          ),
          _inputField(
            context,
            label: 'Gmail',
            controller: _emailController,
            hintText: 'contoh@gmail.com',
            keyboardType: TextInputType.emailAddress,
          ),
          _inputField(
            context,
            label: 'Password Login',
            controller: _passwordController,
            hintText: 'Minimal 4 karakter',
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
          _infoBox(context),
          const SizedBox(height: 20),
          Text(
            'Data Tempat Tinggal',
            style: _style(
              context,
              size: 13.5,
              weight: FontWeight.w700,
              color: textDark,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _inputField(
                  context,
                  label: 'No. Rumah',
                  controller: _nomorRumahController,
                  keyboardType: TextInputType.text,
                  hintText: '12',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _inputField(
                  context,
                  label: 'RT',
                  controller: _rtController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  hintText: '03',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _inputField(
                  context,
                  label: 'RW',
                  controller: _rwController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  hintText: '012',
                ),
              ),
            ],
          ),
          _inputField(
            context,
            label: 'No. HP',
            controller: _noHpController,
            keyboardType: TextInputType.phone,
            hintText: '0812xxxxxxxx',
          ),
          _inputField(
            context,
            label: 'Alamat',
            controller: _alamatController,
            hintText: 'Rumah No. 12 RT 03 RW 012',
            keyboardType: TextInputType.multiline,
            maxLines: 3,
          ),
          Text(
            'Status Warga',
            style: _style(
              context,
              size: 11.5,
              weight: FontWeight.w600,
              color: textDark,
            ),
          ),
          const SizedBox(height: 7),
          DropdownButtonFormField<String>(
            value: _tag,
            items:
                _allowedTags.map((tag) {
                  return DropdownMenuItem<String>(value: tag, child: Text(tag));
                }).toList(),
            onChanged: (value) {
              if (value == null) return;

              setState(() {
                _tag = value;
              });
            },
            decoration: _inputDecoration(context),
            style: _style(
              context,
              size: 12.5,
              weight: FontWeight.w600,
              color: textDark,
            ),
            dropdownColor: Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
          const SizedBox(height: 20),
          Text(
            'Data Keluarga',
            style: _style(
              context,
              size: 13.5,
              weight: FontWeight.w700,
              color: textDark,
            ),
          ),
          const SizedBox(height: 12),
          _inputField(
            context,
            label: 'Nama Istri',
            controller: _istriController,
            required: false,
            hintText: 'Pisahkan dengan koma jika lebih dari satu',
          ),
          _inputField(
            context,
            label: 'Nama Anak',
            controller: _anakController,
            required: false,
            hintText: 'Pisahkan dengan koma jika lebih dari satu',
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: _submit,
              icon: Icon(
                _isEdit ? Icons.save_rounded : Icons.person_add_alt_1_rounded,
              ),
              label: Text(
                _isEdit ? 'Simpan Perubahan' : 'Tambah Warga',
                style: _style(
                  context,
                  size: 13,
                  weight: FontWeight.w700,
                  color: Colors.white,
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
              onTap: () => Navigator.maybePop(context),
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
            _isEdit ? 'Edit Data Warga' : 'Tambah Data Warga',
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
          body: SafeArea(
            top: false,
            bottom: false,
            child: Column(
              children: [
                _header(context),
                Expanded(
                  child: Center(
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
                          24 + MediaQuery.of(context).viewPadding.bottom,
                        ),
                        child: _formCard(context),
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
