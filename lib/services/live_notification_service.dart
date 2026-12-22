import 'package:flutter/services.dart';

/// Updates Android's ongoing workout notification via a native MethodChannel.
/// Safely no-ops on platforms without a handler (iOS, desktop, widget tests).
class LiveNotificationService {
  static const _channel = MethodChannel('gerakkuy/live_notification');

  static Future<void> requestPermission() async {
    try {
      await _channel.invokeMethod<void>('requestPermission');
    } on MissingPluginException {
      // Ignore on unsupported platforms or tests.
    } on PlatformException {
      // Ignore if permission request cannot be shown right now.
    }
  }

  static Future<void> update({
    required String title,
    required String body,
  }) async {
    try {
      await _channel.invokeMethod<void>('update', {
        'title': title,
        'body': body,
      });
    } on MissingPluginException {
      // Ignore on unsupported platforms or tests.
    } on PlatformException {
      // Ignore transient notification update errors.
    }
  }

  static Future<void> cancel() async {
    try {
      await _channel.invokeMethod<void>('cancel');
    } on MissingPluginException {
      // Ignore on unsupported platforms or tests.
    } on PlatformException {
      // Ignore transient cancel errors.
    }
  }
}
