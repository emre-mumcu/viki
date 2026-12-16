import 'package:flutter/services.dart';

/// Bridge to the small Kotlin/Swift layer that replaces third-party plugins.
abstract final class Native {
  static const _channel = MethodChannel('net.mumcu.viki/native');

  static Future<String?> read(String file) =>
      _channel.invokeMethod<String>('read', {'file': file});

  static Future<void> write(String file, String data) =>
      _channel.invokeMethod('write', {'file': file, 'data': data});

  static Future<void> openUrl(String url) =>
      _channel.invokeMethod('openUrl', {'url': url});
}
