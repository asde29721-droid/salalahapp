import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/broadcast_item.dart';
import '../services/broadcast_service.dart';
import '../widgets/broadcast_admin_card.dart';
import '../widgets/broadcast_editor_sheet.dart';

class BroadcastAdminScreen extends StatefulWidget {
  const BroadcastAdminScreen({super.key});

  @override
  State<BroadcastAdminScreen> createState() => _BroadcastAdminScreenState();
}

class _BroadcastAdminScreenState extends State<BroadcastAdminScreen> {
  static const Color _bgDark = Color(0xFF0A0E17);
  static const Color _cardDark = Color(0xFF131A29);
  static const Color _gold = Color(0xFFD4AF37);

  final BroadcastService _service = BroadcastService.instance;

  Future<void> _confirmDelete(BroadcastItem item) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            backgroundColor: _cardDark,
            title: Text(
              'حذف الإعلان',
              style: GoogleFonts.cairo(
                color: _gold,
                fontWeight: FontWeight.bold,
              ),
            ),
            content: Text(
              'هل أنت متأكد من حذف هذا الإعلان نهائياً؟',
              style: GoogleFonts.cairo(color: Colors.white70),
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text('إلغاء', style: GoogleFonts.cairo()),
              ),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: Text(
                  'حذف',
                  style: GoogleFonts.cairo(color: Colors.redAccent),
                ),
              ),
            ],
          ),
        );
      },
    );

    if (confirmed == true) {
      await _service.deleteBroadcast(item.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_service.isAuthorizedPublisher()) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: _bgDark,
          appBar: AppBar(
            backgroundColor: _cardDark,
            title: Text(
              'إدارة شريط الإعلانات',
              style: GoogleFonts.cairo(color: _gold),
            ),
          ),
          body: Center(
            child: Text(
              'هذه اللوحة مخصصة للأرقام المعتمدة فقط.',
              style: GoogleFonts.cairo(color: Colors.white70, fontSize: 14),
            ),
          ),
        ),
      );
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bgDark,
        appBar: AppBar(
          backgroundColor: _cardDark,
          elevation: 0,
          title: Text(
            'لوحة شريط الإعلانات والتنبيهات',
            style: GoogleFonts.cairo(
              color: _gold,
              fontWeight: FontWeight.bold,
              fontSize: 17,
            ),
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: _gold,
          foregroundColor: _bgDark,
          onPressed: () => BroadcastEditorSheet.show(context),
          icon: const Icon(Icons.add),
          label: Text(
            'إعلان جديد',
            style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
          ),
        ),
        body: StreamBuilder<BroadcastList>(
          stream: _service.watchAllBroadcastsForAdmin(),
          builder: (
            BuildContext context,
            AsyncSnapshot<BroadcastList> snapshot,
          ) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: _gold),
              );
            }

            final BroadcastList items =
                snapshot.data ?? const <BroadcastItem>[];

            if (items.isEmpty) {
              return Center(
                child: Text(
                  'لا توجد إعلانات حالياً، اضغط "إعلان جديد" للنشر.',
                  style: GoogleFonts.cairo(color: Colors.white60, fontSize: 13),
                ),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 84),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (BuildContext context, int index) {
                final BroadcastItem item = items[index];
                return BroadcastAdminCard(
                  item: item,
                  onToggleActive: (bool val) {
                    _service.toggleActive(id: item.id, isActive: val);
                  },
                  onEdit: () => BroadcastEditorSheet.show(
                    context,
                    existing: item,
                  ),
                  onDelete: () => _confirmDelete(item),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
