import 'dart:async';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/message_model.dart';
import '../../services/chat_service.dart';
import '../../services/supabase_storage_service.dart';
import '../../services/voice_recorder_service.dart';
import '../../widgets/chat/chat_attachment_sheet.dart';
import '../../widgets/chat/chat_input_bar.dart';
import '../../widgets/chat/chat_room_app_bar.dart';
import '../../widgets/chat/media_preview_screen.dart';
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

  final TextEditingController _msgController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  final ChatService _chatService = ChatService();
  final VoiceRecorderService _voiceService = VoiceRecorderService();
  final ImagePicker _picker = ImagePicker();

  bool _isSending = false;
  bool _isMarkingRead = false;
  bool _isTypingLocal = false;
  bool _isSearching = false;
  bool _isMuted = false;
  bool _isBlocked = false;
  String _searchQuery = '';
  Timer? _typingTimer;
  MessageModel? _replyingTo;

  @override
  void initState() {
    super.initState();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      _chatService.setUserPresence(userId: uid, isOnline: true);
      _markReadSafely(uid);
    }
    _msgController.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _typingTimer?.cancel();
    _msgController.removeListener(_onTextChanged);
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null && _isTypingLocal) {
      _chatService.setTypingStatus(
        currentUserId: uid,
        receiverId: widget.receiverId,
        isTyping: false,
      );
    }
    _voiceService.dispose();
    _msgController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final hasText = _msgController.text.trim().isNotEmpty;

    if (hasText && !_isTypingLocal) {
      _isTypingLocal = true;
      _chatService.setTypingStatus(
        currentUserId: uid,
        receiverId: widget.receiverId,
        isTyping: true,
      );
    }
    _typingTimer?.cancel();
    if (hasText) {
      _typingTimer = Timer(const Duration(seconds: 2), () {
        if (!_isTypingLocal) return;
        _isTypingLocal = false;
        _chatService.setTypingStatus(
          currentUserId: uid,
          receiverId: widget.receiverId,
          isTyping: false,
        );
      });
    } else if (_isTypingLocal) {
      _isTypingLocal = false;
      _chatService.setTypingStatus(
        currentUserId: uid,
        receiverId: widget.receiverId,
        isTyping: false,
      );
    }
  }

  Future<void> _markReadSafely(String currentUid) async {
    if (_isMarkingRead) return;
    _isMarkingRead = true;
    try {
      await _chatService.markMessagesAsRead(
        currentUserId: currentUid,
        receiverId: widget.receiverId,
      );
    } finally {
      _isMarkingRead = false;
    }
  }

  void _showNotice(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  String _formatMediaLabel({
    required String basePlaceholder,
    required MediaPreviewResult preview,
  }) {
    if (preview.caption.isNotEmpty) {
      return preview.isHd ? '[HD] ${preview.caption}' : preview.caption;
    }
    return preview.isHd ? '$basePlaceholder (HD)' : basePlaceholder;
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
    _isTypingLocal = false;
    _typingTimer?.cancel();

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
      _showNotice('تعذر إرسال الرسالة، أعد المحاولة');
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _uploadAndSendMedia({
    required User currentUser,
    required File file,
    required String folder,
    required String type,
    required String label,
    required String errorText,
  }) async {
    if (_isSending) return;
    final reply = _replyingTo;
    setState(() {
      _isSending = true;
      _replyingTo = null;
    });
    try {
      final url = await SupabaseStorageService.uploadMediaFile(
        file: file,
        folder: folder,
      );
      await _chatService.sendTextMessage(
        senderId: currentUser.uid,
        senderEmail: currentUser.email ?? '',
        receiverId: widget.receiverId,
        receiverEmail: widget.receiverEmail,
        message: label,
        type: type,
        mediaUrl: url,
        replyToId: reply?.id,
        replyToText: reply?.message,
        replyToSender: reply == null
            ? null
            : (reply.senderId == currentUser.uid ? 'أنت' : widget.receiverEmail),
      );
    } on StorageValidationException catch (e) {
      _showNotice(e.message);
    } catch (_) {
      _showNotice(errorText);
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _pickAndSendImage(User currentUser, ImageSource source) async {
    final picked = await _picker.pickImage(source: source, imageQuality: 92);
    if (picked == null || !mounted) return;

    final file = File(picked.path);
    final preview = await Navigator.push<MediaPreviewResult>(
      context,
      MaterialPageRoute(
        builder: (_) => MediaPreviewScreen(
          file: file,
          isVideo: false,
          receiverEmail: widget.receiverEmail,
        ),
      ),
    );
    if (preview == null || !mounted) return;

    await _uploadAndSendMedia(
      currentUser: currentUser,
      file: file,
      folder: 'images',
      type: 'image',
      label: _formatMediaLabel(basePlaceholder: '📷 صورة', preview: preview),
      errorText: 'تعذر رفع الصورة، تحقق من الاتصال',
    );
  }

  Future<void> _pickAndSendVideo(User currentUser) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: _surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(
                  Icons.video_library_rounded,
                  color: _waGreenBright,
                ),
                title: const Text(
                  'فيديو من المعرض',
                  style: TextStyle(color: Colors.white),
                ),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
              ListTile(
                leading: const Icon(
                  Icons.videocam_rounded,
                  color: _waGreenBright,
                ),
                title: const Text(
                  'تصوير فيديو بالكاميرا',
                  style: TextStyle(color: Colors.white),
                ),
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null || !mounted) return;

    final picked = await _picker.pickVideo(
      source: source,
      maxDuration: const Duration(minutes: 5),
    );
    if (picked == null || !mounted) return;

    final file = File(picked.path);
    final preview = await Navigator.push<MediaPreviewResult>(
      context,
      MaterialPageRoute(
        builder: (_) => MediaPreviewScreen(
          file: file,
          isVideo: true,
          receiverEmail: widget.receiverEmail,
        ),
      ),
    );
    if (preview == null || !mounted) return;

    await _uploadAndSendMedia(
      currentUser: currentUser,
      file: file,
      folder: 'video',
      type: 'video',
      label: _formatMediaLabel(basePlaceholder: '🎥 فيديو', preview: preview),
      errorText: 'تعذر رفع الفيديو، تحقق من الاتصال',
    );
  }

  Future<void> _pickAndSendFile(User currentUser) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'doc', 'docx', 'xls', 'xlsx', 'txt'],
    );
    final path = result?.files.single.path;
    if (path == null) return;
    await _uploadAndSendMedia(
      currentUser: currentUser,
      file: File(path),
      folder: 'documents',
      type: 'file',
      label: result!.files.single.name,
      errorText: 'تعذر رفع المستند، تحقق من الاتصال',
    );
  }

  Future<void> _pickAndSendAudioFile(User currentUser) async {
    final result = await FilePicker.platform.pickFiles(type: FileType.audio);
    final path = result?.files.single.path;
    if (path == null) return;
    await _uploadAndSendMedia(
      currentUser: currentUser,
      file: File(path),
      folder: 'audio',
      type: 'audio',
      label: result!.files.single.name,
      errorText: 'تعذر رفع المقطع الصوتي، تحقق من الاتصال',
    );
  }

  Future<void> _startVoiceRecording() async {
    final started = await _voiceService.start();
    if (!started) {
      _showNotice('يرجى السماح بصلاحية الميكروفون لتسجيل رسالة صوتية');
    }
  }

  Future<void> _sendVoiceRecording(User currentUser) async {
    final result = await _voiceService.stop();
    if (result == null) return;
    await _uploadAndSendMedia(
      currentUser: currentUser,
      file: result.file,
      folder: 'audio',
      type: 'audio',
      label: '🎤 رسالة صوتية (${result.durationLabel})',
      errorText: 'تعذر إرسال الرسالة الصوتية، تحقق من الاتصال',
    );
  }

  Future<void> _handleMenuAction(String action, User currentUser) async {
    if (action == 'search') {
      setState(() {
        _isSearching = true;
        _searchQuery = '';
        _searchController.clear();
      });
    } else if (action == 'mute') {
      final next = !_isMuted;
      await _chatService.toggleMuteChat(
        currentUserId: currentUser.uid,
        receiverId: widget.receiverId,
        mute: next,
      );
      if (mounted) setState(() => _isMuted = next);
      _showNotice(next ? 'تم كتم إشعارات المحادثة' : 'تم إلغاء كتم الإشعارات');
    } else if (action == 'block') {
      final next = !_isBlocked;
      await _chatService.toggleBlockUser(
        currentUserId: currentUser.uid,
        targetUserId: widget.receiverId,
        block: next,
      );
      if (mounted) setState(() => _isBlocked = next);
      _showNotice(next ? 'تم حظر المستخدم' : 'تم إلغاء حظر المستخدم');
    } else if (action == 'clear') {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            backgroundColor: _surfaceDark,
            title: const Text(
              'مسح محتوى الدردشة',
              style: TextStyle(color: Colors.white),
            ),
            content: const Text(
              'هل تريد مسح جميع الرسائل في هذه المحادثة؟',
              style: TextStyle(color: Colors.white70),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('إلغاء'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text(
                  'مسح',
                  style: TextStyle(color: Colors.redAccent),
                ),
              ),
            ],
          ),
        ),
      );
      if (ok == true) {
        await _chatService.clearChat(
          currentUserId: currentUser.uid,
          receiverId: widget.receiverId,
        );
        _showNotice('تم مسح محتوى الدردشة');
      }
    }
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

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bgDark,
        appBar: ChatRoomAppBar(
          currentUid: currentUser.uid,
          receiverId: widget.receiverId,
          receiverEmail: widget.receiverEmail,
          chatService: _chatService,
          isSearching: _isSearching,
          isMuted: _isMuted,
          isBlocked: _isBlocked,
          searchController: _searchController,
          onSearchChanged: (v) =>
              setState(() => _searchQuery = v.trim().toLowerCase()),
          onCloseSearch: () => setState(() {
            _isSearching = false;
            _searchQuery = '';
            _searchController.clear();
          }),
          onVideoCallTap: () => _showNotice('مكالمة الفيديو في المرحلة 9'),
          onVoiceCallTap: () => _showNotice('المكالمة الصوتية في المرحلة 9'),
          onMenuAction: (action) => _handleMenuAction(action, currentUser),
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

                  final all = snapshot.data ?? const <MessageModel>[];
                  if (all.any(
                    (m) => m.receiverId == currentUser.uid && !m.isRead,
                  )) {
                    WidgetsBinding.instance.addPostFrameCallback(
                      (_) => _markReadSafely(currentUser.uid),
                    );
                  }

                  final messages = _searchQuery.isEmpty
                      ? all
                      : all
                          .where(
                            (m) =>
                                m.message.toLowerCase().contains(_searchQuery),
                          )
                          .toList();

                  if (messages.isEmpty) {
                    return Center(
                      child: Text(
                        _searchQuery.isEmpty
                            ? 'ابدأ المحادثة الآمنة الآن'
                            : 'لا توجد رسائل مطابقة للبحث',
                        style: const TextStyle(color: Colors.white54),
                      ),
                    );
                  }

                  return ListView.builder(
                    reverse: true,
                    padding: const EdgeInsets.all(10),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final message = messages[index];
                      return MessageBubble(
                        message: message,
                        isMe: message.senderId == currentUser.uid,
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
            ChatReplyBanner(
              replyingTo: _replyingTo,
              currentUid: currentUser.uid,
              receiverEmail: widget.receiverEmail,
              onCancel: () => setState(() => _replyingTo = null),
            ),
            ValueListenableBuilder<VoiceRecorderState>(
              valueListenable: _voiceService.state,
              builder: (context, recState, _) {
                return ChatInputBar(
                  controller: _msgController,
                  isSending: _isSending,
                  isRecording: recState.isRecording,
                  isRecordingPaused: recState.isPaused,
                  recordingDuration: recState.duration,
                  onSend: () => _sendMessage(currentUser),
                  onAttachTap: () => showChatAttachmentMenu(
                    context: context,
                    onGalleryTap: () =>
                        _pickAndSendImage(currentUser, ImageSource.gallery),
                    onCameraTap: () =>
                        _pickAndSendImage(currentUser, ImageSource.camera),
                    onVideoTap: () => _pickAndSendVideo(currentUser),
                    onDocumentTap: () => _pickAndSendFile(currentUser),
                    onAudioTap: () => _pickAndSendAudioFile(currentUser),
                  ),
                  onCameraTap: () =>
                      _pickAndSendImage(currentUser, ImageSource.camera),
                  onMicTap: _startVoiceRecording,
                  onCancelRecording: _voiceService.cancel,
                  onTogglePauseRecording: _voiceService.togglePause,
                  onSendRecording: () => _sendVoiceRecording(currentUser),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
