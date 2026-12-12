import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/group_model.dart';
import '../../services/group_service.dart';
import 'group_info_screen.dart';

class GroupChatScreen extends StatefulWidget {
  final String groupId;

  const GroupChatScreen({
    super.key,
    required this.groupId,
  });

  @override
  State<GroupChatScreen> createState() => _GroupChatScreenState();
}

class _GroupChatScreenState extends State<GroupChatScreen> {
  static const Color _bgDark = Color(0xFF0A0A0C);
  static const Color _cardDark = Color(0xFF141418);
  static const Color _gold = Color(0xFFD4AF37);

  final _service = GroupService();
  final _msgController = TextEditingController();
  final _scrollController = ScrollController();
  bool _isSending = false;

  @override
  void dispose() {
    _msgController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send(GroupModel group) async {
    final text = _msgController.text.trim();
    if (text.isEmpty || _isSending) return;

    setState(() => _isSending = true);
    _msgController.clear();
    try {
      await _service.sendMessage(group: group, text: text);
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 80,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تعذر الإرسال: $e', style: GoogleFonts.cairo()),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  Widget build(BuildContext context) {
    final currentUid = _service.currentUid ?? '';

    return Directionality(
      textDirection: TextDirection.rtl,
      child: StreamBuilder<GroupModel?>(
        stream: _service.watchGroup(widget.groupId),
        builder: (context, groupSnap) {
          final group = groupSnap.data;
          if (groupSnap.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              backgroundColor: _bgDark,
              body: Center(child: CircularProgressIndicator(color: _gold)),
            );
          }
          if (group == null) {
            return Scaffold(
              backgroundColor: _bgDark,
              appBar: AppBar(backgroundColor: _cardDark, foregroundColor: _gold),
              body: Center(
                child: Text(
                  'المجموعة غير متاحة',
                  style: GoogleFonts.cairo(color: Colors.white70),
                ),
              ),
            );
          }

          final canSend = group.canSendMessage(currentUid);

          return Scaffold(
            backgroundColor: _bgDark,
            appBar: AppBar(
              backgroundColor: _cardDark,
              foregroundColor: _gold,
              titleSpacing: 0,
              title: InkWell(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => GroupInfoScreen(groupId: group.id),
                    ),
                  );
                },
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 19,
                      backgroundColor: _gold.withOpacity(0.18),
                      child: Icon(
                        group.isCommunity ? Icons.hub : Icons.groups,
                        color: _gold,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            group.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.cairo(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            '${group.members.length} عضو • اضغط لمعلومات المجموعة',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.cairo(
                              color: Colors.white60,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            body: Column(
              children: [
                Expanded(
                  child: StreamBuilder<List<GroupMessageModel>>(
                    stream: _service.watchMessages(group.id),
                    builder: (context, msgSnap) {
                      if (msgSnap.connectionState == ConnectionState.waiting) {
                        return const Center(
                          child: CircularProgressIndicator(color: _gold),
                        );
                      }
                      final messages = msgSnap.data ?? const [];
                      if (messages.isEmpty) {
                        return Center(
                          child: Text(
                            'لا توجد رسائل بعد، ابدأ المحادثة الآن',
                            style: GoogleFonts.cairo(color: Colors.white54),
                          ),
                        );
                      }

                      return ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 14,
                        ),
                        itemCount: messages.length,
                        itemBuilder: (context, index) {
                          final msg = messages[index];
                          if (msg.type == 'system') {
                            return _buildSystemBubble(msg.text);
                          }
                          final isMe = msg.senderId == currentUid;
                          return _buildMessageBubble(msg, isMe);
                        },
                      );
                    },
                  ),
                ),
                _buildInputBar(group, canSend),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSystemBubble(String text) {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: _cardDark,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _gold.withOpacity(0.25)),
        ),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: GoogleFonts.cairo(color: _gold, fontSize: 12),
        ),
      ),
    );
  }

  Widget _buildMessageBubble(GroupMessageModel msg, bool isMe) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 300),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isMe ? _gold.withOpacity(0.22) : _cardDark,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(14),
            topRight: const Radius.circular(14),
            bottomLeft: Radius.circular(isMe ? 14 : 4),
            bottomRight: Radius.circular(isMe ? 4 : 14),
          ),
          border: Border.all(
            color: isMe ? _gold.withOpacity(0.5) : Colors.white.withOpacity(0.08),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isMe)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  msg.senderName,
                  style: GoogleFonts.cairo(
                    color: _gold,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            Text(
              msg.text,
              style: GoogleFonts.cairo(color: Colors.white, fontSize: 14),
            ),
            const SizedBox(height: 3),
            Align(
              alignment: Alignment.bottomLeft,
              child: Text(
                _formatTime(msg.createdAt),
                style: GoogleFonts.cairo(color: Colors.white54, fontSize: 10),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputBar(GroupModel group, bool canSend) {
    if (!canSend) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        color: _cardDark,
        child: Text(
          'المشرفون فقط يمكنهم إرسال الرسائل في هذه المجموعة',
          textAlign: TextAlign.center,
          style: GoogleFonts.cairo(color: Colors.white60, fontSize: 13),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 12),
      color: _cardDark,
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _msgController,
                style: GoogleFonts.cairo(color: Colors.white),
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(group),
                decoration: InputDecoration(
                  hintText: 'اكتب رسالة...',
                  hintStyle: GoogleFonts.cairo(color: Colors.white54),
                  filled: true,
                  fillColor: _bgDark,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            CircleAvatar(
              backgroundColor: _gold,
              child: IconButton(
                icon: const Icon(Icons.send, color: _bgDark, size: 20),
                onPressed: _isSending ? null : () => _send(group),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
