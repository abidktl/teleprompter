import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:teleprompt/core/routing/app_router.dart';
import 'package:teleprompt/core/theme/app_theme.dart';
import 'package:teleprompt/core/services/isar_service.dart';
import 'package:teleprompt/core/ads/ad_service.dart';

import 'package:teleprompt/features/overlay/presentation/overlay_main.dart' show OverlayPrompter;

// Provider for IsarService
final isarServiceProvider = Provider((ref) => IsarService());

@pragma("vm:entry-point")
void overlayMain() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: OverlayPrompter(),
    ),
  );
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Ads
  if (!kIsWeb) {
    await AdService().init();
  }
  
  // Initialize Isar
  final isarService = IsarService();
  await isarService.init();
  
  runApp(
    ProviderScope(
      overrides: [
        isarServiceProvider.overrideWithValue(isarService),
      ],
      child: const TeleprompterApp(),
    ),
  );
}

class TeleprompterApp extends StatelessWidget {
  const TeleprompterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Teleprompt',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      routerConfig: appRouter,
    );
  }
}
