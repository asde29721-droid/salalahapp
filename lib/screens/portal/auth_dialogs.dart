import 'package:flutter/material.dart';
import 'package:salalahapp/core/phone_utils.dart';
import 'package:salalahapp/services/auth_service.dart';

class AuthDialogs {
  AuthDialogs._();

  static Future<void> showForgotPasswordDialog({
    required BuildContext context,
    required String initialEmail,
    required void Function(String msg, {bool isError}) onMessage,
  }) async {
    final resetEmailCtrl = TextEditingController(text: initialEmail.trim());
    await showDialog<void>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: const Color(0xFF141820),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: const Color(0xFFD4AF37).withOpacity(0.35),
            ),
          ),
          title: const Text(
            'استعادة كلمة المرور',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'أدخل بريدك الإلكتروني المسجل وسنرسل لك رابطاً لإعادة تعيين كلمة المرور.',
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: resetEmailCtrl,
                keyboardType: TextInputType.emailAddress,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'البريد الإلكتروني',
                  labelStyle: const TextStyle(color: Colors.white70),
                  prefixIcon: const Icon(
                    Icons.email_outlined,
                    color: Color(0xFFD4AF37),
                  ),
                  filled: true,
                  fillColor: const Color(0xFF0E1218),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text(
                'إلغاء',
                style: TextStyle(color: Colors.white60),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                final email = resetEmailCtrl.text.trim();
                if (email.isEmpty || !email.contains('@')) {
                  onMessage('يرجى إدخال بريد إلكتروني صحيح.', isError: true);
                  return;
                }
                Navigator.of(ctx).pop();
                final res = await AuthService.instance.sendPasswordReset(
                  email: email,
                  isArabic: true,
                );
                onMessage(
                  res.message ?? 'تم إرسال الرابط.',
                  isError: !res.success,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD4AF37),
                foregroundColor: const Color(0xFF0A0A0C),
              ),
              child: const Text(
                'إرسال الرابط',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
    resetEmailCtrl.dispose();
  }

  static Future<void> showMandatoryPhoneDialog({
    required BuildContext context,
    required void Function(String msg, {bool isError}) onMessage,
  }) async {
    final phoneInputCtrl = TextEditingController();
    String selectedCode = PhoneUtils.defaultCountryCode;
    String selectedFlag = PhoneUtils.defaultCountryFlag;
    bool saving = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            backgroundColor: const Color(0xFF141820),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: const Color(0xFFD4AF37).withOpacity(0.35),
              ),
            ),
            title: const Text(
              'إكمال الحساب — رقم الجوال',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'يرجى إدخال رقم جوالك لتفعيل مزامنة جهات الاتصال في صلالة شات.',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 14),
                InkWell(
                  onTap: () {
                    PhoneUtils.openCountryPicker(
                      context: ctx,
                      onSelected: (code, flag) {
                        setDialogState(() {
                          selectedCode = code;
                          selectedFlag = flag;
                        });
                      },
                    );
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0E1218),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: Row(
                      children: [
                        Text(selectedFlag, style: const TextStyle(fontSize: 22)),
                        const SizedBox(width: 10),
                        Text(
                          selectedCode,
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Spacer(),
                        const Text(
                          'تغيير الدولة',
                          style: TextStyle(
                            color: Color(0xFFD4AF37),
                            fontSize: 12.5,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.keyboard_arrow_down,
                          color: Color(0xFFD4AF37),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneInputCtrl,
                  keyboardType: TextInputType.phone,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'رقم الجوال',
                    labelStyle: const TextStyle(color: Colors.white70),
                    prefixIcon: const Icon(
                      Icons.phone_outlined,
                      color: Color(0xFFD4AF37),
                    ),
                    filled: true,
                    fillColor: const Color(0xFF0E1218),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              ElevatedButton(
                onPressed: saving
                    ? null
                    : () async {
                        setDialogState(() => saving = true);
                        final res = await AuthService.instance.linkPhoneNumber(
                          phone: phoneInputCtrl.text.trim(),
                          countryCode: selectedCode,
                          isArabic: true,
                        );
                        if (res.success) {
                          if (ctx.mounted) Navigator.of(ctx).pop();
                          onMessage('تم ربط رقم الجوال بنجاح.', isError: false);
                        } else {
                          setDialogState(() => saving = false);
                          onMessage(
                            res.message ?? 'تعذر حفظ رقم الجوال.',
                            isError: true,
                          );
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFD4AF37),
                  foregroundColor: const Color(0xFF0A0A0C),
                ),
                child: saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFF0A0A0C),
                        ),
                      )
                    : const Text(
                        'حفظ والمتابعة',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
    phoneInputCtrl.dispose();
  }
}
