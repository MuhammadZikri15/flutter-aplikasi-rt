import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/chat_services.dart';

class ChatPage extends StatefulWidget {
  final String receiverId;
  final String receiverName;

  const ChatPage({
    super.key,
    required this.receiverId,
    required this.receiverName,
  });

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  static const String appFont = 'Poppins';

  static const Color primaryRed = Color(0xFFEF2028);
  static const Color backgroundGrey = Color(0xFFF5F6FA);
  static const Color textDark = Color(0xFF111827);
  static const Color textGrey = Color(0xFF6B7280);
  static const Color borderGrey = Color(0xFFE5E7EB);

  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  ChatLoginUser? currentUser;
  List<ChatMessage> messages = [];
  Timer? _timer;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _initChat();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _initChat() async {
    final user = await ChatService.getLoginSession();

    if (!mounted) return;

    setState(() {
      currentUser = user;
      isLoading = false;
    });

    await _loadMessages();

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _loadMessages();
    });
  }

  Future<void> _loadMessages() async {
    if (currentUser == null) return;

    final result = await ChatService.getConversation(
      currentUserId: currentUser!.idUser,
      otherUserId: widget.receiverId,
    );

    if (!mounted) return;

    setState(() {
      messages = result;
    });

    _scrollToBottom();
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();

    if (text.isEmpty || currentUser == null) return;

    _messageController.clear();

    await ChatService.sendMessage(
      senderId: currentUser!.idUser,
      senderName: currentUser!.namaUser,
      receiverId: widget.receiverId,
      receiverName: widget.receiverName,
      message: text,
    );

    await _loadMessages();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (!_scrollController.hasClients) return;

      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  String _formatTime(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');

    return '$hour:$minute';
  }

  TextStyle _style({
    required double size,
    required FontWeight weight,
    required Color color,
    double height = 1.2,
  }) {
    return TextStyle(
      fontFamily: appFont,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        backgroundColor: backgroundGrey,
        body: Center(child: CircularProgressIndicator(color: primaryRed)),
      );
    }

    if (currentUser == null) {
      return Scaffold(
        backgroundColor: backgroundGrey,
        appBar: AppBar(
          backgroundColor: primaryRed,
          foregroundColor: Colors.white,
          title: const Text('Chat'),
        ),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Text(
              'User belum login. Silakan login terlebih dahulu.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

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
          appBar: AppBar(
            backgroundColor: primaryRed,
            foregroundColor: Colors.white,
            elevation: 0,
            titleSpacing: 0,
            title: Row(
              children: [
                const CircleAvatar(
                  radius: 18,
                  backgroundColor: Colors.white,
                  child: Icon(Icons.person, color: primaryRed, size: 22),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.receiverName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _style(
                      size: 16,
                      weight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          body: Column(
            children: [
              Expanded(
                child:
                    messages.isEmpty
                        ? Center(
                          child: Text(
                            'Belum ada pesan.\nMulai percakapan sekarang.',
                            textAlign: TextAlign.center,
                            style: _style(
                              size: 13,
                              weight: FontWeight.w400,
                              color: textGrey,
                              height: 1.4,
                            ),
                          ),
                        )
                        : ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
                          itemCount: messages.length,
                          itemBuilder: (context, index) {
                            final item = messages[index];
                            final bool isMe =
                                item.senderId == currentUser!.idUser;

                            return Align(
                              alignment:
                                  isMe
                                      ? Alignment.centerRight
                                      : Alignment.centerLeft,
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.fromLTRB(
                                  12,
                                  9,
                                  12,
                                  7,
                                ),
                                constraints: BoxConstraints(
                                  maxWidth:
                                      MediaQuery.of(context).size.width * 0.74,
                                ),
                                decoration: BoxDecoration(
                                  color: isMe ? primaryRed : Colors.white,
                                  borderRadius: BorderRadius.only(
                                    topLeft: const Radius.circular(14),
                                    topRight: const Radius.circular(14),
                                    bottomLeft: Radius.circular(isMe ? 14 : 3),
                                    bottomRight: Radius.circular(isMe ? 3 : 14),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.06),
                                      blurRadius: 10,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.message,
                                      style: _style(
                                        size: 13,
                                        weight: FontWeight.w400,
                                        color: isMe ? Colors.white : textDark,
                                        height: 1.35,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: Text(
                                        _formatTime(item.createdAt),
                                        style: _style(
                                          size: 9,
                                          weight: FontWeight.w400,
                                          color:
                                              isMe
                                                  ? Colors.white.withOpacity(
                                                    0.78,
                                                  )
                                                  : textGrey,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
              ),
              _inputArea(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _inputArea() {
    return Container(
      padding: EdgeInsets.fromLTRB(
        12,
        10,
        12,
        10 + MediaQuery.of(context).viewPadding.bottom,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: borderGrey)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _messageController,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.newline,
              decoration: InputDecoration(
                hintText: 'Tulis pesan...',
                hintStyle: _style(
                  size: 13,
                  weight: FontWeight.w400,
                  color: textGrey,
                ),
                filled: true,
                fillColor: backgroundGrey,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _sendMessage,
            behavior: HitTestBehavior.opaque,
            child: Container(
              width: 46,
              height: 46,
              decoration: const BoxDecoration(
                color: primaryRed,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.send_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
