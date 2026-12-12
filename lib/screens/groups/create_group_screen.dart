import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/group_service.dart';

class CreateGroupScreen extends StatefulWidget {
  final bool isCommunity;

  const CreateGroupScreen({
    super.key,
    this.isCommunity = false,
  });

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  static const Color _bgDark = Color(0xFF0A0A0C);
  static const Color _cardDark = Color(0xFF141418);
  static const Color _gold = Color(0xFFD4AF37);

  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  final _groupService = GroupService();

  final Set<String> _selectedMemberIds = <String>{};
  bool _onlyAdminsCanSend = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _onlyAdminsCanSend = widget.isCommunity;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isCommunity
                ? 'يرجى إدخال اسم المجتمع'
                : 'يرجى إدخال اسم المجموعة',
            style: GoogleFonts.cairo(),
          ),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final groupId = await _groupService.createGroup(
        name: name,
        description: _descController.text.trim(),
        memberIds: _selectedMemberIds.toList(),
        onlyAdminsCanSend: _onlyAdminsCanSend,
        isCommunity: widget.isCommunity,
      );
      if (!mounted) return;
      Navigator.of(context).pop(groupId);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تعذر الإنشاء: $e', style: GoogleFonts.cairo()),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUid = FirebaseAuth.instance.currentUser?.uid;
    final title = widget.isCommunity ? 'إنشاء مجتمع جديد' : 'إنشاء مجموعة جديدة';

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bgDark,
        appBar: AppBar(
          backgroundColor: _cardDark,
          foregroundColor: _gold,
          title: Text(
            title,
            style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: _gold,
          foregroundColor: _bgDark,
          onPressed: _isSaving ? null : _submit,
          icon: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: _bgDark,
                  ),
                )
              : const Icon(Icons.check),
          label: Text(
            widget.isCommunity ? 'إنشاء المجتمع' : 'إنشاء المجموعة',
            style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
          children: [
            _buildInputField(
              controller: _nameController,
              label: widget.isCommunity ? 'اسم المجتمع' : 'اسم المجموعة',
              icon: widget.isCommunity ? Icons.hub : Icons.groups,
            ),
            const SizedBox(height: 12),
            _buildInputField(
              controller: _descController,
              label: 'الوصف (اختياري)',
              icon: Icons.description_outlined,
              maxLines: 2,
            ),
            const SizedBox(height: 12),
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
                  style: GoogleFonts.cairo(color: Colors.white, fontSize: 14),
                ),
                subtitle: Text(
                  'مناسب للقنوات والإعلانات الرسمية مثل مجتمعات واتساب',
                  style: GoogleFonts.cairo(color: Colors.white60, fontSize: 12),
                ),
                value: _onlyAdminsCanSend,
                onChanged: (val) => setState(() => _onlyAdminsCanSend = val),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'اختر الأعضاء (${_selectedMemberIds.length})',
              style: GoogleFonts.cairo(
                color: _gold,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 8),
            StreamBuilder<QuerySnapshot>(
              stream:
                  FirebaseFirestore.instance.collection('users').limit(100).snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                      child: CircularProgressIndicator(color: _gold),
                    ),
                  );
                }
                final docs = (snapshot.data?.docs ?? [])
                    .where((d) => d.id != currentUid)
                    .toList();
                if (docs.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'لا يوجد مستخدمون آخرون حالياً، يمكنك إنشاء المجموعة وإضافة الأعضاء لاحقاً.',
                      style: GoogleFonts.cairo(color: Colors.white60),
                    ),
                  );
                }

                return Column(
                  children: docs.map((doc) {
                    final raw = doc.data();
                    final data = raw is Map<String, dynamic>
                        ? raw
                        : <String, dynamic>{};
                    final name = (data['name'] ??
                            data['displayName'] ??
                            data['phone'] ??
                            'مستخدم')
                        .toString();
                    final subtitle =
                        (data['phone'] ?? data['email'] ?? '').toString();
                    final selected = _selectedMemberIds.contains(doc.id);

                    return Card(
                      color: _cardDark,
                      margin: const EdgeInsets.only(bottom: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: selected
                              ? _gold
                              : Colors.white.withOpacity(0.08),
                        ),
                      ),
                      child: CheckboxListTile(
                        activeColor: _gold,
                        checkColor: _bgDark,
                        value: selected,
                        onChanged: (val) {
                          setState(() {
                            if (val == true) {
                              _selectedMemberIds.add(doc.id);
                            } else {
                              _selectedMemberIds.remove(doc.id);
                            }
                          });
                        },
                        title: Text(
                          name,
                          style: GoogleFonts.cairo(color: Colors.white),
                        ),
                        subtitle: subtitle.isNotEmpty
                            ? Text(
                                subtitle,
                                style: GoogleFonts.cairo(
                                  color: Colors.white54,
                                  fontSize: 12,
                                ),
                              )
                            : null,
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: GoogleFonts.cairo(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.cairo(color: Colors.white70),
        prefixIcon: Icon(icon, color: _gold),
        filled: true,
        fillColor: _cardDark,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: _gold.withOpacity(0.3)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.12)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _gold),
        ),
      ),
    );
  }
}
