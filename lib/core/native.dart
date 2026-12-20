import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Bridge to the small Kotlin/Swift layer that replaces third-party plugins.
abstract final class Native {
  static const _channel = MethodChannel('net.mumcu.viki/native');

  /// Files, PDF and notification buttons exist in the Android layer only.
  static bool get hasFiles => defaultTargetPlatform == TargetPlatform.android;

  static Future<String?> read(String file) =>
      _channel.invokeMethod<String>('read', {'file': file});

  static Future<void> write(String file, String data) =>
      _channel.invokeMethod('write', {'file': file, 'data': data});

  static Future<void> openUrl(String url) =>
      _channel.invokeMethod('openUrl', {'url': url});

  /// Replaces all scheduled medicine reminders. [settings] holds the switches
  /// and the translated texts used while the app is closed.
  static Future<void> syncReminders(
          List<Map<String, Object>> items, Map<String, Object> settings) =>
      _channel.invokeMethod('syncReminders',
          {'items': jsonEncode(items), 'settings': jsonEncode(settings)});

  /// Doses confirmed in a notification and not yet recorded, as a JSON list.
  static Future<String> readInbox() async =>
      await _channel.invokeMethod<String>('readInbox') ?? '[]';

  static Future<void> clearInbox(int count) =>
      _channel.invokeMethod('clearInbox', {'count': count});

  /// Called when a dose is confirmed while the app is open.
  static void onInbox(Future<void> Function() handler) =>
      _channel.setMethodCallHandler((call) async {
        if (call.method == 'inbox') await handler();
      });

  /// Asks for the notification permission if needed; false when blocked.
  static Future<bool> requestNotifications() async =>
      await _channel.invokeMethod<bool>('requestNotifications') ?? false;

  /// Whether the system lets reminders fire exactly on time.
  static Future<bool> canRemindExactly() async =>
      await _channel.invokeMethod<bool>('canRemindExactly') ?? true;

  /// Whether the phone can encrypt a cloud backup; needs a screen lock.
  static Future<bool> canBackUp() async =>
      await _channel.invokeMethod<bool>('canBackUp') ?? false;

  /// Offers to put the widget on the home screen; false if not supported.
  static Future<bool> pinWidget() async =>
      await _channel.invokeMethod<bool>('pinWidget') ?? false;

  static Future<void> openExactSettings() =>
      _channel.invokeMethod('openExactSettings');

  /// Lets the user choose where to save a text file; false if cancelled.
  static Future<bool> saveText(String name, String mime, String text) async =>
      await _channel.invokeMethod<bool>(
          'saveFile', {'name': name, 'mime': mime, 'text': text}) ??
      false;

  /// Saves a PDF drawn from [pages], see `report.dart` for the commands.
  static Future<bool> savePdf(String name, List<List<Object>> pages) async =>
      await _channel.invokeMethod<bool>('saveFile',
          {'name': name, 'mime': 'application/pdf', 'pages': jsonEncode(pages)}) ??
      false;

  /// Lets the user pick a file and returns its text; null if cancelled.
  static Future<String?> openText() => _channel.invokeMethod<String>('openFile');
}
