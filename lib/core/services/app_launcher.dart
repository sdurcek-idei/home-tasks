import 'package:flutter/services.dart';

class AppLauncher {
  static const MethodChannel _channel = MethodChannel('com.splittasks.kids/app_launcher');

  /// Launches Google Family Link parent app.
  /// Returns `true` if launched successfully, or `false` if it opened Play Store.
  static Future<bool> launchFamilyLink() async {
    try {
      final bool success = await _channel.invokeMethod('launchApp', {
        'packageName': 'com.google.android.apps.kids.familylink',
      });
      return success;
    } on PlatformException catch (e) {
      print("Failed to launch app: ${e.message}");
      return false;
    } catch (e) {
      print("Unknown error launching app: $e");
      return false;
    }
  }
}
