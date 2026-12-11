import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../core/theme/salalah_theme.dart';
import '../../services/chat_service.dart';

class ChatRoomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String currentUid;
  final String receiverId;
  final String receiverEmail;
  final ChatService chatService;
  final bool isSearching;
  final bool isMuted;
  final bool isBlocked;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onCloseSearch;
  final VoidCallback onVideoCallTap;
  final VoidCallback onVoiceCallTap;
  final ValueChanged<String> onMenuAction;

  const ChatRoomAppBar({
    super.key,
    required this.currentUid,
    required this.receiverId,
    required this.receiverEmail,
    required this.chatService,
    required this.isSearching,
    required this.isMuted,
    required this.isBlocked,
    required this.searchController,
    required this.onSearchChanged,
    required this.onCloseSearch,
    required this.onVideoCallTap,
    required this.onVoiceCallTap,
    required this.onMenuAction,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  String _formatLastSeen(dynamic rawLastSeen) {
    if (rawLastSeen is Timestamp) {
      final dt = rawLastSeen.toDate();
      final hh = dt.hour.toString().padLeft(2, '0');
      final mm = dt.minute.toString().padLeft(2, '0');
      return 'آخر ظهور $hh:$mm';
    }
    return 'غير متصل';
  }

  Widget _buildLiveSubtitle() {
    return StreamBuilder<bool>(
      stream: chatService.typingStatusStream(
        currentUserId: currentUid,
        receiverId: receiverId,
      ),
      builder: (context, typingSnap) {
        if (typingSnap.data == true) {
          return const Text(
            'يكتب الآن...',
            style: TextStyle(
              fontSize: 11.5,
              color: SalalahTheme.waGreenBright,
              fontWeight: FontWeight.w600,
            ),
          );
        }
        return StreamBuilder<DocumentSnapshot>(
          stream: chatService.userStatusStream(receiverId),
          builder: (context, userSnap) {
            final raw = userSnap.data?.data();
            final data = raw is Map<String, dynamic> ? raw : null;
            if (data?['isOnline'] == true) {
              return const Text(
                'متصل الآن',
                style: TextStyle(
                  fontSize: 11.5,
                  color: SalalahTheme.waGreenBright,
                ),
              );
            }
            return Text(
              _formatLastSeen(data?['lastSeen']),
              style: const TextStyle(fontSize: 11.5, color: Colors.white60),
            );
          },
        );
      },
    );
  }

  Widget _shadedButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(11),
          child: Container(
            width: 34,
            height: 34,
            decoration: SalalahTheme.shadedRoundedDecoration(),
            child: Icon(icon, color: Colors.white, size: 18),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final initial =
        receiverEmail.isNotEmpty ? receiverEmail[0].toUpperCase() : '?';

    return AppBar(
      backgroundColor: SalalahTheme.surfaceDark,
      iconTheme: const IconThemeData(color: Colors.white),
      titleSpacing: 0,
      title: isSearching
          ? TextField(
              controller: searchController,
              autofocus: true,
              style: const TextStyle(color: Colors.white, fontSize: 15),
              decoration: const InputDecoration(
                hintText: 'بحث...',
                hintStyle: TextStyle(color: Colors.white54),
                border: InputBorder.none,
              ),
              onChanged: onSearchChanged,
            )
          : Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: SalalahTheme.waGreenDeep,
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
                        receiverEmail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      _buildLiveSubtitle(),
                    ],
                  ),
                ),
              ],
            ),
      actions: isSearching
          ? [
              IconButton(
                icon: const Icon(Icons.close, color: Colors.white70),
                onPressed: onCloseSearch,
              ),
            ]
          : [
              _shadedButton(
                icon: Icons.videocam_rounded,
                tooltip: 'مكالمة فيديو',
                onTap: onVideoCallTap,
              ),
              _shadedButton(
                icon: Icons.call_rounded,
                tooltip: 'مكالمة صوتية',
                onTap: onVoiceCallTap,
              ),
              PopupMenuButton<String>(
                color: SalalahTheme.surfaceDark,
                icon: const Icon(Icons.more_vert, color: Colors.white),
                onSelected: onMenuAction,
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'search',
                    child: Text(
                      'بحث',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'mute',
                    child: Text(
                      isMuted ? 'إلغاء كتم الإشعارات' : 'كتم الإشعارات',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'clear',
                    child: Text(
                      'مسح محتوى الدردشة',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'block',
                    child: Text(
                      isBlocked ? 'إلغاء الحظر' : 'حظر',
                      style: const TextStyle(color: Colors.redAccent),
                    ),
                  ),
                ],
              ),
            ],
    );
  }
}
