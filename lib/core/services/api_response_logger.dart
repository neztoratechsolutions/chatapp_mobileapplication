import 'dart:convert';

void logApiResponse({
  required String tag,
  required int? statusCode,
  required Object? body,
}) {
  print('[$tag] Response Code: ${statusCode ?? 'no response'}');
  print('[$tag] Response Body: ${_formatResponseBody(body)}');
}

String _formatResponseBody(Object? body) {
  Object? decodedBody = body;
  if (body is String) {
    try {
      decodedBody = jsonDecode(body);
    } on FormatException {
      if (_isOpaqueValue(body)) return '[REDACTED opaque response value]';
    }
  }

  final safeBody = _redactSensitiveValues(decodedBody);
  if (safeBody is String) return safeBody;
  try {
    return jsonEncode(safeBody);
  } on JsonUnsupportedObjectError {
    return safeBody.toString();
  }
}

Object? _redactSensitiveValues(Object? value, [String key = '']) {
  final normalizedKey = key.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
  if (const [
    'token',
    'secret',
    'password',
    'authorization',
    'certificate',
    'credential',
    'apikey',
    'privatekey',
  ].any(normalizedKey.contains)) {
    return '[REDACTED]';
  }

  if (value is Map) {
    return <String, Object?>{
      for (final entry in value.entries)
        entry.key.toString(): _redactSensitiveValues(
          entry.value,
          entry.key.toString(),
        ),
    };
  }
  if (value is List) {
    return value.map(_redactSensitiveValues).toList();
  }
  if (value is String && _isOpaqueValue(value)) {
    return '[REDACTED opaque response value]';
  }
  return value;
}

bool _isOpaqueValue(String value) {
  final trimmed = value.trim();
  return trimmed.length >= 40 &&
      RegExp(r'^[A-Za-z0-9._~+/-]+=*$').hasMatch(trimmed);
}
