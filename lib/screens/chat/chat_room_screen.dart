import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/theme/salalah_theme.dart';
import '../../models/message_model.dart';
import '../../services/chat_media_actions.dart';
import '../../services/chat_service.dart';
import '../../services/voice_recorder_service.dart';
import '../../widgets/chat/chat_attachment_sheet.dart';
import '../../widgets/chat/chat_input_bar.dart';
import '../../widgets/chat/chat_room_app_bar.dart';
import '../../widgets/chat/chat_room_dialogs.dart';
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
  final TextEditingController _msgController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  final ChatService _chatService = ChatService();
  final VoiceRecorderService _voiceService = VoiceRecorderService();
  late final ChatMediaActions _mediaActions;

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
    _mediaActions = ChatMediaActions(chatService: _chatService);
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

  void _setSending(bool value) {
    if (mounted) setState(() => _isSending = value);
  }

  void _clearReply() {
    if (mounted) setState(() => _replyingTo = null);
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
      _setSending(false);
    }
  }

  Future<void> _handleEditMessage(User currentUser, MessageModel message) async {
    final updatedText = await showEditMessageDialog(
      context: context,
      initialText: message.message,
    );
    if (updatedText == null ||
        updatedText.isEmpty ||
        updatedText == message.message.trim()) {
      return;
    }
    try {
      await _chatService.editMessage(
        currentUserId: currentUser.uid,
        receiverId: widget.receiverId,
        messageId: message.id,
        newMessage: updatedText,
      );
    } catch (_) {
      _showNotice('تعذر تعديل الرسالة حالياً');
    }
  }

  Future<void> _handleDeleteForMe(User currentUser, MessageModel message) async {
    try {
      await _chatService.deleteMessageForMe(
        currentUserId: currentUser.uid,
        receiverId: widget.receiverId,
        messageId: message.id,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('تم حذف الرسالة لديك فقط'),
          action: SnackBarAction(
            label: 'تراجع',
            textColor: SalalahTheme.gold,
            onPressed: () => _chatService.undoDeleteMessageForMe(
              currentUserId: currentUser.uid,
              receiverId: widget.receiverId,
              messageId: message.id,
            ),
          ),
        ),
      );
    } catch (_) {
      _showNotice('تعذر حذف الرسالة حالياً');
    }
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
    await _mediaActions.sendVoiceRecording(
      currentUser: currentUser,
      receiverId: widget.receiverId,
      receiverEmail: widget.receiverEmail,
      result: result,
      replyingTo: _replyingTo,
      onClearReply: _clearReply,
      onSendingChanged: _setSending,
      onNotice: _showNotice,
    );
  }

  void _openGalleryOptions(User currentUser) {
    showChatSubOptionsSheet(
      context: context,
      items: [
        ListTile(
          leading:
              const Icon(Icons.photo_rounded, color: SalalahTheme.waGreenBright),
          title: const Text('صورة', style: TextStyle(color: Colors.white)),
          onTap: () {
            Navigator.pop(context);
            _mediaActions.pickAndSendImage(
              context: context,
              currentUser: currentUser,
              receiverId: widget.receiverId,
              receiverEmail: widget.receiverEmail,
              source: ImageSource.gallery,
              replyingTo: _replyingTo,
              onClearReply: _clearReply,
              onSendingChanged: _setSending,
              onNotice: _showNotice,
            );
          },
        ),
        ListTile(
          leading:
              const Icon(Icons.collections_rounded, color: SalalahTheme.gold),
          title: const Text('ألبوم صور', style: TextStyle(color: Colors.white)),
          onTap: () {
            Navigator.pop(context);
            _mediaActions.pickAndSendAlbum(
              context: context,
              currentUser: currentUser,
              receiverId: widget.receiverId,
              receiverEmail: widget.receiverEmail,
              replyingTo: _replyingTo,
              onClearReply: _clearReply,
              onSendingChanged: _setSending,
              onNotice: _showNotice,
            );
          },
        ),
        ListTile(
          leading: const Icon(
            Icons.video_library_rounded,
            color: SalalahTheme.waGreenBright,
          ),
          title: const Text('فيديو', style: TextStyle(color: Colors.white)),
          onTap: () {
            Navigator.pop(context);
            _mediaActions.pickAndSendVideo(
              context: context,
              currentUser: currentUser,
              receiverId: widget.receiverId,
              receiverEmail: widget.receiverEmail,
              replyingTo: _replyingTo,
              onClearReply: _clearReply,
              onSendingChanged: _setSending,
              onNotice: _showNotice,
            );
          },
        ),
      ],
    );
  }

  void _openDocumentOptions(User currentUser) {
    showChatSubOptionsSheet(
      context: context,
      items: [
        ListTile(
          leading: const Icon(
            Icons.insert_drive_file_rounded,
            color: SalalahTheme.waGreenBright,
          ),
          title:
              const Text('اختيار مستند', style: TextStyle(color: Colors.white)),
          onTap: () {
            Navigator.pop(context);
            _mediaActions.pickAndSendFile(
              currentUser: currentUser,
              receiverId: widget.receiverId,
              receiverEmail: widget.receiverEmail,
              replyingTo: _replyingTo,
              onClearReply: _clearReply,
              onSendingChanged: _setSending,
              onNotice: _showNotice,
            );
          },
        ),
        ListTile(
          leading: const Icon(
            Icons.document_scanner_rounded,
            color: SalalahTheme.gold,
          ),
          title: const Text(
            'مسح مستند ضوئياً (PDF)',
            style: TextStyle(color: Colors.white),
          ),
          onTap: () {
            Navigator.pop(context);
            _mediaActions.scanAndSendPdf(
              context: context,
              currentUser: currentUser,
              receiverId: widget.receiverId,
              receiverEmail: widget.receiverEmail,
              replyingTo: _replyingTo,
              onClearReply: _clearReply,
              onSendingChanged: _setSending,
              onNotice: _showNotice,
            );
          },
        ),
      ],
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
      _showNotice(next ? 'تم الحظر' : 'تم إلغاء الحظر');
    } else if (action == 'clear') {
      final confirmed = await showClearChatConfirmDialog(context);
      if (confirmed) {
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
          backgroundColor: SalalahTheme.bgDark,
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
        backgroundColor: SalalahTheme.bgDark,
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
          onVideoCallTap: () => _showNotice('خدمة مكالمات الفيديو قيد التفعيل'),
          onVoiceCallTap: () =>
              _showNotice('خدمة المكالمات الصوتية قيد التفعيل'),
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
                      child: CircularProgressIndicator(
                        color: SalalahTheme.waGreenBright,
                      ),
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
                        currentUserId: currentUser.uid,
                        onReply: () => setState(() => _replyingTo = message),
                        onEdit: () => _handleEditMessage(currentUser, message),
                        onReact: (emoji) => _chatService.toggleReaction(
                          currentUserId: currentUser.uid,
                          receiverId: widget.receiverId,
                          messageId: message.id,
                          emoji: emoji,
                          currentReaction: message.reactions[currentUser.uid],
                        ),
                        onDeleteForMe: () =>
                            _handleDeleteForMe(currentUser, message),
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
              onCancel: _clearReply,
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
                    onGalleryTap: () => _openGalleryOptions(currentUser),
                    onCameraTap: () => _mediaActions.pickAndSendImage(
                      context: context,
                      currentUser: currentUser,
                      receiverId: widget.receiverId,
                      receiverEmail: widget.receiverEmail,
                      source: ImageSource.camera,
                      replyingTo: _replyingTo,
                      onClearReply: _clearReply,
                      onSendingChanged: _setSending,
                      onNotice: _showNotice,
                    ),
                    onDocumentTap: () => _openDocumentOptions(currentUser),
                    onAudioTap: () => _mediaActions.pickAndSendAudio(
                      currentUser: currentUser,
                      receiverId: widget.receiverId,
                      receiverEmail: widget.receiverEmail,
                      replyingTo: _replyingTo,
                      onClearReply: _clearReply,
                      onSendingChanged: _setSending,
                      onNotice: _showNotice,
                    ),
                  ),
                  onCameraTap: () => _mediaActions.pickAndSendImage(
                    context: context,
                    currentUser: currentUser,
                    receiverId: widget.receiverId,
                    receiverEmail: widget.receiverEmail,
                    source: ImageSource.camera,
                    replyingTo: _replyingTo,
                    onClearReply: _clearReply,
                    onSendingChanged: _setSending,
                    onNotice: _showNotice,
                  ),
                  onMicTap: _startVoiceRecording,
                  onVideoNoteTap: () => _mediaActions.recordAndSendVideoNote(
                    currentUser: currentUser,
                    receiverId: widget.receiverId,
                    receiverEmail: widget.receiverEmail,
                    replyingTo: _replyingTo,
                    onClearReply: _clearReply,
                    onSendingChanged: _setSending,
                    onNotice: _showNotice,
                  ),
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
