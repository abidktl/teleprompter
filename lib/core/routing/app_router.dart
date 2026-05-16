import 'package:teleprompt/features/script/presentation/pages/script_list_page.dart';
import 'package:teleprompt/features/script/presentation/pages/script_editor_page.dart';
import 'package:teleprompt/features/teleprompter/presentation/widgets/prompter_view.dart';
import 'package:teleprompt/features/settings/presentation/pages/settings_page.dart';
import 'package:teleprompt/features/teleprompter/presentation/pages/camera_prompter_page.dart';
import 'package:teleprompt/features/premium/presentation/pages/paywall_page.dart';
import 'package:go_router/go_router.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const ScriptListPage(),
    ),
    GoRoute(
      path: '/settings',
      builder: (context, state) => const SettingsPage(),
    ),
    GoRoute(
      path: '/paywall',
      builder: (context, state) => const PaywallPage(),
    ),
    GoRoute(
      path: '/editor',
      builder: (context, state) {
        final scriptId = state.uri.queryParameters['id'];
        return ScriptEditorPage(scriptId: scriptId != null ? int.parse(scriptId) : null);
      },
    ),
    GoRoute(
      path: '/prompter',
      builder: (context, state) {
        final content = state.uri.queryParameters['content'] ?? '';
        final speed = double.tryParse(state.uri.queryParameters['speed'] ?? '') ?? 50.0;
        final fontSize = double.tryParse(state.uri.queryParameters['fontSize'] ?? '') ?? 32.0;
        final mirrored = state.uri.queryParameters['mirrored'] == 'true';
        final color = state.uri.queryParameters['color'] ?? '0xFFFFFFFF';
        
        return PrompterView(
          content: content,
          initialSpeed: speed,
          initialFontSize: fontSize,
          initialIsMirrored: mirrored,
          initialFontColor: color,
        );
      },
    ),
    GoRoute(
      path: '/camera-prompter',
      builder: (context, state) {
        final content = state.uri.queryParameters['content'] ?? '';
        final speed = double.tryParse(state.uri.queryParameters['speed'] ?? '') ?? 50.0;
        final fontSize = double.tryParse(state.uri.queryParameters['fontSize'] ?? '') ?? 32.0;
        final mirrored = state.uri.queryParameters['mirrored'] == 'true';
        final color = state.uri.queryParameters['color'] ?? '0xFFFFFFFF';
        
        return CameraPrompterPage(
          content: content,
          initialSpeed: speed,
          initialFontSize: fontSize,
          initialIsMirrored: mirrored,
          initialFontColor: color,
        );
      },
    ),
  ],
);

