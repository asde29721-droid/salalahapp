import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthResult {
  const AuthResult({
    required this.success,
    this.message,
    this.needsVerification = false,
  });

  final bool success;
  final String? message;
  final bool needsVerification;
}

class AuthService {
  AuthService._internal();
  static final AuthService instance = AuthService._internal();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<AuthResult> signIn({
    required String email,
    required String password,
    required bool isArabic,
  }) async {
    try {
      final UserCredential credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      final User? user = credential.user;
      if (user == null) {
        return AuthResult(
          success: false,
          message: isArabic ? 'تعذر إتمام تسجيل الدخول.' : 'Sign in failed.',
        );
      }

      if (!user.emailVerified) {
        await user.sendEmailVerification();
        return AuthResult(
          success: false,
          needsVerification: true,
          message: isArabic
              ? 'يرجى تأكيد حسابك من الرابط المرسل لبريدك الإلكتروني.'
              : 'Please verify your email via the link sent to your inbox.',
        );
      }

      return const AuthResult(success: true);
    } on FirebaseAuthException catch (e) {
      return AuthResult(
        success: false,
        message: _mapAuthError(e.code, isArabic),
      );
    } catch (e) {
      return AuthResult(success: false, message: e.toString());
    }
  }

  Future<AuthResult> signUp({
    required String name,
    required String phone,
    required String email,
    required String password,
    required bool isArabic,
  }) async {
    try {
      final UserCredential credential =
          await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      final User? user = credential.user;
      if (user == null) {
        return AuthResult(
          success: false,
          message: isArabic ? 'تعذر إنشاء الحساب.' : 'Account creation failed.',
        );
      }

      final String cleanName = name.trim();

      await _firestore.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'name': cleanName,
        'email': email.trim(),
        'phone': phone.trim(),
        'role': 'owner',
        'companyId': user.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });

      await _firestore.collection('companies').doc(user.uid).set({
        'companyId': user.uid,
        'companyName':
            isArabic ? 'شركة $cleanName' : "$cleanName's Company",
        'ownerId': user.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });

      await user.sendEmailVerification();

      return const AuthResult(success: true, needsVerification: true);
    } on FirebaseAuthException catch (e) {
      return AuthResult(
        success: false,
        message: _mapAuthError(e.code, isArabic),
      );
    } catch (e) {
      return AuthResult(success: false, message: e.toString());
    }
  }

  Future<AuthResult> sendPasswordReset({
    required String email,
    required bool isArabic,
  }) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return AuthResult(
        success: true,
        message: isArabic
            ? 'تم إرسال رابط إعادة تعيين كلمة المرور إلى بريدك الإلكتروني.'
            : 'Password reset link sent to your email.',
      );
    } on FirebaseAuthException catch (e) {
      return AuthResult(
        success: false,
        message: _mapAuthError(e.code, isArabic),
      );
    } catch (_) {
      return AuthResult(
        success: false,
        message: isArabic
            ? 'فشل إرسال الرابط، تحقق من البريد المدخل.'
            : 'Failed to send reset link.',
      );
    }
  }

  String _mapAuthError(String code, bool isArabic) {
    switch (code) {
      case 'user-not-found':
        return isArabic
            ? 'البريد الإلكتروني غير مسجل.'
            : 'No user found for this email.';
      case 'wrong-password':
      case 'invalid-credential':
        return isArabic
            ? 'بيانات الدخول غير صحيحة.'
            : 'Invalid email or password.';
      case 'email-already-in-use':
        return isArabic
            ? 'البريد الإلكتروني مستخدم بالفعل.'
            : 'Email is already in use.';
      case 'weak-password':
        return isArabic
            ? 'كلمة المرور ضعيفة جداً.'
            : 'The password provided is too weak.';
      case 'invalid-email':
        return isArabic
            ? 'صيغة البريد الإلكتروني غير صحيحة.'
            : 'Invalid email format.';
      default:
        return isArabic ? 'حدث خطأ في المصادقة.' : 'Authentication error.';
    }
  }
}
