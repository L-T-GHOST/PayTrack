import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Manages runtime SMS permission requests and the notification-access
/// prompt (which must be granted via system Settings on Android).
///
/// Only active on Android; silently no-ops on other platforms.
class PermissionService {
  PermissionService._();

  static const _prefKeyNotifPrompted = 'notif_access_prompted';

  // MethodChannel in MainActivity to check / open notification settings.
  // We re-use the same channel name pattern but a separate method.
  static const _settingsChannel =
      MethodChannel('com.vyaparpulse.app/settings');

  /// Shows a one-time dialog prompting the user to grant notification access
  /// if they haven't been asked before. Call this from [MainShell.initState].
  static Future<void> promptNotificationAccessIfNeeded(
      BuildContext context) async {
    if (!Platform.isAndroid) return;

    final prefs = await SharedPreferences.getInstance();
    final alreadyPrompted =
        prefs.getBool(_prefKeyNotifPrompted) ?? false;
    if (alreadyPrompted) return;

    await prefs.setBool(_prefKeyNotifPrompted, true);

    if (!context.mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _NotificationAccessDialog(
        onAllow: () {
          Navigator.of(ctx).pop();
          // Open system Notification Access settings page
          _settingsChannel.invokeMethod('openNotificationSettings').catchError(
              (e) => debugPrint('Could not open notification settings: $e'));
        },
        onSkip: () => Navigator.of(ctx).pop(),
      ),
    );
  }
}

class _NotificationAccessDialog extends StatelessWidget {
  final VoidCallback onAllow, onSkip;
  const _NotificationAccessDialog(
      {required this.onAllow, required this.onSkip});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF1C1C1E),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Row(children: [
        Icon(Icons.notifications_active_rounded,
            color: Color(0xFFD4AF37), size: 22),
        SizedBox(width: 10),
        Flexible(
          child: Text('Enable payment alerts',
              style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 16)),
        ),
      ]),
      content: const Text(
        'PayTrack needs Notification Access to automatically detect '
        'UPI payments from GPay, PhonePe, Paytm and similar apps.\n\n'
        'On the next screen, find "PayTrack" and toggle it ON.',
        style: TextStyle(color: Color(0xFF8E8E93), fontSize: 14, height: 1.5),
      ),
      actions: [
        TextButton(
          onPressed: onSkip,
          child: const Text('Skip for now',
              style: TextStyle(color: Color(0xFF8E8E93))),
        ),
        ElevatedButton(
          onPressed: onAllow,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFD4AF37),
            foregroundColor: Colors.black,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          child: const Text('Open Settings',
              style: TextStyle(fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}
