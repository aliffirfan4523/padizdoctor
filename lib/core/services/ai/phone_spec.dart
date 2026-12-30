import 'package:flutter/services.dart';

/// What decides which description model this phone can run.
class PhoneSpec {
  final int androidSdk, ramBytes, freeBytes;
  final bool arm64;
  const PhoneSpec(
      {required this.androidSdk,
      required this.arm64,
      required this.ramBytes,
      required this.freeBytes});

  /// The LiteRT runtime needs Android 11 on a 64-bit phone.
  bool get canRunModels => androidSdk >= 30 && arm64;

  static const _channel = MethodChannel('padizdoctor/phone');

  /// Null where the check is not available (not Android).
  static Future<PhoneSpec?> read() async {
    try {
      final spec = await _channel.invokeMapMethod<String, Object?>('spec');
      if (spec == null) return null;
      return PhoneSpec(
          androidSdk: spec['sdk'] as int,
          arm64: spec['arm64'] as bool,
          ramBytes: spec['ramBytes'] as int,
          freeBytes: spec['freeBytes'] as int);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}
