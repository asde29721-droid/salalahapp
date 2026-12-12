import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/broadcast_item.dart';
import '../services/broadcast_service.dart';

class BroadcastEditorSheet extends StatefulWidget {
  final BroadcastItem? existing;

  const BroadcastEditorSheet({super.key, this.existing});

  static Future<void> show(
    BuildContext context, {
    BroadcastItem? existing,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF131A29),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext _) => BroadcastEditorSheet(existing: existing),
    );
  }

  @override
  State<BroadcastEditorSheet> createState() => _BroadcastEditorSheetState();
}

class _BroadcastEditorSheetState extends State<BroadcastEditorSheet> {
  static const Color _bgDark = Color(0xFF0A0E17);
  static const Color _gold = Color(0xFFD4AF37);
  static const Color _emerald = Color(0xFF10B981);

  final BroadcastService _service = BroadcastService.instance;
  late final TextEditingController _titleCtrl;
  late final TextEditingController _bodyCtrl;
  late BroadcastCategory _selectedCategory;
  late bool _isActive;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.existing?.title ?? '');
    _bodyCtrl = TextEditingController(text: widget.existing?.body ?? '');
    _selectedCategory = widget.existing?.category ?? BroadcastCategory.urgent;
    _isActive = widget.existing?.isActive ?? true;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final String title = _titleCtrl.text.trim();
    if (title.isEmpty) return;

    setState(() => _isSaving = true);
    try {
      final BroadcastItem? existing = widget.existing;
      if (existing == null) {
        await _service.createBroadcast(
          category: _selectedCategory,
          title: title,
          body: _bodyCtrl.text.trim(),
          isActive: _isActive,
        );
      } else {
        await _service.updateBroadcast(
          id: existing.id,
          category: _selectedCategory,
          title: title,
          body: _bodyCtrl.text.trim(),
          isActive: _isActive,
        );
      }
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تعذر الحفظ: $e', style: GoogleFonts.cairo()),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isNew = widget.existing == null;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                isNew ? 'نشر إعلان جديد' : 'تعديل الإعلان',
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
                children: BroadcastCategory.values.map((BroadcastCategory cat) {
                  final bool selected = cat == _selectedCategory;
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
                      setState(() => _selectedCategory = cat);
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _titleCtrl,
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
                controller: _bodyCtrl,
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
                value: _isActive,
                onChanged: (bool val) {
                  setState(() => _isActive = val);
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
                  onPressed: _isSaving ? null : _save,
                  child: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: _bgDark,
                          ),
                        )
                      : Text(
                          isNew ? 'نشر الآن' : 'حفظ التعديل',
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
  }
}
