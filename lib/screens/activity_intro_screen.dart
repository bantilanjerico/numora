import 'package:flutter/material.dart';
import '../core/accounts.dart';
import '../core/catalog.dart';
import '../navigation/routes.dart';
import '../theme/numora_theme.dart';
import '../widgets/game_button.dart';
import '../widgets/game_screen.dart';
import '../widgets/hud.dart';
import '../widgets/pop_in.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';

/// Instruction splash shown before session activities (Regrouping Fun,
/// Number Race), matching ActivityIntroScreen.js.
class ActivityIntroScreen extends StatelessWidget {
  const ActivityIntroScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    final activityId = args is Map ? '${args['activityId'] ?? ''}' : '$args';
    final activity = getActivity(activityId);

    if (activity == null) {
      return GameScreen(
        icon: '🤔',
        title: 'Oops!',
        subtitle: 'That activity moved.',
        onBack: () => Navigator.pushNamedAndRemoveUntil(context, NumoraRoutes.sessions, (route) => false),
        child: Column(
          children: [
            const SizedBox(height: 30),
            const Text('This activity is not available in this version of NUMORA.', textAlign: TextAlign.center, style: TextStyle(color: NumoraUI.softText, fontSize: NumoraType.body)),
            const SizedBox(height: 20),
            GameButton(label: 'Back to Sessions', onPressed: () => Navigator.pushNamedAndRemoveUntil(context, NumoraRoutes.sessions, (route) => false), color: NumoraUI.green),
          ],
        ),
      );
    }

    return _IntroBody(activity: activity);
  }
}

class _IntroBody extends StatefulWidget {
  const _IntroBody({required this.activity});
  final ActivityInfo activity;

  @override
  State<_IntroBody> createState() => _IntroBodyState();
}

class _IntroBodyState extends State<_IntroBody> {
  int? _best;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadBest());
  }

  Future<void> _loadBest() async {
    final username = context.read<AppState>().username;
    if (username.isEmpty) return;
    final data = await Accounts.getAccountData(username);
    final best = data['bestByActivity'];
    if (!mounted) return;
    if (best is Map) {
      var bestScore = 0;
      best.forEach((key, value) {
        if ('$key' == widget.activity.id || '$key'.startsWith('${widget.activity.id}:')) {
          final n = int.tryParse('$value') ?? 0;
          if (n > bestScore) bestScore = n;
        }
      });
      setState(() => _best = bestScore);
    }
  }

  @override
  Widget build(BuildContext context) {
    final activity = widget.activity;
    return GameScreen(
      icon: activity.icon,
      title: activity.title,
      subtitle: 'Get ready!',
      tint: NumoraUI.greenDark,
      onBack: () => Navigator.pushNamedAndRemoveUntil(context, NumoraRoutes.sessions, (route) => false),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 6),
          PopIn(
            fromScale: 0.2,
            duration: const Duration(milliseconds: 600),
            child: Center(child: Text(activity.icon, style: const TextStyle(fontSize: 92))),
          ),
          const SizedBox(height: 6),
          Center(child: Text(activity.title, style: const TextStyle(color: NumoraUI.text, fontSize: NumoraType.title, fontWeight: FontWeight.w800))),
          const SizedBox(height: 6),
          Center(child: Text(activity.blurb, textAlign: TextAlign.center, style: const TextStyle(color: NumoraUI.softText, fontSize: NumoraType.label, height: 1.35))),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              _FactChip(label: '${activity.count} questions'),
              const _FactChip(label: '10 stars each'),
              if (_best != null && _best! > 0) _FactChip(label: 'Best: $_best'),
            ],
          ),
          const SizedBox(height: 14),
          NumoraCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('How to play', style: TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.body)),
                const SizedBox(height: 8),
                for (final step in activity.howTo)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('★', style: TextStyle(color: NumoraUI.yellowDark, fontSize: 16)),
                        const SizedBox(width: 8),
                        Expanded(child: Text(step, style: const TextStyle(color: NumoraUI.softText, height: 1.35, fontWeight: FontWeight.w600))),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const NoteCard(icon: '🐢', child: Text('Take your time. Nobody is racing you.')),
          const SizedBox(height: 18),
          GameButton(
            label: '▶  Play!',
            icon: const Text('', style: TextStyle(fontSize: 1)),
            onPressed: () => Navigator.pushReplacementNamed(context, activity.route, arguments: {'activityId': activity.id}),
            color: NumoraUI.green,
            darkColor: NumoraUI.greenDark,
            fontSize: 22,
            minHeight: 62,
            shine: true,
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _FactChip extends StatelessWidget {
  const _FactChip({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: NumoraUI.cardBorderBlue, width: 1.6),
      ),
      child: Text(label, style: const TextStyle(color: NumoraUI.blueDark, fontWeight: FontWeight.w800, fontSize: NumoraType.tiny)),
    );
  }
}
