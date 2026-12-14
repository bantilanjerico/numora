import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/accounts.dart';
import '../navigation/routes.dart';
import '../state/app_state.dart';
import '../theme/numora_theme.dart';
import '../widgets/intro_animation.dart';
import '../widgets/mascot.dart';
import '../widgets/modals.dart';
import '../widgets/pop_in.dart';
import '../widgets/scene_background.dart';
import '../widgets/sparkle_star.dart';
import '../widgets/speech_bubble.dart';
import '../widgets/start_button.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _checking = true;
  bool _showIntro = false;

  static bool get _introDisabledInTests {
    try {
      return Platform.environment['FLUTTER_TEST'] == 'true';
    } catch (_) {
      return false;
    }
  }

  @override
  void initState() {
    super.initState();
    _showIntro = !_introDisabledInTests;
    _checkAccounts();
  }

  Future<void> _checkAccounts() async {
    try {
      final accounts = await Accounts.getAccounts();
      final has = accounts.isNotEmpty;
      if (!mounted) return;
      setState(() {
        _checking = false;
      });
      // Returning learner flow: go straight to the welcome gate.
      final appState = context.read<AppState>();
      if (has && appState.account == null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) Navigator.pushReplacementNamed(context, NumoraRoutes.welcome);
        });
      }
    } catch (_) {
      if (mounted) setState(() => _checking = false);
    }
  }

  void _start() {
    final appState = context.read<AppState>();
    if (appState.account != null) {
      Navigator.pushReplacementNamed(context, NumoraRoutes.sessions);
    } else {
      Navigator.pushReplacementNamed(context, NumoraRoutes.welcome);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final accountName = appState.account?['name'] as String?;
    return Scaffold(
      body: Stack(
        children: [
          SceneBackground(
            child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 18),
              PopIn(
                delay: const Duration(milliseconds: 80),
                fromScale: 0.2,
                duration: const Duration(milliseconds: 600),
                child: const NumoraLogo(fontSize: 34),
              ),
              const SizedBox(height: 6),
              PopIn(
                delay: const Duration(milliseconds: 220),
                child: const Text(
                  'Place Value Adventure',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18, letterSpacing: 0.4, shadows: [Shadow(color: Color(0x550B4F6F), offset: Offset(0, 1), blurRadius: 3)]),
                ),
              ),
              const Spacer(flex: 3),
              PopIn(
                delay: const Duration(milliseconds: 420),
                child: SpeechBubble(
                  child: Text(
                    accountName != null && accountName.trim().isNotEmpty
                        ? 'Hi, $accountName!\nReady to play and learn!'
                        : 'Welcome to NUMORA!\nLet us play and learn!',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              PopIn(
                delay: const Duration(milliseconds: 560),
                fromScale: 0.4,
                child: const Mascot(size: 150, mood: MascotMood.wave),
              ),
              const Spacer(flex: 3),
              PopIn(
                delay: const Duration(milliseconds: 700),
                child: StartButton(
                  label: _checking ? 'Loading…' : 'START',
                  onPressed: _checking ? null : _start,
                  scale: 1.05,
                ),
              ),
              const SizedBox(height: 8),
              PopIn(
                delay: const Duration(milliseconds: 850),
                child: const Text('Learn · Practice · Grow', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, letterSpacing: 1.2, fontSize: 15, shadows: [Shadow(color: Color(0x550B4F6F), offset: Offset(0, 1), blurRadius: 3)])),
              ),
              const SizedBox(height: 14),
            ],
          ),
        ),
          ),
          if (_showIntro)
            Positioned.fill(
              child: IntroAnimation(
                onDone: () {
                  if (mounted) setState(() => _showIntro = false);
                },
              ),
            ),
        ],
      ),
    );
  }
}
