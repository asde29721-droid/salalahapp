import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:salalahapp/models/accounting_models.dart';

class AuthResult {
  const AuthResult({
    required this.success,
    this.message,
    this.needsVerification = false,
    this.needsPhoneNumber = false,
  });

  final bool success;
  final String? message;
  final bool needsVerification;
  final bool needsPhoneNumber;
}

class UserAccessProfile {
  const UserAccessProfile({
    required this.uid,
    required this.displayName,
    required this.companyId,
    required this.companyName,
    required this.role,
  });

  final String uid;
  final String displayName;
  final String companyId;
  final String companyName;
  final UserRole role;
}

class AuthService {
  AuthService._internal();
  static final AuthService instance = AuthService._internal();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  /// توحيد رقم الجوال إلى الصيغة الدولية (E.164) لضمان دقة مزامنة جهات الاتصال
  static String normalizePhone(
    String rawPhone, {
    String countryCode = '+967',
  }) {
    String cleaned = rawPhone.replaceAll(RegExp(r'[^\d+]'), '');
    if (cleaned.isEmpty) return '';

    if (cleaned.startsWith('00')) {
      cleaned = '+${cleaned.substring(2)}';
    } else if (!cleaned.startsWith('+')) {
      while (cleaned.startsWith('0')) {
        cleaned = cleaned.substring(1);
      }
      final cleanCode = countryCode.startsWith('+') ? countryCode : '+$countryCode';
      cleaned = '$cleanCode$cleaned';
    }
    return cleaned;
  }

