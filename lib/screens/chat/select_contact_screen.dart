import 'package:flutter/material.dart';
import '../../core/theme/salalah_theme.dart';
import '../../services/contacts_sync_service.dart';
import '../groups/create_group_screen.dart';
import '../groups/group_chat_screen.dart';
import 'chat_room_screen.dart';

class SelectContactScreen extends StatefulWidget {
  const SelectContactScreen({super.key});

  @override
  State<SelectContactScreen> createState() => _SelectContactScreenState();
}

class _SelectContactScreenState extends State<SelectContactScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  List<SyncedContact> _contacts = const [];
  bool _isSyncing = false;
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _contacts = ContactsSyncService.instance.cachedContacts;
    _syncContacts();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _syncContacts() async {
    if (_isSyncing) return;
    setState(() => _isSyncing = true);
    try {
      final synced = await ContactsSyncService.instance.syncContacts();
      if (!mounted) return;
      setState(() => _contacts = synced);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تعذر مزامنة جهات الاتصال، تأكد من منح الإذن للتطبيق.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  Future<void> _openCreateGroup() async {
    final groupId = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const CreateGroupScreen()),
    );
    if (groupId != null && mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => GroupChatScreen(groupId: groupId)),
      );
    }
  }

  void _openChat(SyncedContact contact) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ChatRoomScreen(
          receiverId: contact.uid,
          receiverEmail: contact.displayName,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final q = _searchCtrl.text.trim().toLowerCase();
    final filtered = _contacts.where((c) {
      if (q.isEmpty) return true;
      return c.displayName.toLowerCase().contains(q) ||
          c.remoteName.toLowerCase().contains(q) ||
          c.phoneNormalized.toLowerCase().contains(q);
    }).toList();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: SalalahTheme.bgDark,
        appBar: AppBar(
          backgroundColor: SalalahTheme.surfaceDark,
          elevation: 2,
          iconTheme: const IconThemeData(color: Colors.white),
          title: _isSearching
              ? TextField(
                  controller: _searchCtrl,
                  autofocus: true,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                  decoration: const InputDecoration(
                    hintText: 'بحث بالاسم أو الرقم...',
                    hintStyle: TextStyle(color: Colors.white54),
                    border: InputBorder.none,
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'اختيار جهة اتصال',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      _isSyncing
                          ? 'جارٍ تحديث جهات الاتصال...'
                          : '${_contacts.length} جهة اتصال',
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
          actions: [
            IconButton(
              tooltip: _isSearching ? 'إغلاق البحث' : 'بحث',
              icon: Icon(
                _isSearching ? Icons.close : Icons.search,
                color: Colors.white,
              ),
              onPressed: () {
                setState(() {
                  if (_isSearching) {
                    _searchCtrl.clear();
                  }
                  _isSearching = !_isSearching;
                });
              },
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, color: Colors.white),
              color: SalalahTheme.surfaceDark,
              onSelected: (value) {
                if (value == 'refresh') _syncContacts();
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'refresh',
                  child: Text(
                    'تحديث',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          ],
        ),
        body: RefreshIndicator(
          color: SalalahTheme.waGreenBright,
          backgroundColor: SalalahTheme.surfaceDark,
          onRefresh: _syncContacts,
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 6),
            children: [
              ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 4,
                ),
                leading: const CircleAvatar(
                  radius: 22,
                  backgroundColor: SalalahTheme.waGreenBright,
                  child: Icon(Icons.group_add_rounded, color: Colors.black),
                ),
                title: const Text(
                  'مجموعة جديدة',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15.5,
                  ),
                ),
                onTap: _openCreateGroup,
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: Text(
                  'جهات اتصال على صلالة شات',
                  style: TextStyle(
                    color: Colors.white60,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (_isSyncing && filtered.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 60),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: SalalahTheme.waGreenBright,
                    ),
                  ),
                )
              else if (filtered.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 48,
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.contacts_outlined,
                        color: Colors.white38,
                        size: 52,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        q.isNotEmpty
                            ? 'لا توجد نتائج مطابقة للبحث'
                            : 'لا توجد جهات اتصال مسجلة في صلالة شات حالياً',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14.5,
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: _isSyncing ? null : _syncContacts,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: SalalahTheme.waGreenBright,
                          foregroundColor: Colors.black,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                        ),
                        icon: const Icon(Icons.sync_rounded),
                        label: const Text(
                          'مزامنة جهات الاتصال',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                )
              else
                ...filtered.map((contact) {
                  final title = contact.displayName;
                  final initial =
                      title.isNotEmpty ? title[0].toUpperCase() : '?';
                  return Column(
                    children: [
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 4,
                        ),
                        leading: CircleAvatar(
                          radius: 22,
                          backgroundColor: const Color(0xFF075E54),
                          child: Text(
                            initial,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 17,
                            ),
                          ),
                        ),
                        title: Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 15.5,
                          ),
                        ),
                        subtitle: Text(
                          contact.phoneNormalized.isNotEmpty
                              ? contact.phoneNormalized
                              : 'متاح على صلالة شات',
                          textDirection: TextDirection.ltr,
                          textAlign: TextAlign.right,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 13,
                          ),
                        ),
                        onTap: () => _openChat(contact),
                      ),
                      const Divider(
                        color: Colors.white10,
                        height: 1,
                        indent: 72,
                      ),
                    ],
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }
}
