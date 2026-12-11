import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../core/theme/salalah_theme.dart';

class ForwardTargetUser {
  final String uid;
  final String name;
  final String email;

  const ForwardTargetUser({
    required this.uid,
    required this.name,
    required this.email,
  });
}

Future<ForwardTargetUser?> showForwardTargetDialog({
  required BuildContext context,
  required String currentUserId,
  String? excludeUserId,
  int messagesCount = 1,
}) async {
  String searchQuery = '';

  return showDialog<ForwardTargetUser>(
    context: context,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (innerCtx, setLocalState) {
          final titleText = messagesCount > 1
              ? 'إعادة توجيه ($messagesCount رسائل)'
              : 'إعادة توجيه الرسالة إلى';

          return Directionality(
            textDirection: TextDirection.rtl,
            child: AlertDialog(
              backgroundColor: SalalahTheme.surfaceDark,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: SalalahTheme.gold.withOpacity(0.45)),
              ),
              title: Text(
                titleText,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: SizedBox(
                width: double.maxFinite,
                height: 340,
                child: Column(
                  children: [
                    TextField(
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                      decoration: InputDecoration(
                        hintText: 'ابحث عن مستخدم...',
                        hintStyle: const TextStyle(color: Colors.white54),
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: SalalahTheme.gold,
                        ),
                        filled: true,
                        fillColor: SalalahTheme.bgDark,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onChanged: (val) =>
                          setLocalState(() => searchQuery = val.trim().toLowerCase()),
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('users')
                            .snapshots(),
                        builder: (snapCtx, snap) {
                          if (snap.connectionState == ConnectionState.waiting) {
                            return const Center(
                              child: CircularProgressIndicator(
                                color: SalalahTheme.gold,
                              ),
                            );
                          }
                          final docs = snap.data?.docs ?? const [];
                          final targets = docs
                              .where((d) =>
                                  d.id != currentUserId && d.id != excludeUserId)
                              .map((d) {
                            final data =
                                d.data() as Map<String, dynamic>? ?? const {};
                            final email = (data['email'] as String?) ?? '';
                            final rawName = (data['name'] as String?) ??
                                (data['displayName'] as String?) ??
                                '';
                            final name = rawName.trim().isNotEmpty
                                ? rawName.trim()
                                : (email.isNotEmpty
                                    ? email.split('@').first
                                    : d.id);
                            return ForwardTargetUser(
                              uid: d.id,
                              name: name,
                              email: email,
                            );
                          })
                              .where((u) {
                            if (searchQuery.isEmpty) return true;
                            return u.name.toLowerCase().contains(searchQuery) ||
                                u.email.toLowerCase().contains(searchQuery);
                          }).toList();

                          if (targets.isEmpty) {
                            return const Center(
                              child: Text(
                                'لا توجد محادثات متاحة للتوجيه',
                                style: TextStyle(color: Colors.white60),
                              ),
                            );
                          }

                          return ListView.separated(
                            itemCount: targets.length,
                            separatorBuilder: (_, __) => const Divider(
                              color: Colors.white12,
                              height: 1,
                            ),
                            itemBuilder: (_, idx) {
                              final user = targets[idx];
                              return ListTile(
                                leading: CircleAvatar(
                                  backgroundColor:
                                      SalalahTheme.gold.withOpacity(0.18),
                                  child: Text(
                                    user.name.isNotEmpty
                                        ? user.name.characters.first
                                        : '؟',
                                    style: const TextStyle(
                                      color: SalalahTheme.gold,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                title: Text(
                                  user.name,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: user.email.isNotEmpty
                                    ? Text(
                                        user.email,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white54,
                                          fontSize: 12,
                                        ),
                                      )
                                    : null,
                                trailing: const Icon(
                                  Icons.send_rounded,
                                  color: SalalahTheme.gold,
                                  size: 20,
                                ),
                                onTap: () => Navigator.pop(innerCtx, user),
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(innerCtx),
                  child:
                      const Text('إلغاء', style: TextStyle(color: Colors.white70)),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

Future<String?> showEditMessageDialog({
  required BuildContext context,
  required String initialText,
}) async {
  final editCtrl = TextEditingController(text: initialText);
  final result = await showDialog<String>(
    context: context,
    builder: (ctx) => Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        backgroundColor: SalalahTheme.surfaceDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: SalalahTheme.gold.withOpacity(0.4)),
        ),
        title: const Text(
          'تعديل الرسالة',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: TextField(
          controller: editCtrl,
          autofocus: true,
          maxLines: 4,
          minLines: 1,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'اكتب النص الجديد...',
            hintStyle: const TextStyle(color: Colors.white54),
            filled: true,
            fillColor: SalalahTheme.bgDark,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء', style: TextStyle(color: Colors.white70)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: SalalahTheme.waGreenBright,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, editCtrl.text.trim()),
            child: const Text('حفظ التعديل'),
          ),
        ],
      ),
    ),
  );
  editCtrl.dispose();
  return result;
}

Future<bool> showClearChatConfirmDialog(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        backgroundColor: SalalahTheme.surfaceDark,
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
  return ok == true;
}

void showChatSubOptionsSheet({
  required BuildContext context,
  required List<ListTile> items,
}) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: SalalahTheme.surfaceDark,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
    ),
    builder: (ctx) => Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: items),
      ),
    ),
  );
}
