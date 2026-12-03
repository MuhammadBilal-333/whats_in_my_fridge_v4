import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'core/app.dart';
import 'firebase_options.dart';
import 'services/app_services.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  var firebaseReady = false;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    firebaseReady = true;
  } catch (_) {
    // The app remains usable in local guest mode until Firebase is configured.
  }
  await AppServices.instance.initialize(firebaseReady: firebaseReady);
  runApp(const FridgeApp());
}
