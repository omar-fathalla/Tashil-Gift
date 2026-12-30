import 'package:flutter/material.dart';

import '../config/firebase_env_options.dart';

/// Shown instead of the app when the build's environment is not usable (an
/// [EnvConfigException]). Nothing has talked to Firebase at this point.
class EnvConfigErrorApp extends StatelessWidget {
  const EnvConfigErrorApp({super.key, required this.error});
  final EnvConfigException error;

  @override
  Widget build(BuildContext context) {
    final title = switch (error) {
      EnvFlavorMismatch() => 'النسخة دي متبنية غلط، ومش هتشتغل.',
      ProdIosNotReady() => 'نسخة الآيفون لسه مش جاهزة.',
      _ => 'بيئة التطوير (dev) لسه ما اتظبطتش.',
    };
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: SelectableText(
              '$title\n\n$error',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}
