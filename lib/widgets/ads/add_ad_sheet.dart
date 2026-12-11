import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../models/ad_model.dart';

class AddAdSheet extends StatefulWidget {
  const AddAdSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF141820),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => const AddAdSheet(),
    );
  }

  @override
  State<AddAdSheet> createState() => _AddAdSheetState();
}

class _AddAdSheetState extends State<AddAdSheet> {
  static const Color _bgDark = Color(0xFF0A0A0C);
  static const Color _cardDark = Color(0xFF141820);
  static const Color _gold = Color(0xFFD4AF37);

  final _titleCtrl = TextEditingController();
  final _subCtrl = TextEditingController();
  final _locCtrl = TextEditingController(text: 'المكلا - حضرموت');
  final _phoneCtrl = TextEditingController(text: '+601169121455');
  String _category = 'services';
  bool _featured = true;
  bool _saving = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _subCtrl.dispose();
    _locCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveAd() async {
    if (_titleCtrl.text.trim().isEmpty || _saving) return;
    setState(() => _saving = true);
    try {
      final cleanWa = _phoneCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
      await FirebaseFirestore.instance.collection('salalah_ads').add({
        'title': _titleCtrl.text.trim(),
        'subtitle': _subCtrl.text.trim(),
        'location': _locCtrl.text.trim(),
        'category': _category,
        'phone': _phoneCtrl.text.trim(),
        'whatsapp':
            cleanWa.isEmpty ? SalalahAdsCatalog.ownerWhatsapp : cleanWa,
        'views': 1,
        'featured': _featured,
        'active': true,
        'createdBy': FirebaseAuth.instance.currentUser?.uid ?? '',
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  InputDecoration _decoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.white70, fontSize: 13),
      filled: true,
      fillColor: _bgDark,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.white12),
      ),
    );
  }

  Widget _field(TextEditingController ctrl, String label) {
    return TextField(
      controller: ctrl,
      style: const TextStyle(color: Colors.white),
      decoration: _decoration(label),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: EdgeInsets.only(
          left: 18,
          right: 18,
          top: 18,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'إضافة إعلان تجاري جديد',
                style: TextStyle(
                  color: _gold,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 14),
              _field(_titleCtrl, 'اسم الشركة أو الإعلان'),
              const SizedBox(height: 10),
              _field(_subCtrl, 'وصف مختصر للعرض أو الخدمة'),
              const SizedBox(height: 10),
              _field(_locCtrl, 'المدينة / الموقع'),
              const SizedBox(height: 10),
              _field(_phoneCtrl, 'رقم الهاتف / واتساب'),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: _category,
                dropdownColor: _cardDark,
                style: const TextStyle(color: Colors.white),
                decoration: _decoration('التصنيف'),
                items: SalalahAdsCatalog.categories
                    .map(
                      (c) => DropdownMenuItem(value: c.id, child: Text(c.label)),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _category = v);
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeColor: _gold,
                title: const Text(
                  'عرض في شريط الإعلانات المميزة',
                  style: TextStyle(color: Colors.white, fontSize: 13.5),
                ),
                value: _featured,
                onChanged: (v) => setState(() => _featured = v),
              ),
              const SizedBox(height: 10),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _gold,
                  foregroundColor: _bgDark,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _saving ? null : _saveAd,
                child: Text(
                  _saving ? 'جاري النشر...' : 'نشر الإعلان فوراً',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
