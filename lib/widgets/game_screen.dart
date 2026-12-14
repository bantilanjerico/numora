import 'package:flutter/material.dart';
import '../theme/numora_theme.dart';
import 'game_button.dart';
import 'scene_background.dart';

/// Shared screen scaffold: bright tinted header with icon, title and
/// optional subtitle, a back button, and a scrollable body.
class GameScreen extends StatelessWidget {
  const GameScreen({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    required this.child,
    this.tint = NumoraUI.blue,
    this.onBack,
    this.headerRight,
    this.background,
    this.scenery = 'quiet',
    this.floatingActionButton,
    this.padding = const EdgeInsets.fromLTRB(16, 4, 16, 24),
  });

  final String icon;
  final String title;
  final String? subtitle;
  final Widget child;
  final Color tint;
  final VoidCallback? onBack;
  final Widget? headerRight;
  final Widget? background;
  final Widget? floatingActionButton;
  final EdgeInsetsGeometry padding;

  /// Which NUMORA World scenery to sit in. Game screens default to the
  /// 'quiet' world the original game uses; reward screens pass 'celebration'.
  final String scenery;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: floatingActionButton,
      body: Stack(
        children: [
          if (background != null) Positioned.fill(child: background!) else Positioned.fill(child: SceneBackground(variant: scenery)),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                  child: Row(
                    children: [
                      if (onBack != null)
                        BackButtonWidget(onPressed: onBack!, size: 44)
                      else
                        const SizedBox(width: 44),
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              '$icon  $title',
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: NumoraUI.text, fontSize: NumoraType.heading, fontWeight: FontWeight.w800),
                            ),
                            if (subtitle != null)
                              Text(
                                subtitle!,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: NumoraUI.softText, fontSize: NumoraType.tiny, fontWeight: FontWeight.w600),
                              ),
                          ],
                        ),
                      ),
                      headerRight ?? const SizedBox(width: 44),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: padding,
                    child: child,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
