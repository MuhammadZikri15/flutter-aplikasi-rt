import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:video_player/video_player.dart';

class TambahInformasiPage extends StatefulWidget {
  final bool isEdit;
  final Map<String, dynamic>? initialData;

  const TambahInformasiPage({super.key, this.isEdit = false, this.initialData});

  static const String appFont = 'Poppins';

  static const Color primaryRed = Color(0xFFEF2028);
  static const Color backgroundGrey = Color(0xFFF5F6FA);
  static const Color textDark = Color(0xFF111827);
  static const Color textGrey = Color(0xFF6B7280);
  static const Color borderGrey = Color(0xFFE5E7EB);

  @override
  State<TambahInformasiPage> createState() => _TambahInformasiPageState();
}

class _TambahInformasiPageState extends State<TambahInformasiPage> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _numberController = TextEditingController();
  final TextEditingController _contentController = TextEditingController();

  final ImagePicker _imagePicker = ImagePicker();
  final AudioRecorder _audioRecorder = AudioRecorder();
  final AudioPlayer _audioPlayer = AudioPlayer();

  String? _imageUrl;
  String? _imagePath;
  String? _voicePath;
  String? _videoPath;

  bool _isRecording = false;
  bool _isPlaying = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();

    final data = widget.initialData;

    _nameController.text = data?['name'] as String? ?? 'Budianto';
    _numberController.text = data?['number'] as String? ?? 'No: 12';
    _contentController.text = data?['content'] as String? ?? '';

    _imageUrl = data?['imageUrl'] as String?;
    _imagePath = data?['localImagePath'] as String?;
    _voicePath = data?['voicePath'] as String?;
    _videoPath = data?['videoPath'] as String?;

    _audioPlayer.onPlayerComplete.listen((_) {
      if (!mounted) return;

      setState(() {
        _isPlaying = false;
      });
    });
  }

  Future<String> _copyFileToAppFolder(
    String originalPath,
    String prefix,
  ) async {
    final directory = await getApplicationDocumentsDirectory();
    final extension =
        originalPath.contains('.') ? originalPath.split('.').last : 'file';

    final newPath =
        '${directory.path}/${prefix}_${DateTime.now().millisecondsSinceEpoch}.$extension';

    final copiedFile = await File(originalPath).copy(newPath);

    return copiedFile.path;
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final image = await _imagePicker.pickImage(
        source: source,
        imageQuality: 82,
        maxWidth: 1280,
      );

      if (image == null) return;

      final savedPath = await _copyFileToAppFolder(image.path, 'info_image');

      if (!mounted) return;

      setState(() {
        _imageUrl = null;
        _imagePath = savedPath;
      });
    } catch (_) {
      _showMessage('Gagal mengambil gambar');
    }
  }

  Future<void> _pickVideo(ImageSource source) async {
    try {
      final video = await _imagePicker.pickVideo(
        source: source,
        maxDuration: const Duration(minutes: 2),
      );

      if (video == null) return;

      final savedPath = await _copyFileToAppFolder(video.path, 'info_video');

      if (!mounted) return;

      setState(() {
        _videoPath = savedPath;
      });
    } catch (_) {
      _showMessage('Gagal mengambil video');
    }
  }

  Future<void> _toggleRecording() async {
    if (_isRecording) {
      await _stopRecording();
      return;
    }

    await _startRecording();
  }

  Future<void> _startRecording() async {
    try {
      final hasPermission = await _audioRecorder.hasPermission();

      if (!hasPermission) {
        _showMessage('Izin mikrofon belum diberikan');
        return;
      }

      final directory = await getApplicationDocumentsDirectory();
      final path =
          '${directory.path}/voice_note_${DateTime.now().millisecondsSinceEpoch}.m4a';

      await _audioRecorder.start(const RecordConfig(), path: path);

      if (!mounted) return;

      setState(() {
        _voicePath = null;
        _isPlaying = false;
        _isRecording = true;
      });
    } catch (_) {
      _showMessage('Gagal mulai merekam voice note');
    }
  }

  Future<void> _stopRecording() async {
    try {
      final path = await _audioRecorder.stop();

      if (!mounted) return;

      setState(() {
        _isRecording = false;
        _voicePath = path;
      });
    } catch (_) {
      _showMessage('Gagal menyimpan voice note');
    }
  }

  Future<void> _togglePreviewVoice() async {
    if (_voicePath == null || _voicePath!.isEmpty) return;

    try {
      if (_isPlaying) {
        await _audioPlayer.pause();

        if (!mounted) return;

        setState(() {
          _isPlaying = false;
        });

        return;
      }

      await _audioPlayer.play(DeviceFileSource(_voicePath!));

      if (!mounted) return;

      setState(() {
        _isPlaying = true;
      });
    } catch (_) {
      _showMessage('Voice note gagal diputar');
    }
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    final number = _numberController.text.trim();
    final content = _contentController.text.trim();

    if (content.isEmpty &&
        _imageUrl == null &&
        _imagePath == null &&
        _voicePath == null &&
        _videoPath == null) {
      _showMessage('Isi informasi, gambar, voice note, atau video dulu');
      return;
    }

    if (_isRecording) {
      await _stopRecording();
    }

    setState(() {
      _isSaving = true;
    });

    await Future.delayed(const Duration(milliseconds: 250));

    if (!mounted) return;

    Navigator.pop<Map<String, dynamic>>(context, {
      'name': name.isEmpty ? 'Warga' : name,
      'number': number.isEmpty ? 'No: -' : number,
      'time': widget.initialData?['time'] as String? ?? 'Baru saja',
      'content': content,
      'imageUrl': _imageUrl,
      'imagePath': _imagePath,
      'voicePath': _voicePath,
      'videoPath': _videoPath,
    });
  }

  void _removeImage() {
    setState(() {
      _imageUrl = null;
      _imagePath = null;
    });
  }

  void _removeVideo() {
    setState(() {
      _videoPath = null;
    });
  }

  void _removeVoice() {
    _audioPlayer.stop();

    setState(() {
      _voicePath = null;
      _isPlaying = false;
      _isRecording = false;
    });
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: TambahInformasiPage.primaryRed,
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
    double height = 1.25,
  }) {
    return TextStyle(
      fontFamily: TambahInformasiPage.appFont,
      fontSize: _font(context, size),
      fontWeight: weight,
      color: color,
      height: height,
    );
  }

  void _showImageSourceSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _sheetHandle(),
                const SizedBox(height: 16),
                _sheetButton(
                  icon: Icons.photo_camera_rounded,
                  title: 'Ambil Gambar dari Kamera',
                  onTap: () {
                    Navigator.pop(context);
                    _pickImage(ImageSource.camera);
                  },
                ),
                const SizedBox(height: 10),
                _sheetButton(
                  icon: Icons.photo_library_rounded,
                  title: 'Pilih Gambar dari Galeri',
                  onTap: () {
                    Navigator.pop(context);
                    _pickImage(ImageSource.gallery);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showVideoSourceSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _sheetHandle(),
                const SizedBox(height: 16),
                _sheetButton(
                  icon: Icons.videocam_rounded,
                  title: 'Rekam Video',
                  onTap: () {
                    Navigator.pop(context);
                    _pickVideo(ImageSource.camera);
                  },
                ),
                const SizedBox(height: 10),
                _sheetButton(
                  icon: Icons.video_library_rounded,
                  title: 'Upload Video dari Galeri',
                  onTap: () {
                    Navigator.pop(context);
                    _pickVideo(ImageSource.gallery);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _sheetHandle() {
    return Container(
      width: 42,
      height: 4,
      decoration: BoxDecoration(
        color: const Color(0xFFD1D5DB),
        borderRadius: BorderRadius.circular(20),
      ),
    );
  }

  Widget _sheetButton({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: TambahInformasiPage.borderGrey),
      ),
      leading: CircleAvatar(
        backgroundColor: TambahInformasiPage.primaryRed.withOpacity(0.1),
        child: Icon(icon, color: TambahInformasiPage.primaryRed),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontFamily: TambahInformasiPage.appFont,
          fontWeight: FontWeight.w600,
          color: TambahInformasiPage.textDark,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _numberController.dispose();
    _contentController.dispose();
    _audioRecorder.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.isEdit ? 'Edit Informasi' : 'Tambah Informasi';

    return Theme(
      data: Theme.of(context).copyWith(
        textTheme: Theme.of(
          context,
        ).textTheme.apply(fontFamily: TambahInformasiPage.appFont),
      ),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: TambahInformasiPage.primaryRed,
          statusBarIconBrightness: Brightness.light,
          systemNavigationBarColor: Colors.white,
          systemNavigationBarIconBrightness: Brightness.dark,
        ),
        child: Scaffold(
          backgroundColor: TambahInformasiPage.backgroundGrey,
          appBar: AppBar(
            backgroundColor: TambahInformasiPage.primaryRed,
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
              style: _textStyle(
                context,
                size: 17,
                weight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
          body: SafeArea(
            top: false,
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: _maxContentWidth(context),
                ),
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    _horizontalPadding(context),
                    _isSmall(context) ? 16 : 20,
                    _horizontalPadding(context),
                    24 + MediaQuery.of(context).viewPadding.bottom,
                  ),
                  children: [
                    _formCard(
                      context,
                      children: [
                        _label(context, 'Nama Warga'),
                        const SizedBox(height: 8),
                        _inputField(
                          context,
                          controller: _nameController,
                          hint: 'Masukkan nama warga',
                          icon: Icons.person_outline_rounded,
                          textInputAction: TextInputAction.next,
                        ),
                        SizedBox(height: _isSmall(context) ? 14 : 16),
                        _label(context, 'Nomor Rumah'),
                        const SizedBox(height: 8),
                        _inputField(
                          context,
                          controller: _numberController,
                          hint: 'Contoh: No: 12',
                          icon: Icons.home_outlined,
                          textInputAction: TextInputAction.next,
                        ),
                        SizedBox(height: _isSmall(context) ? 14 : 16),
                        _label(context, 'Isi Informasi'),
                        const SizedBox(height: 8),
                        _inputField(
                          context,
                          controller: _contentController,
                          hint: 'Tulis informasi untuk warga...',
                          icon: Icons.edit_note_rounded,
                          maxLines: 5,
                          textInputAction: TextInputAction.newline,
                        ),
                      ],
                    ),
                    SizedBox(height: _isSmall(context) ? 14 : 16),
                    _mediaCard(context),
                    SizedBox(height: _isSmall(context) ? 16 : 20),
                    _submitButton(context),
                  ],
                ),
              ),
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
        border: Border.all(color: TambahInformasiPage.borderGrey),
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
      style: _textStyle(
        context,
        size: 12,
        weight: FontWeight.w600,
        color: TambahInformasiPage.textDark,
      ),
    );
  }

  Widget _inputField(
    BuildContext context, {
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    int maxLines = 1,
    TextInputAction? textInputAction,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      textInputAction: textInputAction,
      style: _textStyle(
        context,
        size: 12,
        weight: FontWeight.w500,
        color: TambahInformasiPage.textDark,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: _textStyle(
          context,
          size: 12,
          weight: FontWeight.w400,
          color: TambahInformasiPage.textGrey,
        ),
        prefixIcon:
            maxLines == 1
                ? Icon(
                  icon,
                  color: TambahInformasiPage.textGrey,
                  size: _isSmall(context) ? 20 : 22,
                )
                : null,
        filled: true,
        fillColor: const Color(0xFFF9FAFB),
        contentPadding: EdgeInsets.symmetric(
          horizontal: _isSmall(context) ? 12 : 14,
          vertical: _isSmall(context) ? 12 : 14,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: TambahInformasiPage.borderGrey),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: TambahInformasiPage.primaryRed,
            width: 1.4,
          ),
        ),
      ),
    );
  }

  Widget _mediaCard(BuildContext context) {
    return _formCard(
      context,
      children: [
        _label(context, 'Media Informasi'),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _mediaButton(
                context,
                icon: Icons.image_rounded,
                title: 'Gambar',
                subtitle: 'Kamera/Galeri',
                onTap: _showImageSourceSheet,
              ),
            ),
            SizedBox(width: _isSmall(context) ? 8 : 10),
            Expanded(
              child: _mediaButton(
                context,
                icon:
                    _isRecording
                        ? Icons.stop_circle_rounded
                        : Icons.mic_rounded,
                title: _isRecording ? 'Stop' : 'Voice',
                subtitle: _isRecording ? 'Sedang rekam' : 'Rekam suara',
                onTap: _toggleRecording,
                active: _isRecording,
              ),
            ),
            SizedBox(width: _isSmall(context) ? 8 : 10),
            Expanded(
              child: _mediaButton(
                context,
                icon: Icons.videocam_rounded,
                title: 'Video',
                subtitle: 'Rekam/Upload',
                onTap: _showVideoSourceSheet,
              ),
            ),
          ],
        ),
        if (_imageUrl != null || _imagePath != null) ...[
          const SizedBox(height: 14),
          _imagePreview(context),
        ],
        if (_videoPath != null) ...[
          const SizedBox(height: 14),
          _videoPreview(context),
        ],
        if (_voicePath != null) ...[
          const SizedBox(height: 14),
          _voicePreview(context),
        ],
      ],
    );
  }

  Widget _mediaButton(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool active = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: EdgeInsets.all(_isSmall(context) ? 9 : 11),
        decoration: BoxDecoration(
          color:
              active
                  ? TambahInformasiPage.primaryRed.withOpacity(0.1)
                  : const Color(0xFFF9FAFB),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color:
                active
                    ? TambahInformasiPage.primaryRed
                    : TambahInformasiPage.borderGrey,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: TambahInformasiPage.primaryRed,
              size: _isSmall(context) ? 23 : 26,
            ),
            const SizedBox(height: 7),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _textStyle(
                context,
                size: 10.5,
                weight: FontWeight.w600,
                color: TambahInformasiPage.textDark,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _textStyle(
                context,
                size: 8.2,
                weight: FontWeight.w400,
                color: TambahInformasiPage.textGrey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _imagePreview(BuildContext context) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: AspectRatio(
            aspectRatio: 16 / 8,
            child:
                _imagePath != null
                    ? Image.file(
                      File(_imagePath!),
                      width: double.infinity,
                      fit: BoxFit.cover,
                    )
                    : Image.network(
                      _imageUrl!,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
          ),
        ),
        Positioned(top: 8, right: 8, child: _removeCircleButton(_removeImage)),
      ],
    );
  }

  Widget _videoPreview(BuildContext context) {
    return Stack(
      children: [
        _VideoPreviewPlayer(videoPath: _videoPath!),
        Positioned(top: 8, right: 8, child: _removeCircleButton(_removeVideo)),
      ],
    );
  }

  Widget _removeCircleButton(VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(100),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.55),
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.close_rounded, color: Colors.white, size: 20),
      ),
    );
  }

  Widget _voicePreview(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: _isSmall(context) ? 10 : 12,
        vertical: _isSmall(context) ? 9 : 11,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1F2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFFCDD2)),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: _togglePreviewVoice,
            borderRadius: BorderRadius.circular(100),
            child: Container(
              width: _isSmall(context) ? 36 : 40,
              height: _isSmall(context) ? 36 : 40,
              decoration: const BoxDecoration(
                color: TambahInformasiPage.primaryRed,
                shape: BoxShape.circle,
              ),
              child: Icon(
                _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                color: Colors.white,
                size: _isSmall(context) ? 23 : 26,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Row(
              children: List.generate(_isSmall(context) ? 16 : 22, (index) {
                final height = 8.0 + ((index % 5) * 4);

                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1.2),
                    child: Container(
                      height: height,
                      decoration: BoxDecoration(
                        color: TambahInformasiPage.primaryRed.withOpacity(0.65),
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: _removeVoice,
            borderRadius: BorderRadius.circular(100),
            child: const Padding(
              padding: EdgeInsets.all(6),
              child: Icon(
                Icons.delete_outline_rounded,
                color: TambahInformasiPage.primaryRed,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _submitButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: _isSmall(context) ? 48 : 52,
      child: ElevatedButton.icon(
        onPressed: _isSaving ? null : _submit,
        icon:
            _isSaving
                ? SizedBox(
                  width: _isSmall(context) ? 18 : 20,
                  height: _isSmall(context) ? 18 : 20,
                  child: const CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
                : const Icon(Icons.send_rounded, color: Colors.white),
        label: Text(
          _isSaving
              ? 'Menyimpan...'
              : widget.isEdit
              ? 'Simpan Perubahan'
              : 'Kirim Informasi',
          style: _textStyle(
            context,
            size: 13,
            weight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: TambahInformasiPage.primaryRed,
          disabledBackgroundColor: TambahInformasiPage.primaryRed.withOpacity(
            0.6,
          ),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}

class _VideoPreviewPlayer extends StatefulWidget {
  final String videoPath;

  const _VideoPreviewPlayer({required this.videoPath});

  @override
  State<_VideoPreviewPlayer> createState() => _VideoPreviewPlayerState();
}

class _VideoPreviewPlayerState extends State<_VideoPreviewPlayer> {
  late final VideoPlayerController _controller;

  bool _isReady = false;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();

    _controller = VideoPlayerController.file(File(widget.videoPath));

    _controller
        .initialize()
        .then((_) {
          if (!mounted) return;

          setState(() {
            _isReady = true;
          });
        })
        .catchError((_) {
          if (!mounted) return;

          setState(() {
            _hasError = true;
          });
        });
  }

  Future<void> _togglePlay() async {
    if (!_isReady || _hasError) return;

    if (_controller.value.isPlaying) {
      await _controller.pause();
    } else {
      if (_controller.value.position >= _controller.value.duration) {
        await _controller.seekTo(Duration.zero);
      }

      await _controller.play();
    }

    if (!mounted) return;

    setState(() {});
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final small = MediaQuery.of(context).size.width < 380;

    if (_hasError) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: Container(
            color: const Color(0xFFE5E7EB),
            child: const Center(
              child: Icon(
                Icons.videocam_off_outlined,
                color: TambahInformasiPage.textGrey,
              ),
            ),
          ),
        ),
      );
    }

    if (!_isReady) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: Container(
            color: const Color(0xFFE5E7EB),
            child: const Center(
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        ),
      );
    }

    final aspectRatio =
        _controller.value.aspectRatio <= 0
            ? 16 / 9
            : _controller.value.aspectRatio;

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(child: VideoPlayer(_controller)),
            Positioned.fill(
              child: Material(
                color: Colors.black.withOpacity(0.18),
                child: InkWell(
                  onTap: _togglePlay,
                  child: Center(
                    child: Container(
                      width: small ? 44 : 52,
                      height: small ? 44 : 52,
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.55),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        _controller.value.isPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        color: Colors.white,
                        size: small ? 28 : 34,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
