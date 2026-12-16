import 'dart:convert';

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

  /// Replaces all scheduled medicine reminders.
  static Future<void> syncReminders(
          String channelName, List<Map<String, Object>> items) =>
      _channel.invokeMethod('syncReminders',
          {'channel': channelName, 'items': jsonEncode(items)});

  /// Asks for the notification permission if needed; false when blocked.
  static Future<bool> requestNotifications() async =>
      await _channel.invokeMethod<bool>('requestNotifications') ?? false;

  /// Whether the system lets reminders fire exactly on time.
  static Future<bool> canRemindExactly() async =>
      await _channel.invokeMethod<bool>('canRemindExactly') ?? true;

  static Future<void> openExactSettings() =>
      _channel.invokeMethod('openExactSettings');
}
