import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/broadcast_item.dart';
import '../services/broadcast_service.dart';

class BroadcastAdminScreen extends StatefulWidget {
  const BroadcastAdminScreen({super.key});

  @override
  State<BroadcastAdminScreen> createState() => _BroadcastAdminScreenState();
}

class _BroadcastAdminScreenState extends State<BroadcastAdminScreen> {
  static const Color _bgDark = Color(0xFF0A0E17);
  static const Color _cardDark = Color(0xFF131A29);
  static const Color _gold = Color(0xFFD4AF37);
  static const Color _emerald = Color(0xFF10B981);

  final BroadcastService _service = BroadcastService.instance;

  Future<void> _openEditor({BroadcastItem? existing}) async {
    final TextEditingController titleCtrl =
        TextEditingController(text: existing?.title ?? '');
    final TextEditingController bodyCtrl =
        TextEditingController(text: existing?.body ?? '');
    BroadcastCategory selectedCategory =
        existing?.category ?? BroadcastCategory.urgent;
    bool isActive = existing?.isActive ?? true;
    bool isSaving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _cardDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext sheetContext) {
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setSheetState) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: Padding(
                padding: EdgeInsets.only(
                  left: 16,
                  right: 16,
                  top: 20,
                  bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        existing == null ? 'نشر إعلان جديد' : 'تعديل الإعلان',
                        style: GoogleFonts.cairo(
                          color: _gold,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: BroadcastCategory.values
                            .map((BroadcastCategory cat) {
                          final bool selected = cat == selectedCategory;
                          return ChoiceChip(
                            label: Text(
                              cat.labelAr,
                              style: GoogleFonts.cairo(
                                color: selected ? Colors.white : Colors.white70,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            selected: selected,
                            selectedColor: cat.badgeColor,
                            backgroundColor: const Color(0xFF1D263B),
                            onSelected: (_) {
                              setSheetState(() => selectedCategory = cat);
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: titleCtrl,
                        style: GoogleFonts.cairo(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: 'عنوان الإعلان (يظهر في الشريط العلوي)',
                          labelStyle: GoogleFonts.cairo(color: Colors.white60),
                          filled: true,
                          fillColor: _bgDark,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: bodyCtrl,
                        maxLines: 3,
                        style: GoogleFonts.cairo(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: 'التفاصيل الإضافية (اختياري)',
                          labelStyle: GoogleFonts.cairo(color: Colors.white60),
                          filled: true,
                          fillColor: _bgDark,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        activeColor: _emerald,
                        title: Text(
                          'تفعيل العرض في الشريط العلوي',
                          style: GoogleFonts.cairo(
                            color: Colors.white,
                            fontSize: 13,
                          ),
                        ),
                        value: isActive,
                        onChanged: (bool val) {
                          setSheetState(() => isActive = val);
                        },
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _gold,
                            foregroundColor: _bgDark,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: isSaving
                              ? null
                              : () async {
                                  final String title = titleCtrl.text.trim();
                                  if (title.isEmpty) return;
                                  setSheetState(() => isSaving = true);
                                  try {
                                    if (existing == null) {
                                      await _service.createBroadcast(
                                        category: selectedCategory,
                                        title: title,
                                        body: bodyCtrl.text.trim(),
                                        isActive: isActive,
                                      );
                                    } else {
                                      await _service.updateBroadcast(
                                        id: existing.id,
                                        category: selectedCategory,
                                        title: title,
                                        body: bodyCtrl.text.trim(),
                                        isActive: isActive,
                                      );
                                    }
                                    if (sheetContext.mounted) {
                                      Navigator.of(sheetContext).pop();
                                    }
                                  } catch (e) {
                                    setSheetState(() => isSaving = false);
                                    if (mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'تعذر الحفظ: $e',
                                            style: GoogleFonts.cairo(),
                                          ),
                                        ),
                                      );
                                    }
                                  }
                                },
                          child: isSaving
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: _bgDark,
                                  ),
                                )
                              : Text(
                                  existing == null ? 'نشر الآن' : 'حفظ التعديل',
                                  style: GoogleFonts.cairo(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    titleCtrl.dispose();
    bodyCtrl.dispose();
  }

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
          onPressed: () => _openEditor(),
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
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _cardDark,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: item.isActive
                          ? item.category.badgeColor.withAlpha(110)
                          : Colors.white12,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: item.category.badgeColor,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              item.category.labelAr,
                              style: GoogleFonts.cairo(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Switch(
                            activeColor: _emerald,
                            value: item.isActive,
                            onChanged: (bool val) {
                              _service.toggleActive(
                                id: item.id,
                                isActive: val,
                              );
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.edit, color: _gold, size: 20),
                            onPressed: () => _openEditor(existing: item),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.redAccent,
                              size: 20,
                            ),
                            onPressed: () => _confirmDelete(item),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.title,
                        style: GoogleFonts.cairo(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (item.body.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 4),
                        Text(
                          item.body,
                          style: GoogleFonts.cairo(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
