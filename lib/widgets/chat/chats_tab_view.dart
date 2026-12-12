import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../core/theme/salalah_theme.dart';
import '../../models/group_model.dart';
import '../../screens/chat/chat_room_screen.dart';
import '../../screens/groups/create_group_screen.dart';
import '../../screens/groups/group_chat_screen.dart';
import '../../screens/groups/groups_hub_screen.dart';
import '../../services/contacts_sync_service.dart';
import '../../services/group_service.dart';

class ChatsTabView extends StatelessWidget {
  static const List<String> _filters = [
    'الكل',
    'غير مقروءة',
    'المفضلة',
    'المجموعات',
  ];

  final String activeUserId;
  final TextEditingController searchController;
  final int selectedFilter;
  final ValueChanged<int> onFilterChanged;
  final VoidCallback onSearchChanged;

  const ChatsTabView({
    super.key,
    required this.activeUserId,
    required this.searchController,
    required this.selectedFilter,
    required this.onFilterChanged,
    required this.onSearchChanged,
  });

  @override
  Widget build(BuildContext context) {
    final q = searchController.text.trim().toLowerCase();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
          child: Column(
            children: [
              TextField(
                controller: searchController,
                onChanged: (_) => onSearchChanged(),
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'بحث...',
                  hintStyle: const TextStyle(
                    color: Colors.white54,
                    fontSize: 14,
                  ),
                  prefixIcon: const Icon(Icons.search, color: Colors.white54),
                  filled: true,
                  fillColor: SalalahTheme.surfaceDark,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 32,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _filters.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, i) {
                    final active = selectedFilter == i;
                    return InkWell(
                      onTap: () => onFilterChanged(i),
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: active
                              ? SalalahTheme.waGreenBright.withOpacity(0.22)
                              : SalalahTheme.surfaceDark,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: active
                                ? SalalahTheme.waGreenBright
                                : Colors.white12,
                          ),
                        ),
                        child: Text(
                          _filters[i],
                          style: TextStyle(
                            color: active
                                ? SalalahTheme.waGreenBright
                                : Colors.white70,
                            fontSize: 12.5,
                            fontWeight:
                                active ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        if (q.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
            child: Material(
              color: SalalahTheme.surfaceDark,
              borderRadius: BorderRadius.circular(14),
              child: ListTile(
                dense: true,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: const Color(0xFFD4AF37).withOpacity(0.35),
                  ),
                ),
                leading: CircleAvatar(
                  radius: 18,
                  backgroundColor: const Color(0xFFD4AF37).withOpacity(0.18),
                  child: const Icon(
                    Icons.hub,
                    color: Color(0xFFD4AF37),
                    size: 20,
                  ),
                ),
                title: const Text(
                  'المجموعات والمجتمعات',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                subtitle: const Text(
                  'إدارة المجموعات والقنوات الرسمية',
                  style: TextStyle(color: Colors.white60, fontSize: 12),
                ),
                trailing: const Icon(
                  Icons.arrow_forward_ios,
                  color: Color(0xFFD4AF37),
                  size: 15,
                ),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const GroupsHubScreen(),
                  ),
                ),
              ),
            ),
          ),
        Expanded(
          child: selectedFilter == 3
              ? _buildGroupsList(context, q)
              : _buildUsersList(context, q),
        ),
      ],
    );
  }

  Widget _buildGroupsList(BuildContext context, String q) {
    final groupService = GroupService();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFD4AF37),
                    side: const BorderSide(color: Color(0xFFD4AF37)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () async {
                    final groupId = await Navigator.push<String>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const CreateGroupScreen(),
                      ),
                    );
                    if (groupId != null && context.mounted) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => GroupChatScreen(groupId: groupId),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.group_add, size: 18),
                  label: const Text('مجموعة جديدة'),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<List<GroupModel>>(
            stream: groupService.watchMyGroups(onlyCommunities: false),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(
                    color: SalalahTheme.waGreenBright,
                  ),
                );
              }
              final allGroups = snapshot.data ?? const [];
              final groups = allGroups.where((g) {
                return q.isEmpty ||
                    g.name.toLowerCase().contains(q) ||
                    g.description.toLowerCase().contains(q);
              }).toList();

              if (groups.isEmpty) {
                return const Center(
                  child: Text(
                    'لا توجد مجموعات حالياً',
                    style: TextStyle(color: Colors.white54),
                  ),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: 4),
                itemCount: groups.length,
                separatorBuilder: (_, __) => const Divider(
                  color: Colors.white10,
                  height: 1,
                  indent: 72,
                ),
                itemBuilder: (context, index) {
                  final group = groups[index];
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    leading: CircleAvatar(
                      radius: 24,
                      backgroundColor: const Color(0xFFD4AF37).withOpacity(0.2),
                      child: const Icon(
                        Icons.groups,
                        color: Color(0xFFD4AF37),
                      ),
                    ),
                    title: Text(
                      group.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        fontSize: 15.5,
                      ),
                    ),
                    subtitle: Text(
                      group.lastMessage.isNotEmpty
                          ? '${group.lastMessageSender}: ${group.lastMessage}'
                          : '${group.members.length} عضو',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 13,
                      ),
                    ),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => GroupChatScreen(groupId: group.id),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildUsersList(BuildContext context, String q) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('users').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(
              color: SalalahTheme.waGreenBright,
            ),
          );
        }
        if (snapshot.hasError) {
          return const Center(
            child: Text(
              'تعذر تحميل الدردشات حالياً',
              style: TextStyle(color: Colors.white60),
            ),
          );
        }

        final docs = snapshot.data?.docs ?? const [];
        final users = docs.where((doc) {
          if (doc.id == activeUserId) return false;
          final data = doc.data() as Map<String, dynamic>?;
          final remoteName = (data?['name'] as String?)?.trim() ?? '';
          final email = (data?['email'] as String?)?.trim() ?? '';
          final phone = (data?['phoneNormalized'] as String?)?.trim() ?? '';
          final localOrRemoteName =
              ContactsSyncService.instance.resolveDisplayName(
            uid: doc.id,
            fallbackName: remoteName,
          );
          return q.isEmpty ||
              localOrRemoteName.toLowerCase().contains(q) ||
              remoteName.toLowerCase().contains(q) ||
              email.toLowerCase().contains(q) ||
              phone.toLowerCase().contains(q);
        }).toList();

        if (users.isEmpty) {
          return const Center(
            child: Text(
              'لا توجد دردشات مطابقة حالياً',
              style: TextStyle(color: Colors.white54),
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: 4),
          itemCount: users.length,
          separatorBuilder: (_, __) => const Divider(
            color: Colors.white10,
            height: 1,
            indent: 72,
          ),
          itemBuilder: (context, index) {
            final userDoc = users[index];
            final data = userDoc.data() as Map<String, dynamic>?;
            final remoteName = (data?['name'] as String?)?.trim() ?? '';
            final email = (data?['email'] as String?)?.trim() ?? '';
            final phone = (data?['phoneNormalized'] as String?)?.trim() ?? '';
            final fallbackTitle = remoteName.isNotEmpty
                ? remoteName
                : (email.isNotEmpty ? email : 'مستخدم صلالة');
            final title = ContactsSyncService.instance.resolveDisplayName(
              uid: userDoc.id,
              fallbackName: fallbackTitle,
            );
            final initial = title.isNotEmpty ? title[0].toUpperCase() : '?';

            return ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 4,
              ),
              leading: CircleAvatar(
                radius: 24,
                backgroundColor: const Color(0xFF075E54),
                child: Text(
                  initial,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
              title: Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  fontSize: 15.5,
                ),
              ),
              subtitle: Text(
                phone.isNotEmpty
                    ? phone
                    : (email.isNotEmpty ? email : 'اضغط لبدء الدردشة'),
                textDirection: phone.isNotEmpty ? TextDirection.ltr : null,
                textAlign: TextAlign.right,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white54,
                  fontSize: 13,
                ),
              ),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ChatRoomScreen(
                    receiverId: userDoc.id,
                    receiverEmail: title,
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
