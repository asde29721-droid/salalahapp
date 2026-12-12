import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/group_model.dart';
import '../../services/group_service.dart';
import 'create_group_screen.dart';
import 'group_chat_screen.dart';

class GroupsHubScreen extends StatefulWidget {
  const GroupsHubScreen({super.key});

  @override
  State<GroupsHubScreen> createState() => _GroupsHubScreenState();
}

class _GroupsHubScreenState extends State<GroupsHubScreen>
    with SingleTickerProviderStateMixin {
  static const Color _bgDark = Color(0xFF0A0A0C);
  static const Color _cardDark = Color(0xFF141418);
  static const Color _gold = Color(0xFFD4AF37);

  late final TabController _tabController;
  final _service = GroupService();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _openCreate({required bool isCommunity}) async {
    final createdId = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => CreateGroupScreen(isCommunity: isCommunity),
      ),
    );
    if (createdId != null && mounted) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => GroupChatScreen(groupId: createdId),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCommunityTab = _tabController.index == 1;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bgDark,
        appBar: AppBar(
          backgroundColor: _cardDark,
          foregroundColor: _gold,
          title: Text(
            'المجموعات والمجتمعات',
            style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
          ),
          bottom: TabBar(
            controller: _tabController,
            indicatorColor: _gold,
            labelColor: _gold,
            unselectedLabelColor: Colors.white60,
            labelStyle: GoogleFonts.cairo(fontWeight: FontWeight.bold),
            tabs: const [
              Tab(icon: Icon(Icons.groups), text: 'المجموعات'),
              Tab(icon: Icon(Icons.hub), text: 'المجتمعات'),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: _gold,
          foregroundColor: _bgDark,
          onPressed: () => _openCreate(isCommunity: isCommunityTab),
          icon: Icon(isCommunityTab ? Icons.hub : Icons.group_add),
          label: Text(
            isCommunityTab ? 'مجتمع جديد' : 'مجموعة جديدة',
            style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildList(onlyCommunities: false),
            _buildList(onlyCommunities: true),
          ],
        ),
      ),
    );
  }

  Widget _buildList({required bool onlyCommunities}) {
    return StreamBuilder<List<GroupModel>>(
      stream: _service.watchMyGroups(onlyCommunities: onlyCommunities),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: _gold));
        }
        final items = snapshot.data ?? const [];
        if (items.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    onlyCommunities ? Icons.hub_outlined : Icons.groups_outlined,
                    size: 56,
                    color: _gold.withOpacity(0.5),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    onlyCommunities
                        ? 'لا توجد مجتمعات بعد'
                        : 'لا توجد مجموعات بعد',
                    style: GoogleFonts.cairo(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'اضغط على الزر بالأسفل لإنشاء أول ${onlyCommunities ? 'مجتمع' : 'مجموعة'}',
                    style: GoogleFonts.cairo(color: Colors.white60, fontSize: 13),
                  ),
                ],
              ),
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final group = items[index];
            return Card(
              color: _cardDark,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: _gold.withOpacity(0.2)),
              ),
              child: ListTile(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => GroupChatScreen(groupId: group.id),
                    ),
                  );
                },
                leading: CircleAvatar(
                  backgroundColor: _gold.withOpacity(0.18),
                  child: Icon(
                    group.isCommunity ? Icons.hub : Icons.groups,
                    color: _gold,
                  ),
                ),
                title: Text(
                  group.name,
                  style: GoogleFonts.cairo(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: Text(
                  group.lastMessage.isNotEmpty
                      ? '${group.lastMessageSender}: ${group.lastMessage}'
                      : '${group.members.length} عضو',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.cairo(color: Colors.white60, fontSize: 12),
                ),
                trailing: const Icon(
                  Icons.arrow_forward_ios,
                  color: _gold,
                  size: 16,
                ),
              ),
            );
          },
        );
      },
    );
  }
}
