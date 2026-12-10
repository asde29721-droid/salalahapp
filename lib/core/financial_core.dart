import 'dart:convert';
import 'dart:typed_data';

/// أدوات الدقة المالية والتحقق الصارم وفق المعايير المحاسبية الدولية
class FinancialMath {
  static const double balanceTolerance = 0.0001;
  static const double trialBalanceTolerance = 0.01;

  /// تقريب المبالغ المالية إلى منزلتين عشريتين ومنع القيمة (-0.0)
  static double roundMoney(double value) {
    if (!value.isFinite) return 0.0;
    final rounded = (value * 100.0).roundToDouble() / 100.0;
    return rounded == 0.0 ? 0.0 : rounded;
  }

  /// تقريب أسعار الصرف إلى 6 منازل عشرية للحفاظ على دقة التحويل (IAS 21)
  static double roundRate(double value) {
    if (!value.isFinite) return 0.0;
    final rounded = (value * 1000000.0).roundToDouble() / 1000000.0;
    return rounded == 0.0 ? 0.0 : rounded;
  }

  /// تقريب كميات المخزون إلى 4 منازل عشرية (IAS 2)
  static double roundQuantity(double value) {
    if (!value.isFinite) return 0.0;
    final rounded = (value * 10000.0).roundToDouble() / 10000.0;
    return rounded == 0.0 ? 0.0 : rounded;
  }

  static bool isFinitePositive(double value) => value.isFinite && value > 0.0;

  static bool isFiniteNonNegative(double value) =>
      value.isFinite && value >= 0.0;

  static bool isZero(double value) => value.isFinite && value.abs() < 0.00001;

  static bool isBalanced(
    double debit,
    double credit, {
    double tolerance = balanceTolerance,
  }) {
    if (!debit.isFinite || !credit.isFinite) return false;
    return (debit - credit).abs() < tolerance;
  }
}

/// مولّد معرّفات تسلسلي فريد يمنع التصادم حتى خلال نفس الميكروثانية
class MonotonicIdGenerator {
  static int _lastMicros = 0;
  static int _sequence = 0;

  static String next(String prefix) {
    final nowMicros = DateTime.now().toUtc().microsecondsSinceEpoch;
    if (nowMicros <= _lastMicros) {
      _sequence++;
    } else {
      _lastMicros = nowMicros;
      _sequence = 0;
    }
    final seqPart = _sequence.toString().padLeft(3, '0');
    return '$prefix-$_lastMicros-$seqPart';
  }
}

/// محرك التجزئة التشفيرية القياسي SHA-256 (FIPS 180-4) لحماية سلسلة التدقيق
class AuditCrypto {
  static const String genesisHash = 'GENESIS';

  static const List<int> _k = <int>[
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5,
    0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
    0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3,
    0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
    0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc,
    0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
    0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7,
    0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
    0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13,
    0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
    0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3,
    0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
    0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5,
    0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
    0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208,
    0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
  ];

  static int _rotr(int x, int n) {
    return ((x >>> n) | ((x << (32 - n)) & 0xFFFFFFFF)) & 0xFFFFFFFF;
  }

  static String sha256Hex(String input) {
    final data = utf8.encode(input);
    final bitLength = data.length * 8;
    final remainder = (data.length + 9) % 64;
    final padZeros = remainder == 0 ? 0 : 64 - remainder;
    final totalLength = data.length + 1 + padZeros + 8;

    final padded = Uint8List(totalLength);
    padded.setRange(0, data.length, data);
    padded[data.length] = 0x80;

    final byteData = ByteData.sublistView(padded);
    final high32 = (bitLength ~/ 0x100000000) & 0xFFFFFFFF;
    final low32 = bitLength & 0xFFFFFFFF;
    byteData.setUint32(totalLength - 8, high32, Endian.big);
    byteData.setUint32(totalLength - 4, low32, Endian.big);

    var h0 = 0x6a09e667;
    var h1 = 0xbb67ae85;
    var h2 = 0x3c6ef372;
    var h3 = 0xa54ff53a;
    var h4 = 0x510e527f;
    var h5 = 0x9b05688c;
    var h6 = 0x1f83d9ab;
    var h7 = 0x5be0cd19;

    final w = Uint32List(64);

    for (var offset = 0; offset < totalLength; offset += 64) {
      for (var i = 0; i < 16; i++) {
        w[i] = byteData.getUint32(offset + i * 4, Endian.big);
      }
      for (var i = 16; i < 64; i++) {
        final s0 = _rotr(w[i - 15], 7) ^
            _rotr(w[i - 15], 18) ^
            (w[i - 15] >>> 3);
        final s1 = _rotr(w[i - 2], 17) ^
            _rotr(w[i - 2], 19) ^
            (w[i - 2] >>> 10);
        w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & 0xFFFFFFFF;
      }

      var a = h0;
      var b = h1;
      var c = h2;
      var d = h3;
      var e = h4;
      var f = h5;
      var g = h6;
      var h = h7;

      for (var i = 0; i < 64; i++) {
        final s1 = _rotr(e, 6) ^ _rotr(e, 11) ^ _rotr(e, 25);
        final ch = (e & f) ^ ((~e & 0xFFFFFFFF) & g);
        final temp1 = (h + s1 + ch + _k[i] + w[i]) & 0xFFFFFFFF;
        final s0 = _rotr(a, 2) ^ _rotr(a, 13) ^ _rotr(a, 22);
        final maj = (a & b) ^ (a & c) ^ (b & c);
        final temp2 = (s0 + maj) & 0xFFFFFFFF;

        h = g;
        g = f;
        f = e;
        e = (d + temp1) & 0xFFFFFFFF;
        d = c;
        c = b;
        b = a;
        a = (temp1 + temp2) & 0xFFFFFFFF;
      }

      h0 = (h0 + a) & 0xFFFFFFFF;
      h1 = (h1 + b) & 0xFFFFFFFF;
      h2 = (h2 + c) & 0xFFFFFFFF;
      h3 = (h3 + d) & 0xFFFFFFFF;
      h4 = (h4 + e) & 0xFFFFFFFF;
      h5 = (h5 + f) & 0xFFFFFFFF;
      h6 = (h6 + g) & 0xFFFFFFFF;
      h7 = (h7 + h) & 0xFFFFFFFF;
    }

    final parts = <int>[h0, h1, h2, h3, h4, h5, h6, h7];
    return parts.map((v) => v.toRadixString(16).padLeft(8, '0')).join();
  }

  /// حساب بصمة SHA-256 شاملة لكل حقول سجل التدقيق الحساسة
  static String computeAuditEntryHash({
    required String previousHash,
    required String id,
    required DateTime timestamp,
    required String actorId,
    required String action,
    required String entityType,
    required String entityId,
    required String details,
  }) {
    final normalizedTime = timestamp.toUtc().toIso8601String();
    final payload =
        '$previousHash|$id|$normalizedTime|$actorId|$action|$entityType|$entityId|$details';
    return sha256Hex(payload);
  }
}
