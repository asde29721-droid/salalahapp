import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/theme/salalah_theme.dart';
import '../../models/call_model.dart';
import '../../models/message_model.dart';
import '../../services/call_service.dart';
import '../../services/chat_media_actions.dart';
import '../../services/chat_service.dart';
import '../../services/voice_recorder_service.dart';
import '../../widgets/chat/chat_attachment_sheet.dart';
import '../../widgets/chat/chat_input_bar.dart';
import '../../widgets/chat/chat_media_sheets.dart';
import '../../widgets/chat/chat_messages_list.dart';
import '../../widgets/chat/chat_room_app_bar.dart';
import '../../widgets/chat/chat_room_bars.dart';
import '../../widgets/chat/chat_room_dialogs.dart';
import '../calls/call_screen.dart';
import 'chat_room_actions.dart';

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
  final CallService _callService = CallService();
  final VoiceRecorderService _voiceService = VoiceRecorderService();
  late final ChatMediaActions _mediaActions;
  late final ChatRoomActions _roomActions;

  bool _isSending = false;
  bool _isMarkingRead = false;
  bool _isTypingLocal = false;
  bool _isSearching = false;
  bool _isMuted = false;
  bool _isBlocked = false;
  String _searchQuery = '';
  Timer? _typingTimer;
  MessageModel? _replyingTo;
  List<MessageModel> _latestMessages = const [];
  final Set<String> _selectedIds = <String>{};

  @override
  void initState() {
    super.initState();
    _mediaActions = ChatMediaActions(chatService: _chatService);
    _roomActions = ChatRoomActions(
      chatService: _chatService,
      receiverId: widget.receiverId,
      onNotice: _showNotice,
    );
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

  void _toggleSelect(String messageId) {
    if (!mounted) return;
    setState(() {
      if (!_selectedIds.remove(messageId)) _selectedIds.add(messageId);
    });
  }

  void _clearSelection() {
    if (mounted) setState(() => _selectedIds.clear());
  }

  Future<void> _startCall(User currentUser, CallType type) async {
    if (_isBlocked) {
      _showNotice('يرجى رفع الحظر أولاً لإجراء مكالمة');
      return;
    }
    try {
      final callerName = (currentUser.displayName?.trim().isNotEmpty ?? false)
          ? currentUser.displayName!.trim()
          : (currentUser.email?.split('@').first ?? 'مستخدم');

      final call = await _callService.startCall(
        callerName: callerName,
        receiverId: widget.receiverId,
        receiverName: widget.receiverEmail,
        type: type,
      );
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => CallScreen(call: call, isIncoming: false),
        ),
      );
    } catch (_) {
      _showNotice('تعذر بدء المكالمة، أعد المحاولة');
    }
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

  Future<void> _startVoiceRecording() async {
    if (!await _voiceService.start()) {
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
      _showNotice(next ? 'تم الحظر' : 'تم رفع الحظر');
    } else if (action == 'clear') {
      if (await showClearChatConfirmDialog(context)) {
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

    final selectedMessages =
        _latestMessages.where((m) => _selectedIds.contains(m.id)).toList();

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
          onVideoCallTap: () => _startCall(currentUser, CallType.video),
          onVoiceCallTap: () => _startCall(currentUser, CallType.audio),
          onMenuAction: (action) => _handleMenuAction(action, currentUser),
        ),
        body: Column(
          children: [
            if (_selectedIds.isNotEmpty)
              SelectionActionBar(
                selectedCount: selectedMessages.length,
                onClose: _clearSelection,
                onForward: () async {
                  if (await _roomActions.forwardMessages(
                    context: context,
                    currentUser: currentUser,
                    messages: selectedMessages,
                  )) {
                    _clearSelection();
                  }
                },
                onStar: () async {
                  if (await _roomActions.starBatch(
                    currentUser: currentUser,
                    messageIds: _selectedIds.toList(),
                  )) {
                    _clearSelection();
                  }
                },
                onDelete: () async {
                  if (await _roomActions.deleteForMeBatch(
                    currentUser: currentUser,
                    messageIds: _selectedIds.toList(),
                  )) {
                    _clearSelection();
                  }
                },
              ),
            Expanded(
              child: ChatMessagesList(
                currentUser: currentUser,
                receiverId: widget.receiverId,
                chatService: _chatService,
                roomActions: _roomActions,
                searchQuery: _searchQuery,
                selectedIds: _selectedIds,
                onMessagesLoaded: (list) => _latestMessages = list,
                onMarkRead: () => _markReadSafely(currentUser.uid),
                onToggleSelect: _toggleSelect,
                onReply: (m) => setState(() => _replyingTo = m),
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
                    onGalleryTap: () => showChatGalleryOptionsSheet(
                      context: context,
                      mediaActions: _mediaActions,
                      currentUser: currentUser,
                      receiverId: widget.receiverId,
                      receiverEmail: widget.receiverEmail,
                      replyingTo: _replyingTo,
                      onClearReply: _clearReply,
                      onSendingChanged: _setSending,
                      onNotice: _showNotice,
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
                    onDocumentTap: () => showChatDocumentOptionsSheet(
                      context: context,
                      mediaActions: _mediaActions,
                      currentUser: currentUser,
                      receiverId: widget.receiverId,
                      receiverEmail: widget.receiverEmail,
                      replyingTo: _replyingTo,
                      onClearReply: _clearReply,
                      onSendingChanged: _setSending,
                      onNotice: _showNotice,
                    ),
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
