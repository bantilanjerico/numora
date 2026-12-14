import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/say.dart';
import '../navigation/routes.dart';
import '../state/app_state.dart';
import '../theme/numora_theme.dart';
import '../widgets/game_button.dart';
import '../widgets/mascot.dart';
import '../widgets/modals.dart';
import '../widgets/pop_in.dart';
import '../widgets/speech_bubble.dart';
import '../widgets/number_backdrop.dart';
import 'teacher_access_button.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  late final String _hello = pickSay(Say.hello);

  bool get _isGated {
    final args = ModalRoute.of(context)?.settings.arguments;
    return args is Map && args['gated'] == true;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _consumeAuthGate());
  }

  void _consumeAuthGate() {
    final appState = context.read<AppState>();
    final gate = appState.authGate;
    if (gate == null) return;
    appState.clearAuthGate();
    Navigator.pushReplacementNamed(context, gate == 'Register' ? NumoraRoutes.register : NumoraRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NumoraWorld.skyLow,
      body: Stack(
        children: [
          const Positioned.fill(child: NumberBackdrop(variant: 'scene')),
          SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 620),
              child: Column(
                children: [
                  const SizedBox(height: 20),
                  PopIn(
                    delay: const Duration(milliseconds: 80),
                    fromScale: 0.2,
                    duration: const Duration(milliseconds: 600),
                    child: const NumoraLogo(fontSize: 30),
                  ),
                  const SizedBox(height: 12),
                  PopIn(
                    delay: const Duration(milliseconds: 220),
                    child: const Text('Learn · Practice · Grow', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800, letterSpacing: 1.2, shadows: [Shadow(color: Color(0x552E7CC0), offset: Offset(0, 1), blurRadius: 2)])),
                  ),
                  const SizedBox(height: 18),
                  PopIn(
                    delay: const Duration(milliseconds: 320),
                    child: SpeechBubble(child: Text(_isGated ? "Let's get you registered first!" : _hello)),
                  ),
                  const SizedBox(height: 2),
                  PopIn(
                    delay: const Duration(milliseconds: 440),
                    fromScale: 0.4,
                    child: const Mascot(size: 138, mood: MascotMood.wave),
                  ),
                  const SizedBox(height: 6),
                  PopIn(
                    delay: const Duration(milliseconds: 520),
                    child: const Text(
                      'Hi there, math star!',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: NumoraWorld.ink, fontSize: 24, fontWeight: FontWeight.w900),
                    ),
                  ),
                  const SizedBox(height: 4),
                  PopIn(
                    delay: const Duration(milliseconds: 600),
                    child: const Text(
                      "Let's make an account so we can keep your stars safe.",
                      textAlign: TextAlign.center,
                      style: TextStyle(color: NumoraUI.softText, fontSize: 15, fontWeight: FontWeight.w600, height: 1.35),
                    ),
                  ),
                  const SizedBox(height: 16),
                  PopIn(
                    delay: const Duration(milliseconds: 680),
                    child: GameButton(
                      label: 'Create an Account',
                      icon: const Text('🎉', style: TextStyle(fontSize: 20)),
                      onPressed: () => Navigator.pushNamed(context, NumoraRoutes.register),
                      color: NumoraUI.yellow,
                      darkColor: NumoraUI.yellowDark,
                      textColor: NumoraWorld.ink,
                      fontSize: 21,
                      shine: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  PopIn(
                    delay: const Duration(milliseconds: 780),
                    child: GameButton(
                      label: 'Log In',
                      icon: const Text('⭐', style: TextStyle(fontSize: 20)),
                      onPressed: () => Navigator.pushNamed(context, NumoraRoutes.login),
                      color: Colors.white,
                      darkColor: const Color(0xFFC9DCEA),
                      textColor: NumoraWorld.ink,
                      fontSize: 21,
                    ),
                  ),
                  const SizedBox(height: 12),
                  PopIn(
                    delay: const Duration(milliseconds: 880),
                    child: TeacherAccessButton(onTap: () => Navigator.pushNamed(context, NumoraRoutes.teacherLogin)),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ),
      ),
    ],
    ),
    );
  }
}
