import 'package:flutter/material.dart';
import '../../core/theme/salalah_theme.dart';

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
