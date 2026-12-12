import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

/// Pure-Dart 4-digit PIN hashing, auto-lock timing, and external-picker
/// suppression service (compatible with Shorebird OTA Dart-only patches).
class PinLockService {
  PinLockService._();

  static const int pinLength = 4;
  static const int defaultRounds = 4096;
  static const int maxFailedAttempts = 5;
  static const Duration lockoutDuration = Duration(seconds: 30);

  static const String autoLockImmediate = 'immediate';
  static const String autoLock1Min = '1m';
  static const String autoLock5Min = '5m';
  static const String autoLockColdStart = 'cold_start';
  static const String defaultAutoLockMode = autoLock1Min;

  static const List<String> allAutoLockModes = <String>[
    autoLockImmediate,
    autoLock1Min,
    autoLock5Min,
    autoLockColdStart,
  ];

  static final RegExp _pinRegex = RegExp(r'^\d{4}$');

  static int _suppressionDepth = 0;
  static DateTime? _suppressUntil;

  /// Whether external OS flows (file picker / document scanner) are currently
  /// suppressing resume auto-lock.
  static bool get isAutoLockSuppressed =>
      isAutoLockSuppressedAt(DateTime.now());

  /// Time-parameterized variant of [isAutoLockSuppressed].
  static bool isAutoLockSuppressedAt(DateTime now) =>
      _suppressionDepth > 0 ||
      (_suppressUntil != null && !now.isAfter(_suppressUntil!));

  /// Suppresses auto-lock for a single upcoming background->resume cycle
  /// (up to [maxWindow]) when launching fire-and-forget OS intents such as
  /// permission settings or the system package installer.
  static void suppressNextResumeAutoLock({
    Duration maxWindow = const Duration(seconds: 30),
    DateTime? now,
  }) {
    _suppressUntil = (now ?? DateTime.now()).add(maxWindow);
  }

  /// Clears any pending one-shot suppression window (for example, if launching
  /// an external OS intent failed immediately).
  static void clearResumeAutoLockSuppression() {
    _suppressUntil = null;
  }

  /// Checks whether resume auto-lock is currently suppressed and consumes any
  /// pending one-shot window from [suppressNextResumeAutoLock].
  static bool consumeResumeAutoLockSuppression({DateTime? now}) {
    final ts = now ?? DateTime.now();
    if (_suppressionDepth > 0) return true;
    final until = _suppressUntil;
    if (until == null) return false;
    _suppressUntil = null;
    return !ts.isAfter(until);
  }

  /// Runs [action] while suppressing resume-based auto-lock so returning from
  /// native file pickers or document scanners does not trigger an unwanted lock.
  static Future<T> runWithoutAutoLock<T>(Future<T> Function() action) async {
    _suppressionDepth++;
    try {
      return await action();
    } finally {
      if (_suppressionDepth > 0) {
        _suppressionDepth--;
      }
    }
  }

  /// Resets suppression state for deterministic tests.
  static void resetSuppressionForTest() {
    _suppressionDepth = 0;
    _suppressUntil = null;
  }

  /// Validates that [pin] consists of exactly 4 ASCII digits.
  static bool isValidPin(String pin) => _pinRegex.hasMatch(pin);

  /// Normalizes an auto-lock mode string to one of [allAutoLockModes].
  static String normalizeAutoLockMode(String? raw) {
    if (raw != null && allAutoLockModes.contains(raw)) {
      return raw;
    }
    return defaultAutoLockMode;
  }

  /// Returns whether the app should lock upon resuming from background.
  static bool shouldLockOnResume({
    required String mode,
    required DateTime? backgroundedAt,
    required DateTime now,
  }) {
    final normalized = normalizeAutoLockMode(mode);
    if (normalized == autoLockColdStart || backgroundedAt == null) {
      return false;
    }
    if (normalized == autoLockImmediate) {
      return true;
    }
    final elapsed = now.difference(backgroundedAt);
    if (elapsed.isNegative) {
      return false;
    }
    if (normalized == autoLock1Min) {
      return elapsed >= const Duration(minutes: 1);
    }
    if (normalized == autoLock5Min) {
      return elapsed >= const Duration(minutes: 5);
    }
    return false;
  }

