import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class DetailWargaPage extends StatelessWidget {
  final Map<String, dynamic> warga;

  const DetailWargaPage({super.key, required this.warga});

  static const String appFont = 'Poppins';

  static const Color primaryRed = Color(0xFFEF2028);
  static const Color primaryBlue = Color(0xFF2F6BFF);
  static const Color backgroundGrey = Color(0xFFF5F6FA);
  static const Color textDark = Color(0xFF111827);
  static const Color textGrey = Color(0xFF6B7280);
  static const Color greenTag = Color(0xFF12C768);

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

  List<BoxShadow> _softShadow() {
    return [
      BoxShadow(
        color: Colors.black.withOpacity(0.08),
        blurRadius: 14,
        offset: const Offset(0, 4),
      ),
    ];
  }

  List<BoxShadow> _smallShadow() {
    return [
      BoxShadow(
        color: Colors.black.withOpacity(0.06),
        blurRadius: 10,
        offset: const Offset(0, 3),
      ),
    ];
  }

  String _textValue(String firstKey, String secondKey, String defaultValue) {
    final firstValue = warga[firstKey];
    final secondValue = warga[secondKey];

    if (firstValue != null && firstValue.toString().trim().isNotEmpty) {
      return firstValue.toString().trim();
    }

    if (secondValue != null && secondValue.toString().trim().isNotEmpty) {
      return secondValue.toString().trim();
    }

    return defaultValue;
  }

  List<String> _listValue(String key) {
    final value = warga[key];

    if (value is List) {
      return value
          .map((item) => item.toString().trim())
          .where((item) => item.isNotEmpty)
          .toList();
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

  Color _getTagColor(String tag) {
    if (tag == 'Warga Tetap') return primaryBlue;

    return greenTag;
  }

  @override
  Widget build(BuildContext context) {
    final String name = _textValue('name', 'nama', 'Warga');
    final String address = _textValue('address', 'alamat', '-');
    final String tag = _textValue('tag', 'status', 'Warga Tetap');

    final List<String> wives = _listValue('wives');
    final List<String> children = _listValue('children');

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
            child: Column(
              children: [
                _header(context),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      _horizontalPadding(context),
                      18,
                      _horizontalPadding(context),
                      24 + MediaQuery.of(context).viewPadding.bottom,
                    ),
                    child: Column(
                      children: [
                        _profileCard(
                          context,
                          name: name,
                          address: address,
                          tag: tag,
                        ),
                        const SizedBox(height: 16),
                        _sectionCard(
                          context,
                          title: 'Data Istri',
                          icon: Icons.woman_outlined,
                          emptyText: 'Belum ada data istri',
                          items: wives,
                        ),
                        const SizedBox(height: 16),
                        _sectionCard(
                          context,
                          title: 'Data Anak',
                          icon: Icons.child_care_outlined,
                          emptyText: 'Belum ada data anak',
                          items: children,
                        ),
                      ],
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

  Widget _header(BuildContext context) {
    final topPadding = MediaQuery.of(context).viewPadding.top;

    return Container(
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
            'Detail Warga',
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

  Widget _profileCard(
    BuildContext context, {
    required String name,
    required String address,
    required String tag,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: _softShadow(),
      ),
      child: Row(
        children: [
          Container(
            width: _isSmall(context) ? 62 : 66,
            height: _isSmall(context) ? 62 : 66,
            decoration: const BoxDecoration(
              color: primaryRed,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.person,
              color: Colors.white,
              size: _isSmall(context) ? 34 : 38,
            ),
          ),
          const SizedBox(width: 14),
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
                    size: 15,
                    weight: FontWeight.w600,
                    color: textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Kepala Keluarga',
                  style: _style(
                    context,
                    size: 10,
                    weight: FontWeight.w400,
                    color: textGrey,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  address,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _style(
                    context,
                    size: 11,
                    weight: FontWeight.w400,
                    color: textGrey,
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _getTagColor(tag),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      tag,
                      style: _style(
                        context,
                        size: 8.5,
                        weight: FontWeight.w500,
                        color: Colors.white,
                      ),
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

  Widget _sectionCard(
    BuildContext context, {
    required String title,
    required IconData icon,
    required String emptyText,
    required List<String> items,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: _softShadow(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: primaryRed, size: 21),
              const SizedBox(width: 8),
              Text(
                title,
                style: _style(
                  context,
                  size: 13,
                  weight: FontWeight.w600,
                  color: textDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (items.isEmpty)
            Text(
              emptyText,
              style: _style(
                context,
                size: 11,
                weight: FontWeight.w400,
                color: textGrey,
              ),
            )
          else
            Column(
              children: List.generate(items.length, (index) {
                return Container(
                  margin: EdgeInsets.only(
                    bottom: index == items.length - 1 ? 0 : 10,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: backgroundGrey,
                    borderRadius: BorderRadius.circular(9),
                    boxShadow: _smallShadow(),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 26,
                        height: 26,
                        decoration: const BoxDecoration(
                          color: primaryRed,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            '${index + 1}',
                            style: _style(
                              context,
                              size: 10,
                              weight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          items[index],
                          style: _style(
                            context,
                            size: 12,
                            weight: FontWeight.w500,
                            color: textDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
        ],
      ),
    );
  }
}
