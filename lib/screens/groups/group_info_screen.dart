import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/group_model.dart';
import '../../services/group_service.dart';

class GroupInfoScreen extends StatelessWidget {
  final String groupId;

  const GroupInfoScreen({
    super.key,
    required this.groupId,
  });

  static const Color _bgDark = Color(0xFF0A0A0C);
  static const Color _cardDark = Color(0xFF141418);
  static const Color _gold = Color(0xFFD4AF37);

  @override
  Widget build(BuildContext context) {
    final service = GroupService();
    final currentUid = service.currentUid ?? '';

    return Directionality(
      textDirection: TextDirection.rtl,
      child: StreamBuilder<GroupModel?>(
        stream: service.watchGroup(groupId),
        builder: (context, snapshot) {
          final group = snapshot.data;
          if (snapshot.connectionState == ConnectionState.waiting) {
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
                  'المجموعة غير موجودة',
                  style: GoogleFonts.cairo(color: Colors.white70),
                ),
              ),
            );
          }

          final isAdmin = group.isAdmin(currentUid);

          return Scaffold(
            backgroundColor: _bgDark,
            appBar: AppBar(
              backgroundColor: _cardDark,
              foregroundColor: _gold,
              title: Text(
                group.isCommunity ? 'معلومات المجتمع' : 'معلومات المجموعة',
                style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
              ),
            ),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: _cardDark,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _gold.withOpacity(0.3)),
                  ),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 38,
                        backgroundColor: _gold.withOpacity(0.18),
                        child: Icon(
                          group.isCommunity ? Icons.hub : Icons.groups,
                          size: 38,
                          color: _gold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        group.name,
                        style: GoogleFonts.cairo(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (group.description.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          group.description,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.cairo(
                            color: Colors.white70,
                            fontSize: 13,
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Text(
                        '${group.members.length} عضو',
                        style: GoogleFonts.cairo(color: _gold, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (isAdmin)
                  Container(
                    decoration: BoxDecoration(
                      color: _cardDark,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _gold.withOpacity(0.25)),
                    ),
                    child: SwitchListTile(
                      activeColor: _gold,
                      title: Text(
                        'المشرفون فقط يمكنهم الإرسال',
                        style: GoogleFonts.cairo(color: Colors.white),
                      ),
                      value: group.onlyAdminsCanSend,
                      onChanged: (val) =>
                          service.toggleOnlyAdminsCanSend(group.id, val),
                    ),
                  ),
                const SizedBox(height: 20),
                Text(
                  'الأعضاء (${group.members.length})',
                  style: GoogleFonts.cairo(
                    color: _gold,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 8),
                ...group.members.map((uid) {
                  return _MemberTile(
                    uid: uid,
                    group: group,
                    currentUid: currentUid,
                    service: service,
                  );
                }),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade900,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () async {
                    await service.leaveGroup(group.id);
                    if (context.mounted) {
                      Navigator.of(context).pop();
                      Navigator.of(context).pop();
                    }
                  },
                  icon: const Icon(Icons.exit_to_app),
                  label: Text(
                    group.isCommunity ? 'مغادرة المجتمع' : 'مغادرة المجموعة',
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _MemberTile extends StatelessWidget {
  final String uid;
  final GroupModel group;
  final String currentUid;
  final GroupService service;

  const _MemberTile({
    required this.uid,
    required this.group,
    required this.currentUid,
    required this.service,
  });

  @override
  Widget build(BuildContext context) {
    final role = group.roleOf(uid);
    final canManage =
        group.isAdmin(currentUid) && uid != currentUid && !group.isOwner(uid);

    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance.collection('users').doc(uid).get(),
      builder: (context, snap) {
        final raw = snap.data?.data();
        final data = raw is Map<String, dynamic> ? raw : <String, dynamic>{};
        final name = (data['name'] ??
                data['displayName'] ??
                data['phone'] ??
                (uid == currentUid ? 'أنت' : 'عضو'))
            .toString();

        final roleLabel = role == GroupRole.owner
            ? 'المؤسس'
            : (role == GroupRole.admin ? 'مشرف' : 'عضو');

        return Card(
          color: const Color(0xFF141418),
          margin: const EdgeInsets.only(bottom: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: const Color(0xFFD4AF37).withOpacity(0.18),
              child: const Icon(Icons.person, color: Color(0xFFD4AF37)),
            ),
            title: Text(
              uid == currentUid ? '$name (أنت)' : name,
              style: GoogleFonts.cairo(color: Colors.white),
            ),
            subtitle: Text(
              roleLabel,
              style: GoogleFonts.cairo(
                color: role == GroupRole.member
                    ? Colors.white54
                    : const Color(0xFFD4AF37),
                fontSize: 12,
              ),
            ),
            trailing: canManage
                ? PopupMenuButton<String>(
                    color: const Color(0xFF1E1E24),
                    iconColor: Colors.white70,
                    onSelected: (value) async {
                      if (value == 'toggle_admin') {
                        await service.setAdminRole(
                          group.id,
                          uid,
                          role != GroupRole.admin,
                        );
                      } else if (value == 'remove') {
                        await service.removeMember(group.id, uid);
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'toggle_admin',
                        child: Text(
                          role == GroupRole.admin
                              ? 'إزالة من الإشراف'
                              : 'ترقية إلى مشرف',
                          style: GoogleFonts.cairo(color: Colors.white),
                        ),
                      ),
                      PopupMenuItem(
                        value: 'remove',
                        child: Text(
                          'إزالة من المجموعة',
                          style: GoogleFonts.cairo(color: Colors.redAccent),
                        ),
                      ),
                    ],
                  )
                : null,
          ),
        );
      },
    );
  }
}