  /// Hashes a 4-digit [pin] using iterated pure-Dart SHA-256 with a 16-byte
  /// cryptographically random salt (or [saltHex] when verifying).
  static String hashPin(
    String pin, {
    String? saltHex,
    int rounds = defaultRounds,
  }) {
    if (!isValidPin(pin)) {
      throw ArgumentError.value(pin, 'pin', 'PIN must be exactly 4 digits.');
    }
    if (rounds < 1) {
      throw ArgumentError.value(rounds, 'rounds', 'Rounds must be >= 1.');
    }

    final salt = saltHex ?? _generateSaltHex();
    if (salt.isEmpty) {
      throw ArgumentError.value(saltHex, 'saltHex', 'Salt cannot be empty.');
    }

    final saltAndPinBytes = utf8.encode('inhahub:pin:v1:$salt:$pin');
    var digest = sha256Bytes(saltAndPinBytes);
    for (var i = 1; i < rounds; i++) {
      final combined = Uint8List(digest.length + saltAndPinBytes.length);
      combined.setRange(0, digest.length, digest);
      combined.setRange(digest.length, combined.length, saltAndPinBytes);
      digest = sha256Bytes(combined);
    }
    final digestHex = _bytesToHex(digest);
    return 'v1:$rounds:$salt:$digestHex';
  }

  /// Verifies [pin] against [storedHash] in constant time.
  static bool verifyPin(String pin, String storedHash) {
    if (!isValidPin(pin) || storedHash.isEmpty) {
      return false;
    }
    final parts = storedHash.split(':');
    if (parts.length != 4 || parts[0] != 'v1') {
      return false;
    }
    final rounds = int.tryParse(parts[1]);
    final saltHex = parts[2];
    final expectedHex = parts[3];
    if (rounds == null ||
        rounds < 1 ||
        saltHex.isEmpty ||
        expectedHex.length != 64) {
      return false;
    }
    try {
      final actual = hashPin(pin, saltHex: saltHex, rounds: rounds);
      return _constantTimeEquals(actual, storedHash);
    } catch (_) {
      return false;
    }
  }

  static String _generateSaltHex() {
    final rng = Random.secure();
    final bytes = Uint8List(16);
    for (var i = 0; i < bytes.length; i++) {
      bytes[i] = rng.nextInt(256);
    }
    return _bytesToHex(bytes);
  }

