import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/message_model.dart';
import '../../services/chat_service.dart';
import '../../services/supabase_storage_service.dart';
import '../../widgets/chat/chat_input_bar.dart';
import '../../widgets/chat/message_bubble.dart';

class ChatRoomScreen extends StatefulWidget {
  final String receiverEmail;
  final String receiverId;

  const ChatRoomScreen({
    super.key,
    required this.receiverEmail,
    required this.receiverId,
  });

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  static const Color _bgDark = Color(0xFF0B141A);
  static const Color _surfaceDark = Color(0xFF141F26);
  static const Color _waGreenBright = Color(0xFF25D366);
  static const Color _waGreenDeep = Color(0xFF075E54);
  static const Color _gold = Color(0xFFD4AF37);

  final TextEditingController _msgController = TextEditingController();
  final ChatService _chatService = ChatService();
  final ImagePicker _picker = ImagePicker();
  bool _isSending = false;
  MessageModel? _replyingTo;

  @override
  void initState() {
    super.initState();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      _chatService.markMessagesAsRead(
        currentUserId: uid,
        receiverId: widget.receiverId,
      );
    }
  }

  @override
  void dispose() {
    _msgController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage(User currentUser) async {
    final msg = _msgController.text.trim();
    if (msg.isEmpty || _isSending) return;

    final reply = _replyingTo;
    setState(() {
      _isSending = true;
      _replyingTo = null;
    });
    _msgController.clear();

    try {
      await _chatService.sendTextMessage(
        senderId: currentUser.uid,
        senderEmail: currentUser.email ?? '',
        receiverId: widget.receiverId,
        receiverEmail: widget.receiverEmail,
        message: msg,
        replyToId: reply?.id,
        replyToText: reply?.message,
        replyToSender: reply == null
            ? null
            : (reply.senderId == currentUser.uid ? 'أنت' : widget.receiverEmail),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر إرسال الرسالة، أعد المحاولة')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _pickAndSendImage(User currentUser, ImageSource source) async {
    if (_isSending) return;
    final picked = await _picker.pickImage(source: source, imageQuality: 75);
    if (picked == null) return;

    final reply = _replyingTo;
    setState(() {
      _isSending = true;
      _replyingTo = null;
    });

    try {
      final imageUrl = await SupabaseStorageService.uploadMediaFile(
        file: File(picked.path),
        folder: 'images',
      );
      await _chatService.sendTextMessage(
        senderId: currentUser.uid,
        senderEmail: currentUser.email ?? '',
        receiverId: widget.receiverId,
        receiverEmail: widget.receiverEmail,
        message: '📷 صورة',
        type: 'image',
        mediaUrl: imageUrl,
        replyToId: reply?.id,
        replyToText: reply?.message,
        replyToSender: reply == null
            ? null
            : (reply.senderId == currentUser.uid ? 'أنت' : widget.receiverEmail),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر رفع الصورة، تحقق من الاتصال')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _pickAndSendFile(User currentUser) async {
    if (_isSending) return;
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'doc', 'docx', 'xls', 'xlsx', 'txt'],
    );
    final path = result?.files.single.path;
    if (path == null) return;

    final fileName = result!.files.single.name;
    final reply = _replyingTo;
    setState(() {
      _isSending = true;
      _replyingTo = null;
    });

    try {
      final fileUrl = await SupabaseStorageService.uploadMediaFile(
        file: File(path),
        folder: 'documents',
      );
      await _chatService.sendTextMessage(
        senderId: currentUser.uid,
        senderEmail: currentUser.email ?? '',
        receiverId: widget.receiverId,
        receiverEmail: widget.receiverEmail,
        message: fileName,
        type: 'file',
        mediaUrl: fileUrl,
        replyToId: reply?.id,
        replyToText: reply?.message,
        replyToSender: reply == null
            ? null
            : (reply.senderId == currentUser.uid ? 'أنت' : widget.receiverEmail),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر رفع المستند، تحقق من الاتصال')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  void _showStageNotice(String featureTitle) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$featureTitle جاهز للربط في الخطوة القادمة')),
    );
  }

  void _showAttachmentMenu(User currentUser) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: _surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _attachOption(
                  icon: Icons.photo_library_rounded,
                  label: 'المعرض',
                  color: const Color(0xFFD3396D),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickAndSendImage(currentUser, ImageSource.gallery);
                  },
                ),
                _attachOption(
                  icon: Icons.camera_alt_rounded,
                  label: 'الكاميرا',
                  color: const Color(0xFF00A884),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickAndSendImage(currentUser, ImageSource.camera);
                  },
                ),
                _attachOption(
                  icon: Icons.insert_drive_file_rounded,
                  label: 'مستند',
                  color: const Color(0xFF7F66FF),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickAndSendFile(currentUser);
                  },
                ),
                _attachOption(
                  icon: Icons.headset_rounded,
                  label: 'صوت',
                  color: const Color(0xFFEE7B22),
                  onTap: () {
                    Navigator.pop(ctx);
                    _showStageNotice('إرسال المقاطع الصوتية');
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _attachOption({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.4),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 26),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _shadedHeaderButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(11),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [_waGreenBright, _waGreenDeep],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: Colors.white24, width: 0.8),
              boxShadow: [
                BoxShadow(
                  color: _waGreenDeep.withOpacity(0.45),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 19),
          ),
        ),
      ),
    );
  }

  Widget _buildReplyBanner(String currentUid) {
    final reply = _replyingTo;
    if (reply == null) return const SizedBox.shrink();
    final senderLabel =
        reply.senderId == currentUid ? 'أنت' : widget.receiverEmail;

    return Container(
      margin: const EdgeInsets.fromLTRB(10, 4, 10, 0),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: _surfaceDark,
        borderRadius: BorderRadius.circular(12),
        border: const Border(right: BorderSide(color: _gold, width: 3.5)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  senderLabel,
                  style: const TextStyle(
                    color: _gold,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  reply.message,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, color: Colors.white54, size: 18),
            onPressed: () => setState(() => _replyingTo = null),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      return const Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: _bgDark,
          body: Center(
            child: Text(
              'يرجى تسجيل الدخول',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ),
      );
    }

    final initial = widget.receiverEmail.isNotEmpty
        ? widget.receiverEmail[0].toUpperCase()
        : '?';

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bgDark,
        appBar: AppBar(
          backgroundColor: _surfaceDark,
          iconTheme: const IconThemeData(color: Colors.white),
          titleSpacing: 0,
          title: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: _waGreenDeep,
                child: Text(
                  initial,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.receiverEmail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Text(
                      'متصل الآن',
                      style: TextStyle(fontSize: 11.5, color: _waGreenBright),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            _shadedHeaderButton(
              icon: Icons.videocam_rounded,
              tooltip: 'اتصال فيديو',
              onTap: () => _showStageNotice('اتصال الفيديو'),
            ),
            _shadedHeaderButton(
              icon: Icons.call_rounded,
              tooltip: 'اتصال صوتي',
              onTap: () => _showStageNotice('الاتصال الصوتي'),
            ),
            const SizedBox(width: 6),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: StreamBuilder<List<MessageModel>>(
                stream: _chatService.messagesStream(
                  currentUserId: currentUser.uid,
                  receiverId: widget.receiverId,
                ),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Center(
                      child: Text(
                        'تعذر تحميل الرسائل حالياً',
                        style: TextStyle(color: Colors.white54),
                      ),
                    );
                  }
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(color: _waGreenBright),
                    );
                  }

                  final messages = snapshot.data ?? const <MessageModel>[];
                  final hasUnread = messages.any(
                    (m) => m.receiverId == currentUser.uid && !m.isRead,
                  );
                  if (hasUnread) {
                    _chatService.markMessagesAsRead(
                      currentUserId: currentUser.uid,
                      receiverId: widget.receiverId,
                    );
                  }

                  if (messages.isEmpty) {
                    return const Center(
                      child: Text(
                        'ابدأ المحادثة الآمنة الآن',
                        style: TextStyle(color: Colors.white54),
                      ),
                    );
                  }

                  return ListView.builder(
                    reverse: true,
                    padding: const EdgeInsets.all(10),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final message = messages[index];
                      final isMe = message.senderId == currentUser.uid;
                      return MessageBubble(
                        message: message,
                        isMe: isMe,
                        onReply: () => setState(() => _replyingTo = message),
                        onDelete: () => _chatService.deleteMessageForEveryone(
                          currentUserId: currentUser.uid,
                          receiverId: widget.receiverId,
                          messageId: message.id,
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            _buildReplyBanner(currentUser.uid),
            ChatInputBar(
              controller: _msgController,
              isSending: _isSending,
              onSend: () => _sendMessage(currentUser),
              onAttachTap: () => _showAttachmentMenu(currentUser),
              onCameraTap: () =>
                  _pickAndSendImage(currentUser, ImageSource.camera),
              onMicTap: () => _showStageNotice('تسجيل رسالة صوتية'),
            ),
          ],
        ),
      ),
    );
  }
}