  Future<bool> _isPhoneTaken(String normalizedPhone, {String? excludeUid}) async {
    final query = await _firestore
        .collection('users')
        .where('phoneNormalized', isEqualTo: normalizedPhone)
        .limit(2)
        .get();
    for (final doc in query.docs) {
      if (excludeUid == null || doc.id != excludeUid) {
        return true;
      }
    }
    return false;
  }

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
              ? 'يرجى تأكيد حسابك من الرابط المرسل إلى بريدك الإلكتروني.'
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
    String countryCode = '+967',
  }) async {
    try {
      final String normalizedPhone =
          normalizePhone(phone, countryCode: countryCode);
      if (normalizedPhone.length < 9) {
        return AuthResult(
          success: false,
          message: isArabic
              ? 'يرجى إدخال رقم جوال صحيح.'
              : 'Please enter a valid phone number.',
        );
      }

      if (await _isPhoneTaken(normalizedPhone)) {
        return AuthResult(
          success: false,
          message: isArabic
              ? 'رقم الجوال مسجل مسبقاً بحساب آخر.'
              : 'This phone number is already registered.',
        );
      }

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
      await user.updateDisplayName(cleanName);

      await _firestore.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'name': cleanName,
        'email': email.trim(),
        'phone': normalizedPhone,
        'phoneNormalized': normalizedPhone,
        'role': 'owner',
        'companyId': user.uid,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await _firestore.collection('companies').doc(user.uid).set({
        'companyId': user.uid,
        'companyName':
            isArabic ? 'شركة $cleanName' : "$cleanName's Company",
        'ownerId': user.uid,
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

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

  Future<AuthResult> signInWithGoogle({required bool isArabic}) async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        return AuthResult(
          success: false,
          message: isArabic
              ? 'تم إلغاء تسجيل الدخول بحساب جوجل.'
              : 'Google sign-in was cancelled.',
        );
      }

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final UserCredential userCred =
          await _auth.signInWithCredential(credential);
      final User? user = userCred.user;
      if (user == null) {
        return AuthResult(
          success: false,
          message: isArabic
              ? 'تعذر تسجيل الدخول بحساب جوجل.'
              : 'Google sign-in failed.',
        );
      }

      final userRef = _firestore.collection('users').doc(user.uid);
      final userDoc = await userRef.get();
      final String cleanName = _resolveFallbackName(user);

      if (!userDoc.exists) {
        await userRef.set({
          'uid': user.uid,
          'name': cleanName,
          'email': (user.email ?? '').trim(),
          'phone': '',
          'phoneNormalized': '',
          'role': 'owner',
          'companyId': user.uid,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        await _firestore.collection('companies').doc(user.uid).set({
          'companyId': user.uid,
          'companyName':
              isArabic ? 'شركة $cleanName' : "$cleanName's Company",
          'ownerId': user.uid,
          'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        return const AuthResult(success: true, needsPhoneNumber: true);
      }

      final data = userDoc.data();
      final existingPhone =
          (data?['phoneNormalized'] as String?)?.trim() ?? '';
      return AuthResult(
        success: true,
        needsPhoneNumber: existingPhone.isEmpty,
      );
    } on FirebaseAuthException catch (e) {
      return AuthResult(
        success: false,
        message: _mapAuthError(e.code, isArabic),
      );
    } catch (e) {
      return AuthResult(
        success: false,
        message: isArabic
            ? 'تعذر الاتصال بحساب جوجل. تأكد من تفعيل Google في Firebase.'
            : 'Google sign-in error: $e',
      );
    }
  }

  Future<AuthResult> linkPhoneNumber({
    required String phone,
    required String countryCode,
    required bool isArabic,
  }) async {
    try {
      final User? user = _auth.currentUser;
      if (user == null) {
        return AuthResult(
          success: false,
          message: isArabic ? 'يرجى تسجيل الدخول أولاً.' : 'Please sign in first.',
        );
      }

      final String normalizedPhone =
          normalizePhone(phone, countryCode: countryCode);
      if (normalizedPhone.length < 9) {
        return AuthResult(
          success: false,
          message: isArabic
              ? 'يرجى إدخال رقم جوال صحيح.'
              : 'Please enter a valid phone number.',
        );
      }

      if (await _isPhoneTaken(normalizedPhone, excludeUid: user.uid)) {
        return AuthResult(
          success: false,
          message: isArabic
              ? 'رقم الجوال مسجل مسبقاً بحساب آخر.'
              : 'This phone number is already registered.',
        );
      }

      await _firestore.collection('users').doc(user.uid).set({
        'phone': normalizedPhone,
        'phoneNormalized': normalizedPhone,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      return const AuthResult(success: true);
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
            ? 'فشل إرسال الرابط، تحقق من البريد الإلكتروني المدخل.'
            : 'Failed to send reset link.',
      );
    }
  }

  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (_) {}
    await _auth.signOut();
  }

  Future<UserAccessProfile> fetchAccessProfile(User user) async {
    final String fallbackName = _resolveFallbackName(user);
    try {
      final doc = await _firestore.collection('users').doc(user.uid).get();
      final data = doc.data();

      final String name = (data?['name'] as String?)?.trim() ?? '';
      final String companyId = (data?['companyId'] as String?)?.trim() ?? '';
      final String resolvedCompanyId =
          companyId.isNotEmpty ? companyId : user.uid;
      final UserRole role = _parseRole(data?['role'] as String?);

      String companyName = 'صلالة للمحاسبة';
      final companyDoc =
          await _firestore.collection('companies').doc(resolvedCompanyId).get();
      final rawCompanyName =
          (companyDoc.data()?['companyName'] as String?)?.trim() ?? '';
      if (rawCompanyName.isNotEmpty) {
        companyName = rawCompanyName;
      }

      return UserAccessProfile(
        uid: user.uid,
        displayName: name.isNotEmpty ? name : fallbackName,
        companyId: resolvedCompanyId,
        companyName: companyName,
        role: role,
      );
    } catch (_) {
      return UserAccessProfile(
        uid: user.uid,
        displayName: fallbackName,
        companyId: user.uid,
        companyName: 'صلالة للمحاسبة',
        role: _defaultNonOwnerRole(),
      );
    }
  }

  String _resolveFallbackName(User user) {
    final String name = (user.displayName ?? '').trim();
    if (name.isNotEmpty) return name;
    final String email = (user.email ?? '').trim();
    if (email.contains('@')) return email.split('@').first;
    return 'مستخدم صلالة';
  }

  UserRole _defaultNonOwnerRole() {
    for (final r in UserRole.values) {
      if (r != UserRole.owner) return r;
    }
    return UserRole.owner;
  }

  UserRole _parseRole(String? rawRole) {
    final String normalized = (rawRole ?? '').trim().toLowerCase();
    for (final role in UserRole.values) {
      if (role.name.toLowerCase() == normalized) {
        return role;
      }
    }
    return _defaultNonOwnerRole();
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
