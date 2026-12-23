import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/main_shell.dart';
import 'services/sms_listener_service.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Lock to portrait — this is a mobile-only, portrait-optimized UI.
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(const PayTrackApp());
}

class PayTrackApp extends StatefulWidget {
  const PayTrackApp({super.key});

  @override
  State<PayTrackApp> createState() => _PayTrackAppState();
}

class _PayTrackAppState extends State<PayTrackApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // Start the SMS / notification listener as soon as the app launches.
    // On Android it bridges MainActivity's EventChannel.
    // On other platforms it is a no-op.
    if (Platform.isAndroid) {
      SmsListenerService.start();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Keep the listener running even when the app is backgrounded — Android
    // delivers SMS broadcasts regardless of activity state.
    if (state == AppLifecycleState.detached) {
      SmsListenerService.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    SmsListenerService.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PayTrack',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      home: const MainShell(),
    );
  }
}
