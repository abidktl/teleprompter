import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:teleprompt/core/routing/app_router.dart';
import 'package:teleprompt/core/theme/app_theme.dart';
import 'package:teleprompt/core/theme/app_colors.dart';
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
  
  // Set up custom error widget for Flutter framework errors
  ErrorWidget.builder = (FlutterErrorDetails details) {
    return Material(
      child: SafeArea(
        child: Container(
          color: AppColors.error,
          padding: const EdgeInsets.all(16.0),
          child: SingleChildScrollView(
            child: Text(
              '${details.exceptionAsString()}\n\n${details.stack?.toString() ?? ''}',
              style: const TextStyle(color: AppColors.textPrimary, fontSize: 12),
            ),
          ),
        ),
      ),
    );
  };
  
  String? initError;
  
  // Initialize Ads
  try {
    if (!kIsWeb) {
      await AdService().init();
    }
  } catch (e, stack) {
    debugPrint('Failed to initialize AdService: $e\n$stack');
    initError = 'AdService Error: $e\n$stack';
  }
  
  // Initialize Isar
  final isarService = IsarService();
  try {
    await isarService.init();
  } catch (e, stack) {
    debugPrint('Failed to initialize IsarService: $e\n$stack');
    initError = 'IsarService Error: $e\n$stack';
  }
  
  runApp(
    ProviderScope(
      overrides: [
        isarServiceProvider.overrideWithValue(isarService),
      ],
      child: TeleprompterApp(initError: initError),
    ),
  );
}

class TeleprompterApp extends StatelessWidget {
  final String? initError;
  const TeleprompterApp({super.key, this.initError});

  @override
  Widget build(BuildContext context) {
    if (initError != null) {
      return MaterialApp(
        home: Scaffold(
          backgroundColor: AppColors.error,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Text(
                initError!,
                style: const TextStyle(color: AppColors.textPrimary, fontSize: 14),
              ),
            ),
          ),
        ),
      );
    }

    return MaterialApp.router(
      title: 'Teleprompt',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      routerConfig: appRouter,
    );
  }
}