  static String _bytesToHex(List<int> bytes) {
    final buf = StringBuffer();
    for (final b in bytes) {
      buf.write((b & 0xff).toRadixString(16).padLeft(2, '0'));
    }
    return buf.toString();
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  // ── Pure-Dart FIPS 180-4 SHA-256 ────────────────────────────

  static const List<int> _k = <int>[
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1,
    0x923f82a4, 0xab1c5ed5, 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3,
    0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174, 0xe49b69c1, 0xefbe4786,
    0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
    0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147,
    0x06ca6351, 0x14292967, 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13,
    0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85, 0xa2bfe8a1, 0xa81a664b,
    0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
    0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a,
    0x5b9cca4f, 0x682e6ff3, 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208,
    0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
  ];

  static int _rotr(int x, int n) =>
      ((x & 0xffffffff) >>> n) | ((x << (32 - n)) & 0xffffffff);

  /// Computes raw 32-byte SHA-256 digest according to FIPS 180-4.
  static Uint8List sha256Bytes(List<int> input) {
    final msgLen = input.length;
    final bitLen = msgLen * 8;
    // Pad with 0x80, zeros, and 8-byte big-endian bit length to 64-byte blocks.
    final rem = (msgLen + 9) % 64;
    final padZeros = rem == 0 ? 0 : (64 - rem);
    final padded = Uint8List(msgLen + 1 + padZeros + 8);
    for (var i = 0; i < msgLen; i++) {
      padded[i] = input[i] & 0xff;
    }
    padded[msgLen] = 0x80;

    final highBits = (bitLen ~/ 0x100000000) & 0xffffffff;
    final lowBits = bitLen & 0xffffffff;
    final lenOffset = padded.length - 8;
    padded[lenOffset] = (highBits >>> 24) & 0xff;
    padded[lenOffset + 1] = (highBits >>> 16) & 0xff;
    padded[lenOffset + 2] = (highBits >>> 8) & 0xff;
    padded[lenOffset + 3] = highBits & 0xff;
    padded[lenOffset + 4] = (lowBits >>> 24) & 0xff;
    padded[lenOffset + 5] = (lowBits >>> 16) & 0xff;
    padded[lenOffset + 6] = (lowBits >>> 8) & 0xff;
    padded[lenOffset + 7] = lowBits & 0xff;

    var h0 = 0x6a09e667;
    var h1 = 0xbb67ae85;
    var h2 = 0x3c6ef372;
    var h3 = 0xa54ff53a;
    var h4 = 0x510e527f;
    var h5 = 0x9b05688c;
    var h6 = 0x1f83d9ab;
    var h7 = 0x5be0cd19;

    final w = Uint32List(64);
    for (var offset = 0; offset < padded.length; offset += 64) {
      for (var i = 0; i < 16; i++) {
        final j = offset + i * 4;
        w[i] = ((padded[j] << 24) |
                (padded[j + 1] << 16) |
                (padded[j + 2] << 8) |
                padded[j + 3]) &
            0xffffffff;
      }
      for (var i = 16; i < 64; i++) {
        final w15 = w[i - 15];
        final w2 = w[i - 2];
        final s0 = _rotr(w15, 7) ^ _rotr(w15, 18) ^ (w15 >>> 3);
        final s1 = _rotr(w2, 17) ^ _rotr(w2, 19) ^ (w2 >>> 10);
        w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & 0xffffffff;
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
        final ch = (e & f) ^ ((~e & 0xffffffff) & g);
        final temp1 = (h + s1 + ch + _k[i] + w[i]) & 0xffffffff;
        final s0 = _rotr(a, 2) ^ _rotr(a, 13) ^ _rotr(a, 22);
        final maj = (a & b) ^ (a & c) ^ (b & c);
        final temp2 = (s0 + maj) & 0xffffffff;

        h = g;
        g = f;
        f = e;
        e = (d + temp1) & 0xffffffff;
        d = c;
        c = b;
        b = a;
        a = (temp1 + temp2) & 0xffffffff;
      }

      h0 = (h0 + a) & 0xffffffff;
      h1 = (h1 + b) & 0xffffffff;
      h2 = (h2 + c) & 0xffffffff;
      h3 = (h3 + d) & 0xffffffff;
      h4 = (h4 + e) & 0xffffffff;
      h5 = (h5 + f) & 0xffffffff;
      h6 = (h6 + g) & 0xffffffff;
      h7 = (h7 + h) & 0xffffffff;
    }

    final out = Uint8List(32);
    final words = <int>[h0, h1, h2, h3, h4, h5, h6, h7];
    for (var i = 0; i < 8; i++) {
      final v = words[i];
      out[i * 4] = (v >>> 24) & 0xff;
      out[i * 4 + 1] = (v >>> 16) & 0xff;
      out[i * 4 + 2] = (v >>> 8) & 0xff;
      out[i * 4 + 3] = v & 0xff;
    }
    return out;
  }

  /// Computes lowercase hex SHA-256 digest of [input].
  static String sha256Hex(List<int> input) => _bytesToHex(sha256Bytes(input));
}
