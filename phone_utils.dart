import 'package:country_picker/country_picker.dart';
import 'package:flutter/material.dart';

class PhoneUtils {
  PhoneUtils._();

  static const String defaultCountryCode = '+967';
  static const String defaultCountryFlag = '🇾🇪';

  /// توحيد رقم الجوال إلى الصيغة الدولية (E.164) لجميع دول العالم
  static String normalize(
    String rawPhone, {
    String countryCode = defaultCountryCode,
  }) {
    String cleaned = rawPhone.replaceAll(RegExp(r'[^\d+]'), '');
    if (cleaned.isEmpty) return '';

    if (cleaned.startsWith('00')) {
      cleaned = '+${cleaned.substring(2)}';
    } else if (!cleaned.startsWith('+')) {
      while (cleaned.startsWith('0')) {
        cleaned = cleaned.substring(1);
      }
      final cleanCode =
          countryCode.startsWith('+') ? countryCode : '+$countryCode';
      cleaned = '$cleanCode$cleaned';
    }
    return cleaned;
  }

  /// فتح قائمة جميع دول العالم مع الأعلام ومفاتيح الاتصال والبحث السريع
  static void openCountryPicker({
    required BuildContext context,
    required void Function(String dialCode, String flagEmoji) onSelected,
  }) {
    showCountryPicker(
      context: context,
      showPhoneCode: true,
      favorite: const ['YE', 'SA', 'OM', 'AE', 'KW', 'QA', 'BH', 'EG', 'JO'],
      countryListTheme: CountryListThemeData(
        backgroundColor: const Color(0xFF141820),
        bottomSheetHeight: MediaQuery.of(context).size.height * 0.75,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        textStyle: const TextStyle(color: Colors.white, fontSize: 15),
        searchTextStyle: const TextStyle(color: Colors.white, fontSize: 14),
        inputDecoration: InputDecoration(
          labelText: 'ابحث عن الدولة أو المفتاح...',
          labelStyle: const TextStyle(color: Colors.white70),
          prefixIcon: const Icon(Icons.search, color: Color(0xFFD4AF37)),
          filled: true,
          fillColor: const Color(0xFF0E1218),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.white12),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFD4AF37)),
          ),
        ),
      ),
      onSelect: (Country country) {
        onSelected('+${country.phoneCode}', country.flagEmoji);
      },
    );
  }
}
