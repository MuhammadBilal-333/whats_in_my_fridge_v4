import 'dart:convert';
import 'dart:typed_data';

/// Local encrypted configuration helper for development/testing when no
/// Firebase Cloud Function endpoint (`AI_CHEF_ENDPOINT`) is supplied.
///
/// For production App Store / Play Store releases, rotate your key and deploy
/// it exclusively inside Firebase Functions Secret Manager (`GROQ_API_KEY`).
class SecureConfig {
  SecureConfig._();

  static const String _encryptedGroqPayload =
      'MDomGRZTW2tMCBw8Cz41FTA4GDJZDS0OERhWSVAFGQoCMj0XMTQwJwx1YHsVKBBjZF15ChwvC0E=';
  static const String _salt = 'WIMF_2026_SecureSalt!';

  static String groqApiKey() {
    const envKey = String.fromEnvironment('GROQ_API_KEY', defaultValue: '');
    if (envKey.isNotEmpty) return envKey;

    final Uint8List cipher = base64Decode(_encryptedGroqPayload);
    final List<int> saltBytes = utf8.encode(_salt);
    final List<int> plain = List<int>.generate(
      cipher.length,
      (i) => cipher[i] ^ saltBytes[i % saltBytes.length],
    );
    return utf8.decode(plain);
  }
}
