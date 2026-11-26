import 'dart:convert';

import 'package:archive/archive.dart';

import '../../models/policy_config.dart';

/// Typed exception thrown when a `?d=` URL state payload cannot be decoded.
class UrlCodecException implements Exception {
  final String message;
  const UrlCodecException(this.message);

  @override
  String toString() => 'UrlCodecException: $message';
}

/// Zero-backend state codec: compresses [PolicyConfig] using ZLib + Base64Url
/// so full legal policies live entirely inside a shareable `/view?d=...` URL.
class UrlCodecService {
  const UrlCodecService();

  static const int currentSchemaVersion = 1;
  static const int recommendedMaxUrlLength = 2000;

  /// Encodes a [PolicyConfig] into a compact, URL-safe Base64Url string.
  String encode(PolicyConfig config) {
    final jsonString = jsonEncode(config.toCompactJson(version: currentSchemaVersion));
    final utf8Bytes = utf8.encode(jsonString);
    final compressed = ZLibEncoder().encode(utf8Bytes);
    return base64Url.encode(compressed).replaceAll('=', '');
  }

  /// Decodes a `?d=` parameter back into a [PolicyConfig].
  PolicyConfig decode(String encoded) {
    final clean = encoded.trim();
    if (clean.isEmpty) {
      throw const UrlCodecException('Missing policy payload in URL.');
    }
    try {
      final padded = _padBase64(clean);
      final compressed = base64Url.decode(padded);
      final decompressed = ZLibDecoder().decodeBytes(compressed);
      final jsonString = utf8.decode(decompressed);
      final decoded = jsonDecode(jsonString);
      if (decoded is! Map<String, dynamic>) {
        throw const UrlCodecException('Policy payload structure is invalid.');
      }
      final version = decoded['v'] as int? ?? 1;
      if (version > currentSchemaVersion) {
        throw UrlCodecException('Unsupported policy schema version ($version).');
      }
      return PolicyConfig.fromCompactJson(decoded);
    } on UrlCodecException {
      rethrow;
    } catch (_) {
      throw const UrlCodecException('This policy link appears incomplete or corrupted.');
    }
  }

  /// Builds the full shareable `/view?d=...` URL.
  String buildHostedUrl(PolicyConfig config, {required String origin}) {
    final normalizedOrigin = origin.endsWith('/') ? origin.substring(0, origin.length - 1) : origin;
    return '$normalizedOrigin/view?d=${encode(config)}';
  }

  /// Builds the `/?d=...` URL to re-open a hosted policy in the Privacly editor.
  String buildDuplicateUrl(String encodedPayload, {required String origin}) {
    final normalizedOrigin = origin.endsWith('/') ? origin.substring(0, origin.length - 1) : origin;
    return '$normalizedOrigin/?d=$encodedPayload';
  }

  static String _padBase64(String input) {
    final remainder = input.length % 4;
    if (remainder == 0) return input;
    return input.padRight(input.length + (4 - remainder), '=');
  }
}
