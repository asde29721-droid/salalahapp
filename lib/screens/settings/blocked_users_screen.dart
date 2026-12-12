import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/privacy_settings_model.dart';
import '../../services/privacy_service.dart';

class BlockedUsersScreen extends StatelessWidget {
  const BlockedUsersScreen({super.key});

  static const Color _bgDark = Color(0xFF0A0A0C);
  static const Color _cardDark = Color(0xFF141418);
  static const Color _gold = Color(0xFFD4AF37);

  @override
  Widget build(BuildContext context) {
    final service = PrivacyService();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bgDark,
        appBar: AppBar(
          backgroundColor: _cardDark,
          foregroundColor: _gold,
          title: Text(
            'جهات الاتصال المحظورة',
            style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
          ),
        ),
        body: StreamBuilder<PrivacySettingsModel>(
          stream: service.watchMyPrivacy(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(color: _gold),
              );
            }

            final blockedIds = snapshot.data?.blockedUsers ?? const [];
            if (blockedIds.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        size: 56,
                        color: _gold.withOpacity(0.55),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'لا توجد جهات اتصال محظورة',
                        style: GoogleFonts.cairo(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'أي مستخدم تقوم بحظره سيظهر هنا مع إمكانية فك الحظر في أي وقت.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.cairo(
                          color: Colors.white60,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(14),
              itemCount: blockedIds.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final uid = blockedIds[index];
                return FutureBuilder<DocumentSnapshot>(
                  future: FirebaseFirestore.instance
                      .collection('users')
                      .doc(uid)
                      .get(),
                  builder: (context, userSnap) {
                    final raw = userSnap.data?.data();
                    final data = raw is Map<String, dynamic>
                        ? raw
                        : <String, dynamic>{};
                    final name = (data['name'] ??
                            data['displayName'] ??
                            data['phone'] ??
                            data['email'] ??
                            'مستخدم محظور')
                        .toString();

                    return Card(
                      color: _cardDark,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(color: _gold.withOpacity(0.2)),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.red.withOpacity(0.18),
                          child: const Icon(
                            Icons.block,
                            color: Colors.redAccent,
                          ),
                        ),
                        title: Text(
                          name,
                          style: GoogleFonts.cairo(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        trailing: TextButton(
                          onPressed: () async {
                            await service.unblockUser(uid);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'تم فك الحظر عن $name',
                                    style: GoogleFonts.cairo(),
                                  ),
                                ),
                              );
                            }
                          },
                          child: Text(
                            'فك الحظر',
                            style: GoogleFonts.cairo(
                              color: _gold,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }
}
