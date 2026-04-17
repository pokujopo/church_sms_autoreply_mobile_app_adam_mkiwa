import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:local_auth/local_auth.dart';

class SecurityService {
  SecurityService._();

  static final LocalAuthentication _auth = LocalAuthentication();

  static const String _boxName = 'settings_box';
  static const String _pinKey = 'app_pin';
  static const String _pinEnabledKey = 'pin_enabled';
  static const String _fingerprintEnabledKey = 'fingerprint_enabled';

  static Future<Box> _box() async {
    if (Hive.isBoxOpen(_boxName)) {
      return Hive.box(_boxName);
    }
    return Hive.openBox(_boxName);
  }

  // PIN

  static Future<bool> isPinEnabled() async {
    final box = await _box();
    return box.get(_pinEnabledKey, defaultValue: false) == true;
  }

  static Future<void> setPinEnabled(bool value) async {
    final box = await _box();
    await box.put(_pinEnabledKey, value);
  }

  static Future<void> savePin(String pin) async {
    final box = await _box();
    await box.put(_pinKey, pin);
    await box.put(_pinEnabledKey, true);
  }

  static Future<String?> getSavedPin() async {
    final box = await _box();
    return box.get(_pinKey) as String?;
  }

  static Future<bool> verifyPin(String pin) async {
    final saved = await getSavedPin();
    return saved != null && saved == pin;
  }

  static Future<void> clearPin() async {
    final box = await _box();
    await box.delete(_pinKey);
    await box.put(_pinEnabledKey, false);
  }

  // Fingerprint / biometric switch state

  static Future<bool> isFingerprintEnabled() async {
    final box = await _box();
    return box.get(_fingerprintEnabledKey, defaultValue: false) == true;
  }

  static Future<void> setFingerprintEnabled(bool value) async {
    final box = await _box();
    await box.put(_fingerprintEnabledKey, value);
  }

  // Device biometric checks

  static Future<bool> canCheckBiometrics() async {
    try {
      return await _auth.canCheckBiometrics;
    } catch (e) {
      debugPrint('canCheckBiometrics error: $e');
      return false;
    }
  }

  static Future<bool> isDeviceSupported() async {
    try {
      return await _auth.isDeviceSupported();
    } catch (e) {
      debugPrint('isDeviceSupported error: $e');
      return false;
    }
  }

  static Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await _auth.getAvailableBiometrics();
    } on PlatformException catch (e) {
      debugPrint('getAvailableBiometrics platform error: $e');
      return <BiometricType>[];
    } catch (e) {
      debugPrint('getAvailableBiometrics error: $e');
      return <BiometricType>[];
    }
  }

  static Future<bool> hasFingerprintSupport() async {
    final biometrics = await getAvailableBiometrics();
    return biometrics.contains(BiometricType.fingerprint) ||
        biometrics.contains(BiometricType.strong) ||
        biometrics.contains(BiometricType.weak);
  }

  static Future<bool> hasAnyEnrolledBiometric() async {
    final biometrics = await getAvailableBiometrics();
    return biometrics.isNotEmpty;
  }

  static Future<SecurityAvailability> checkAvailability() async {
    final supported = await isDeviceSupported();
    final canCheck = await canCheckBiometrics();
    final biometrics = await getAvailableBiometrics();

    final hasFingerprint =
        biometrics.contains(BiometricType.fingerprint) ||
        biometrics.contains(BiometricType.strong) ||
        biometrics.contains(BiometricType.weak);

    final hasFace = biometrics.contains(BiometricType.face);

    if (!supported) {
      return const SecurityAvailability(
        isSupported: false,
        hasBiometrics: false,
        hasFingerprint: false,
        hasFace: false,
        hasAnyEnrollment: false,
        message: 'Kifaa hiki hakina biometric support.',
      );
    }

    if (!canCheck || biometrics.isEmpty) {
      return const SecurityAvailability(
        isSupported: true,
        hasBiometrics: false,
        hasFingerprint: false,
        hasFace: false,
        hasAnyEnrollment: false,
        message: 'Hakuna fingerprint au biometric iliyowekwa kwenye simu.',
      );
    }

    return SecurityAvailability(
      isSupported: true,
      hasBiometrics: true,
      hasFingerprint: hasFingerprint,
      hasFace: hasFace,
      hasAnyEnrollment: true,
      message: hasFingerprint
          ? 'Fingerprint ipo tayari.'
          : 'Biometric ipo tayari.',
    );
  }

  static Future<SecurityAuthResult> authenticate({
    String reason = 'Fungua app',
    bool biometricOnly = false,
  }) async {
    try {
      final ok = await _auth.authenticate(
        localizedReason: reason,
        options: AuthenticationOptions(
          biometricOnly: biometricOnly,
          stickyAuth: true,
          useErrorDialogs: true,
          sensitiveTransaction: true,
        ),
      );

      if (ok) {
        return const SecurityAuthResult(
          success: true,
          code: 'ok',
          message: 'Authentication imefaulu.',
        );
      }

      return const SecurityAuthResult(
        success: false,
        code: 'cancelled',
        message: 'Authentication imekataliwa au imefungwa.',
      );
    } on PlatformException catch (e) {
      return SecurityAuthResult(
        success: false,
        code: 'platform_error',
        message: e.message ?? 'Authentication error',
      );
    } catch (e) {
      return SecurityAuthResult(
        success: false,
        code: 'unknown',
        message: 'Unexpected error: $e',
      );
    }
  }
}

class SecurityAvailability {
  final bool isSupported;
  final bool hasBiometrics;
  final bool hasFingerprint;
  final bool hasFace;
  final bool hasAnyEnrollment;
  final String message;

  const SecurityAvailability({
    required this.isSupported,
    required this.hasBiometrics,
    required this.hasFingerprint,
    required this.hasFace,
    required this.hasAnyEnrollment,
    required this.message,
  });
}

class SecurityAuthResult {
  final bool success;
  final String code;
  final String message;

  const SecurityAuthResult({
    required this.success,
    required this.code,
    required this.message,
  });
}
